package com.mackeos.syncflow.engine

import android.content.Context
import android.os.SystemClock
import android.util.Log
import java.io.BufferedReader
import java.io.File
import java.io.InputStreamReader
import java.util.concurrent.CopyOnWriteArraySet
import javax.net.ssl.SSLContext

/**
 * Owns the Syncthing engine lifecycle: bootstrap, start, stop, restart, and
 * state reporting.
 *
 * Clean-room reimplementation informed by upstream
 * syncthing/syncthing-android:
 *  - `service/SyncthingService.java`  - state machine INIT/STARTING/ACTIVE/DISABLED/ERROR
 *  - `service/SyncthingRunnable.java` - process execution, exit-code handling,
 *    SIGINT/SIGKILL stop path, log capture
 *  - `util/ConfigXml.java`            - `generate` bootstrap only when config is absent
 *  - `http/PollWebGuiAvailableTask.java` - REST availability polling gates ACTIVE
 *
 * v2-specific changes are documented in docs/REST-VERIFICATION.md:
 *  - stop uses SIGTERM via Process.destroy() as the primary path (verified to
 *    produce a clean exit code 0 on v2.1.6), with the upstream SIGINT-by-PID
 *    scan as fallback for orphaned processes and SIGKILL as last resort.
 *  - the v1 `--device-id` flag is gone; the device ID is read over REST.
 *
 * Threading: all methods are safe to call from any thread; state and log
 * listeners are invoked on the main thread.
 */
class EngineManager(private val context: Context) {

    enum class State { INIT, STARTING, ACTIVE, DISABLED, ERROR }

    data class EngineState(
        val state: State,
        val detail: String? = null,
        val exitCode: Int? = null,
    )

    data class BootstrapInfo(
        val configExists: Boolean,
        val configDir: String,
        val binaryPath: String,
        val abi: String,
    )

    interface StateListener {
        fun onStateChanged(state: EngineState)
    }

    interface LogListener {
        fun onLogLines(lines: List<String>)
    }

    private companion object {
        const val TAG = "EngineManager"
        const val LOG_CAPACITY = 500
        const val GENERATE_TIMEOUT_MS = 120_000L
        const val HEALTH_TIMEOUT_MS = 120_000L
        const val HEALTH_POLL_INTERVAL_MS = 500L
        const val STOP_GRACE_MS = 8_000L
        /** More than this many auto-restarts inside RESTART_WINDOW_MS -> ERROR. */
        const val RESTART_LOOP_LIMIT = 3
        const val RESTART_WINDOW_MS = 60_000L
        const val WATCHDOG_RESTART_LIMIT = 3
        const val WATCHDOG_RESTART_WINDOW_MS = 5 * 60_000L

        /**
         * Persisted user intent (M5 background hardening, decision D18):
         * true from the moment the user (or an approved resume path) asks
         * for the engine to run, false on an explicit stop. The foreground
         * service consults it when the system recreates the process — so a
         * system kill is recovered automatically while an explicit user
         * stop is never silently undone.
         */
        const val PREFS_FILE = "engine_host"
        const val PREF_SHOULD_RUN = "should_run"
    }

    private val mainHandler = android.os.Handler(android.os.Looper.getMainLooper())
    private val stateListeners = CopyOnWriteArraySet<StateListener>()
    private val logListeners = CopyOnWriteArraySet<LogListener>()
    private val logBuffer = ArrayDeque<String>(LOG_CAPACITY)
    private val restartTimestamps = ArrayDeque<Long>()

    @Volatile private var currentState: EngineState = EngineState(State.INIT)
    @Volatile private var stopRequested = false
    @Volatile private var mainProcess: Process? = null
    @Volatile private var processTracker: ProcessTracker? = null
    private val watchdogRestartTimestamps = ArrayDeque<Long>()
    private val prefs by lazy {
        context.getSharedPreferences(PREFS_FILE, Context.MODE_PRIVATE)
    }

    val state: EngineState get() = currentState

    init {
        setState(EngineState(State.INIT))
    }

    // ------------------------------------------------------- persisted intent

    /** True when the last explicit user action asked the engine to run. */
    fun shouldRun(): Boolean = prefs.getBoolean(PREF_SHOULD_RUN, false)

    /** Records the user's run intent durably (called by the bridge actions). */
    fun setShouldRun(value: Boolean) {
        prefs.edit().putBoolean(PREF_SHOULD_RUN, value).apply()
        appendLog("[host] run intent recorded: ${if (value) "run" else "stop"}")
    }

    // ------------------------------------------------------------------ info

    fun bootstrap(): BootstrapInfo {
        val binary = engineBinary()
        val abi = android.os.Build.SUPPORTED_ABIS.firstOrNull() ?: "unknown"
        return BootstrapInfo(
            configExists = EngineConfig.configFile(homeDir()).exists(),
            configDir = homeDir().absolutePath,
            binaryPath = binary.absolutePath,
            abi = abi,
        )
    }

    fun homeDir(): File = context.getFilesDir()

    fun engineBinary(): File {
        val nativeDir = context.getApplicationInfo().nativeLibraryDir
        return File(nativeDir, PidScan.ENGINE_BINARY_NAME)
    }

    // ------------------------------------------------------------- bootstrap

    /**
     * Runs `syncthing generate --home=<dir>` when and only when config.xml is
     * absent. Never overwrites an existing configuration (decision D1).
     * Blocking; call from a worker thread. Returns true when config exists after.
     */
    fun ensureConfig(): Boolean {
        val configFile = EngineConfig.configFile(homeDir())
        if (configFile.exists()) {
            return true
        }
        val binary = engineBinary()
        makeExecutable(binary)
        val launch = EngineProcessBuilder.buildLaunch(
            binaryPath = binary.absolutePath,
            homeDir = homeDir().absolutePath,
            command = EngineCommand.GENERATE,
        )
        appendLog("[host] generating initial engine configuration")
        val proc = ProcessBuilder(launch.command)
            .redirectErrorStream(true)
            .apply { environment().putAll(launch.environment) }
            .start()
        val captured = StringBuilder()
        BufferedReader(InputStreamReader(proc.inputStream)).useLines { lines ->
            lines.forEach { line ->
                synchronized(logBuffer) { captured.appendLine(line) }
            }
        }
        val exited = awaitExit(proc, GENERATE_TIMEOUT_MS)
        if (!exited) {
            proc.destroy()
            appendLog("[host] generate timed out")
            return false
        }
        if (proc.exitValue() != 0) {
            appendLog("[host] generate failed with exit code ${proc.exitValue()}")
            return false
        }
        val created = configFile.exists()
        appendLog("[host] engine configuration ${if (created) "created" else "missing after generate"}")
        return created
    }

    fun guiConfig(): GuiConfig? =
        EngineConfig.loadGuiConfig(EngineConfig.configFile(homeDir()))

    fun certFingerprint(): String? =
        EngineConfig.certSha256Fingerprint(EngineConfig.httpsCertFile(homeDir()))

    // ----------------------------------------------------------------- start

    /** Starts the engine in the background. Returns false when it cannot start now. */
    fun start(): Boolean {
        synchronized(this) {
            when (currentState.state) {
                State.STARTING, State.ACTIVE -> return false
                else -> Unit
            }
            stopRequested = false
            setState(EngineState(State.STARTING))
        }
        setShouldRun(true)
        Thread({
            try {
                runMainProcess()
            } catch (t: Throwable) {
                Log.e(TAG, "engine thread crashed", t)
                setState(EngineState(State.ERROR, detail = "engine thread: ${t.message}"))
            }
        }, "EngineMain").start()
        return true
    }

    private fun runMainProcess() {
        val binary = engineBinary()
        if (!binary.exists()) {
            setState(EngineState(State.ERROR, detail = "engine binary not found at ${binary.path}"))
            return
        }
        makeExecutable(binary)
        val gui = guiConfig()
        if (gui == null) {
            setState(EngineState(State.ERROR, detail = "config.xml missing or unreadable"))
            return
        }
        val launch = EngineProcessBuilder.buildLaunch(
            binaryPath = binary.absolutePath,
            homeDir = homeDir().absolutePath,
            command = EngineCommand.MAIN,
        )
        appendLog("[host] starting engine: ${launch.command.joinToString(" ")}")

        val proc = ProcessBuilder(launch.command)
            .redirectErrorStream(false)
            .apply { environment().putAll(launch.environment) }
            .start()
        mainProcess = proc
        val tracker = ProcessTracker(proc)
        processTracker = tracker

        val pumpOut = pumpStream(proc, "stdout")
        val pumpErr = pumpStream(proc, "stderr")

        // Health polling gates ACTIVE (upstream: PollWebGuiAvailableTask).
        val healthThread = Thread({
            val ok = pollHealth(gui.address)
            if (stopRequested) return@Thread
            if (ok) {
                setState(EngineState(State.ACTIVE))
            } else if (currentState.state == State.STARTING) {
                setState(EngineState(State.ERROR, detail = "engine did not become healthy within ${HEALTH_TIMEOUT_MS / 1000}s"))
            }
        }, "EngineHealth")
        healthThread.isDaemon = true
        healthThread.start()

        proc.waitFor()
        val code = tracker.exitCode ?: proc.exitValue()
        pumpOut.join(2_000)
        pumpErr.join(2_000)
        mainProcess = null
        processTracker = null
        appendLog("[host] engine exited with code $code")

        if (stopRequested) {
            setState(EngineState(State.DISABLED, exitCode = code))
            return
        }
        when (ExitCodes.classify(code)) {
            ExitAction.CLEAN_SHUTDOWN -> setState(EngineState(State.DISABLED, exitCode = code))
            ExitAction.REQUEST_RESTART -> {
                if (recordRestartAndCheckLoop()) {
                    appendLog("[host] restart requested via exit code $code; restarting")
                    runMainProcess()
                } else {
                    setState(EngineState(State.ERROR, detail = "engine restart loop detected (exit $code)"))
                }
            }
            ExitAction.CRASH ->
                setState(EngineState(State.ERROR, detail = "engine crashed with exit code $code"))
        }
    }

    // ------------------------------------------------------------------ stop

    /**
     * Stops the engine. Primary: SIGTERM via Process.destroy() (verified clean
     * on v2.1.6). Fallback for orphaned processes: upstream's PID-scan with
     * SIGINT, then SIGKILL as the last resort.
     */
    fun stop() {
        stopRequested = true
        setShouldRun(false)
        val proc = mainProcess
        val tracker = processTracker
        if (proc != null && (tracker == null || tracker.isAlive)) {
            appendLog("[host] stopping engine (SIGTERM)")
            proc.destroy()
            if (!awaitExit(proc, STOP_GRACE_MS, tracker)) {
                appendLog("[host] engine still alive; sending SIGKILL via PID scan")
                killByPidScan(signal = "-9")
            }
        } else {
            // No tracked process: clean up possible orphans (upstream killSyncthing()).
            killByPidScan(signal = "-2")
        }
    }

    fun restart() {
        appendLog("[host] restart requested")
        // restart() re-arms the run intent: the explicit user action here is
        // "engine running again", not "stopped".
        setShouldRun(true)
        stop()
        awaitTerminalState()
        start()
    }

    /**
     * Auto-restart used by the service watchdog (M5, D18). Honors user
     * intent first — a restart is refused when the user asked to stop —
     * and is bounded by its own loop guard (3 attempts / 5 minutes) so a
     * genuinely broken engine converges on a truthful ERROR state instead
     * of flapping forever.
     *
     * Returns false when the restart was refused (user stop intent or loop
     * guard); the caller is expected to surface the reason.
     */
    fun attemptAutoRestart(reason: String): Boolean {
        if (stopRequested || !shouldRun()) {
            appendLog("[host] auto-restart refused ($reason): user requested stop")
            return false
        }
        val now = SystemClock.elapsedRealtime()
        val allowed = synchronized(watchdogRestartTimestamps) {
            watchdogRestartTimestamps.addLast(now)
            while (watchdogRestartTimestamps.isNotEmpty() &&
                now - watchdogRestartTimestamps.first() > WATCHDOG_RESTART_WINDOW_MS
            ) {
                watchdogRestartTimestamps.removeFirst()
            }
            watchdogRestartTimestamps.size <= WATCHDOG_RESTART_LIMIT
        }
        if (!allowed) {
            appendLog("[host] auto-restart refused ($reason): loop guard")
            return false
        }
        appendLog("[host] auto-restarting engine ($reason)")
        stop()
        awaitTerminalState()
        return start()
    }

    /**
     * Truthful terminal state from an external monitor (service watchdog):
     * transitions an ACTIVE/STARTING engine into ERROR with the observed
     * reason. Never overwrites an already-terminal state (no spam), never
     * touches a user-initiated stop.
     */
    fun markUnhealthy(detail: String) {
        synchronized(this) {
            when (currentState.state) {
                State.ACTIVE, State.STARTING, State.INIT -> setState(
                    EngineState(State.ERROR, detail = detail),
                )
                else -> Unit
            }
        }
    }

    /** True when a main engine process is currently tracked and alive. */
    fun isProcessAlive(): Boolean {
        val tracker = processTracker ?: return false
        return tracker.isAlive
    }

    /**
     * Single-shot engine health probe (M5 watchdog): GET /rest/noauth/health
     * pinned to the engine's exact HTTPS certificate, short timeouts. Unlike
     * [pollHealth] this never waits — it answers "is the engine responsive
     * right now". I/O only, safe on any thread.
     */
    fun healthOnce(guiAddress: String): Boolean {
        val sslContext = try {
            EngineTrust.forCertFile(EngineConfig.httpsCertFile(homeDir()))
        } catch (t: Throwable) {
            return false
        }
        return try {
            val url = java.net.URL("https://$guiAddress/rest/noauth/health")
            val conn = url.openConnection() as javax.net.ssl.HttpsURLConnection
            conn.connectTimeout = 3_000
            conn.readTimeout = 3_000
            conn.sslSocketFactory = sslContext.socketFactory
            conn.hostnameVerifier = javax.net.ssl.HostnameVerifier { _, _ -> true }
            val code = conn.responseCode
            conn.inputStream?.close()
            conn.disconnect()
            code == 200
        } catch (t: Throwable) {
            false
        }
    }

    private fun awaitTerminalState() {
        val deadline = SystemClock.elapsedRealtime() + STOP_GRACE_MS * 2
        while (SystemClock.elapsedRealtime() < deadline) {
            val s = currentState.state
            if (s == State.DISABLED || s == State.ERROR || s == State.INIT) return
            SystemClock.sleep(100)
        }
    }

    private fun killByPidScan(signal: String) {
        try {
            val shell = ProcessBuilder("sh", "-c", "ps -A 2>/dev/null || ps")
                .redirectErrorStream(true)
                .start()
            val output = shell.inputStream.bufferedReader().readText()
            shell.waitFor()
            val pids = PidScan.extractPids(output)
            if (pids.isEmpty()) return
            for (pid in pids) {
                appendLog("[host] kill $signal pid $pid")
                ProcessBuilder("kill", signal, pid.toString()).start().waitFor()
            }
        } catch (t: Throwable) {
            Log.w(TAG, "killByPidScan failed", t)
        }
    }

    // ----------------------------------------------------------------- utils

    /**
     * Polls the engine's health endpoint, pinned to its HTTPS certificate.
     *
     * The certificate is written by the engine on first start (verified
     * on-device: engine v2.1.6 logs "Creating new HTTPS certificate" during
     * the first run, after which the API listener comes up). The pinned trust
     * context is therefore built lazily inside the polling loop: we wait for
     * the file to appear and complete, then pin to it. Building it once before
     * the loop would fail closed on every first run (no cert file yet) and
     * never recover, mirroring the Dart-side bug fixed in build 1.0.2+4.
     */
    private fun pollHealth(guiAddress: String): Boolean {
        val deadline = SystemClock.elapsedRealtime() + HEALTH_TIMEOUT_MS
        var sslContext: SSLContext? = null
        var loggedCertWait = false
        while (SystemClock.elapsedRealtime() < deadline) {
            if (stopRequested) return false
            if (sslContext == null) {
                sslContext = try {
                    EngineTrust.forCertFile(EngineConfig.httpsCertFile(homeDir()))
                } catch (t: Throwable) {
                    null
                }
                if (sslContext == null) {
                    if (!loggedCertWait) {
                        loggedCertWait = true
                        appendLog("[host] waiting for engine https certificate (written on first engine start)")
                    }
                    SystemClock.sleep(HEALTH_POLL_INTERVAL_MS)
                    continue
                }
            }
            try {
                val url = java.net.URL("https://$guiAddress/rest/noauth/health")
                val conn = url.openConnection() as javax.net.ssl.HttpsURLConnection
                conn.connectTimeout = 2_000
                conn.readTimeout = 2_000
                conn.sslSocketFactory = sslContext.socketFactory
                // Identity is already pinned to the engine's exact certificate;
                // the name check is redundant under this pinning model.
                conn.hostnameVerifier = javax.net.ssl.HostnameVerifier { _, _ -> true }
                val code = conn.responseCode
                conn.inputStream?.close()
                conn.disconnect()
                if (code == 200) return true
            } catch (t: Throwable) {
                // Engine not up yet; keep polling until the deadline.
            }
            SystemClock.sleep(HEALTH_POLL_INTERVAL_MS)
        }
        return false
    }

    private fun pumpStream(proc: Process, tag: String): Thread {
        val thread = Thread({
            try {
                val stream = if (tag == "stdout") proc.inputStream else proc.errorStream
                BufferedReader(InputStreamReader(stream)).useLines { lines ->
                    lines.forEach { line ->
                        Log.println(Log.INFO, "SyncthingNativeCode", line)
                        appendLog(line)
                    }
                }
            } catch (t: Throwable) {
                Log.w(TAG, "log pump $tag ended", t)
            }
        }, "EngineLog-$tag")
        thread.isDaemon = true
        thread.start()
        return thread
    }

    private fun makeExecutable(binary: File) {
        try {
            ProcessBuilder("chmod", "500", binary.absolutePath).start().waitFor()
        } catch (t: Throwable) {
            Log.w(TAG, "chmod engine binary failed", t)
        }
    }

    /**
     * Waits for process exit without [Process.isAlive]/[Process.waitFor]
     * timeouts (both API 26+, while our minSdk is 23 — D2): a [ProcessTracker]
     * watches on a dedicated blocking thread. When no tracker is supplied
     * (e.g. for the short-lived `generate` process) one is created here.
     *
     * Regression note (build 1.0.2+4): this previously fell back to
     * [procIsAliveCompat], which conservatively returned true forever and made
     * every `ensureConfig` call run into its full timeout even after a
     * successful generate.
     */
    private fun awaitExit(proc: Process, timeoutMs: Long, tracker: ProcessTracker? = null): Boolean {
        val watch = tracker ?: ProcessTracker(proc)
        val start = SystemClock.elapsedRealtime()
        while (watch.isAlive) {
            if (SystemClock.elapsedRealtime() - start > timeoutMs) return false
            SystemClock.sleep(100)
        }
        return true
    }

    /**
     * Tracks process exit on a dedicated blocking-wait thread because
     * [Process.isAlive] and [Process.waitFor] with timeout require API 26,
     * while our minSdk is 23 (D2).
     */
    private class ProcessTracker(proc: Process) {
        @Volatile var exitCode: Int? = null
            private set

        val isAlive: Boolean get() = exitCode == null

        init {
            Thread({
                exitCode = try {
                    proc.waitFor()
                } catch (t: Throwable) {
                    -1
                }
            }, "EngineExitWatch").start()
        }
    }

    private fun recordRestartAndCheckLoop(): Boolean {
        val now = SystemClock.elapsedRealtime()
        synchronized(restartTimestamps) {
            restartTimestamps.addLast(now)
            while (restartTimestamps.isNotEmpty() && now - restartTimestamps.first() > RESTART_WINDOW_MS) {
                restartTimestamps.removeFirst()
            }
            return restartTimestamps.size <= RESTART_LOOP_LIMIT
        }
    }

    // ------------------------------------------------------------ listeners

    fun addStateListener(listener: StateListener) {
        stateListeners.add(listener)
        mainHandler.post { listener.onStateChanged(currentState) }
    }

    fun removeStateListener(listener: StateListener) {
        stateListeners.remove(listener)
    }

    fun addLogListener(listener: LogListener) {
        logListeners.add(listener)
    }

    fun removeLogListener(listener: LogListener) {
        logListeners.remove(listener)
    }

    fun recentLogs(): List<String> = synchronized(logBuffer) { logBuffer.toList() }

    /**
     * Public host-log line for the background features (v1.11.0): run
     * conditions, the live status poller and event notifications record what
     * they actually did into the same log ring the UI shows — the user can
     * always audit background decisions (principle D11).
     */
    fun logHost(line: String) = appendLog(line)

    private fun appendLog(line: String) {
        synchronized(logBuffer) {
            logBuffer.addLast(line)
            while (logBuffer.size > LOG_CAPACITY) logBuffer.removeFirst()
        }
        val snapshot = listOf(line)
        mainHandler.post {
            logListeners.forEach { it.onLogLines(snapshot) }
        }
    }

    private fun setState(next: EngineState) {
        mainHandler.post {
            currentState = next
            Log.i(TAG, "state=${next.state} detail=${next.detail} exit=${next.exitCode}")
            stateListeners.forEach { it.onStateChanged(next) }
        }
    }
}
