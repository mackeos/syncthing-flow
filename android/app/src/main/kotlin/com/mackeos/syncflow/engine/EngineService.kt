package com.mackeos.syncflow.engine

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.content.pm.ServiceInfo
import android.net.ConnectivityManager
import android.net.Network
import android.net.NetworkCapabilities
import android.os.Build
import android.os.IBinder
import android.os.Process
import android.util.Log
import com.mackeos.syncflow.BuildConfig
import com.mackeos.syncflow.MainActivity
import com.mackeos.syncflow.R
import com.mackeos.syncflow.SyncthingFlowApp
import java.util.Locale

/**
 * Foreground service hosting the engine notification.
 *
 * The engine process itself is managed by [EngineManager] (application-scoped)
 * so its lifetime is independent of UI binding; the service keeps the app
 * process foregrounded while the engine runs (upstream model:
 * syncthing/syncthing-android `service/SyncthingService.java`).
 *
 * M5 background hardening (decision D18), closing the defect
 * "engine stopped but the notification said running, app opened stopped":
 *
 *  1. **Service-owned resume.** The engine used to be started exclusively
 *     from the Dart UI — so when Android killed the whole process, the
 *     sticky-restarted service could not bring the engine back and the
 *     shade showed a forever-ambient "running"-ish notification while the
 *     engine was actually dead. Now [onStartCommand] RESUMES the engine
 *     itself when (a) a configuration exists, (b) the persisted user intent
 *     says the engine should run, and (c) the manager is fresh (INIT).
 *     Boot, MY_PACKAGE_REPLACED and sticky restarts all converge here.
 *  2. **Watchdog.** While the state claims ACTIVE, a daemon thread probes
 *     the engine's health endpoint every [WATCHDOG_INTERVAL_MS]. After
 *     [WatchdogPolicy.FAILURE_THRESHOLD] consecutive failures it restarts
 *     the engine through [EngineManager.attemptAutoRestart] (bounded by a
 *     3-in-5-minutes loop guard, refused against a user stop). A watchdog
 *     that cannot recover surfaces a truthful ERROR instead of flapping.
 *  3. **Truthful notification.** Every notification update is rendered from
 *     [EngineManager.state] — the shade can never claim a state the manager
 *     does not report.
 *
 * v1.11.0 "Always-on" (WS-A) adds on top:
 *
 *  4. **Live status.** [StatusPoller] reads the engine REST every
 *     [StatusPoller.POLL_INTERVAL_MS] while ACTIVE and the notification
 *     shows the real aggregate: up-to-date x/y, transfer rates, last sync.
 *  5. **Run conditions.** Wi-Fi-only / charging-only (default OFF) are
 *     enforced natively via [FolderSuspender]: connectivity and power
 *     events, service starts and bridge calls all converge on
 *     [FolderSuspender.applyConditions]; the shade shows the reason while
 *     suspended.
 *  6. **Drawer buttons.** Resume All / Stop All / Exit (EXIT stops the
 *     engine, clears the persisted run intent and closes the app).
 *  7. **Event notifications.** [EventNotifier] on the `sync_events` channel:
 *     sync completed, watchdog restart, new device pending approval.
 *
 * FGS type `specialUse` (decision D3, targetSdk 34) mirrors the pattern
 * proven in production by the maintained fork (Catfriend1/syncthing-android).
 */
class EngineService : Service() {

    companion object {
        private const val TAG = "EngineService"
        const val CHANNEL_ID = "engine_status"
        const val NOTIFICATION_ID = 1
        const val ACTION_START = "com.mackeos.syncflow.action.START_ENGINE"
        const val ACTION_STOP = "com.mackeos.syncflow.action.STOP_ENGINE"

        // v1.11.0 (WS-A): drawer buttons + run-condition trigger.
        const val ACTION_RESUME_ALL = "com.mackeos.syncflow.action.RESUME_ALL"
        const val ACTION_PAUSE_ALL = "com.mackeos.syncflow.action.PAUSE_ALL"
        const val ACTION_EXIT = "com.mackeos.syncflow.action.EXIT"
        const val ACTION_APPLY_CONDITIONS = "com.mackeos.syncflow.action.APPLY_CONDITIONS"

        /** Period between watchdog health probes while the engine is ACTIVE. */
        const val WATCHDOG_INTERVAL_MS = 30_000L

        /**
         * Grace period before a DISABLED/ERROR state tears the foreground
         * service down. A user-initiated restart passes through DISABLED for
         * well under a second (state emissions are serialized on the main
         * looper and STARTING follows within ~100 ms), so a transient
         * DISABLED must not immediately kill the service.
         */
        const val STOP_SELF_DEBOUNCE_MS = 500L

        /** EXIT path: max wait for the engine to reach a terminal state. */
        const val EXIT_STOP_TIMEOUT_MS = 10_000L
    }

    private val mainHandler = android.os.Handler(android.os.Looper.getMainLooper())
    private val stopSelfAction = Runnable { stopSelf() }

    @Volatile private var watchdogAlive = false
    private var watchdogThread: Thread? = null
    @Volatile private var exiting = false

    private val manager: EngineManager by lazy { (application as SyncthingFlowApp).engineManager }
    private val suspender: FolderSuspender by lazy { FolderSuspender(applicationContext, manager) }
    private val events: EventNotifier by lazy { EventNotifier(applicationContext) }
    private val poller: StatusPoller by lazy { StatusPoller(applicationContext, manager) }

    /** Last live aggregate — re-rendered on every state/notification update. */
    @Volatile private var lastLive: StatusPoller.LiveStatus? = null

    private val stateListener = object : EngineManager.StateListener {
        override fun onStateChanged(state: EngineManager.EngineState) {
            updateNotification(state)
            mainHandler.removeCallbacks(stopSelfAction)
            if (state.state == EngineManager.State.DISABLED ||
                state.state == EngineManager.State.ERROR
            ) {
                // Debounced stop (device round 6 defect): tearing the service
                // down on the transient DISABLED of a restart removed the
                // notification AND left the running engine without foreground
                // protection until the next manual Stop+Start. Any later
                // state (STARTING/ACTIVE) cancels the pending stopSelf, so a
                // restart keeps the service and its notification; a genuine
                // stop or error still tears down after the grace period.
                mainHandler.postDelayed(stopSelfAction, STOP_SELF_DEBOUNCE_MS)
            }
        }
    }

    // ---- v1.11.0: system state triggers for run conditions ------------------

    private val powerReceiver = object : BroadcastReceiver() {
        override fun onReceive(context: Context, intent: Intent) {
            if (intent.action == Intent.ACTION_POWER_CONNECTED ||
                intent.action == Intent.ACTION_POWER_DISCONNECTED
            ) {
                applyConditionsAsync("power event")
            }
        }
    }

    private val networkCallback = object : ConnectivityManager.NetworkCallback() {
        override fun onAvailable(network: Network) = applyConditionsAsync("network available")
        override fun onLost(network: Network) = applyConditionsAsync("network lost")
        override fun onCapabilitiesChanged(network: Network, caps: NetworkCapabilities) =
            applyConditionsAsync("network capabilities changed")
    }

    private fun applyConditionsAsync(trigger: String) {
        Thread({
            try {
                val result = suspender.applyConditions()
                Log.i(TAG, "conditions applied ($trigger): suspended=${result.suspended} reason=${result.reason}")
                // The notification reason may have changed.
                mainHandler.post { updateNotification(manager.state) }
            } catch (t: Throwable) {
                Log.w(TAG, "applyConditions failed ($trigger)", t)
            }
        }, "RunConditionsApply").start()
    }

    override fun onCreate() {
        super.onCreate()
        createChannel()
        events.createChannel()
        poller.listener = object : StatusPoller.Listener {
            override fun onLiveStatus(status: StatusPoller.LiveStatus) {
                lastLive = status
                updateNotification(manager.state)
            }

            override fun onSyncCompleted(folderCount: Int) {
                events.notifySyncCompleted(folderCount)
            }

            override fun onPendingDevice(deviceId: String) {
                manager.logHost("[host] new device pending approval: $deviceId")
                events.notifyPendingDevice(deviceId)
            }
        }
        poller.start()
        registerReceiver(
            powerReceiver,
            IntentFilter(Intent.ACTION_POWER_CONNECTED).also {
                it.addAction(Intent.ACTION_POWER_DISCONNECTED)
            },
        )
        try {
            (getSystemService(CONNECTIVITY_SERVICE) as? ConnectivityManager)
                ?.registerDefaultNetworkCallback(networkCallback)
        } catch (t: Throwable) {
            Log.w(TAG, "network callback unavailable", t)
        }
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        when (intent?.action) {
            ACTION_STOP -> manager.stop()
            ACTION_PAUSE_ALL -> Thread({
                try {
                    suspender.pauseAll(FolderSuspender.MANUAL_REASON)
                    mainHandler.post { updateNotification(manager.state) }
                } catch (t: Throwable) {
                    Log.w(TAG, "pause all failed", t)
                }
            }, "PauseAll").start()
            ACTION_RESUME_ALL -> Thread({
                try {
                    suspender.resumeAll()
                    mainHandler.post { updateNotification(manager.state) }
                } catch (t: Throwable) {
                    Log.w(TAG, "resume all failed", t)
                }
            }, "ResumeAll").start()
            ACTION_APPLY_CONDITIONS -> applyConditionsAsync("bridge request")
            ACTION_EXIT -> {
                exiting = true
                performExit()
                return START_NOT_STICKY
            }
        }
        startInForeground()
        manager.addStateListener(stateListener)
        updateNotification(manager.state)
        resumeEngineIfIntended()
        startWatchdog()
        // START_STICKY: if the system kills us, recreate the service — which
        // now (D18) also resumes the engine instead of idling. EXIT returns
        // NOT_STICKY earlier so the teardown is final.
        return START_STICKY
    }

    override fun onDestroy() {
        manager.removeStateListener(stateListener)
        stopWatchdog()
        poller.stop()
        try {
            unregisterReceiver(powerReceiver)
        } catch (t: Throwable) {
            // Receiver was not registered (never created) — nothing to do.
        }
        try {
            (getSystemService(CONNECTIVITY_SERVICE) as? ConnectivityManager)
                ?.unregisterNetworkCallback(networkCallback)
        } catch (t: Throwable) {
            // Callback was not registered.
        }
        super.onDestroy()
    }

    override fun onBind(intent: Intent?): IBinder? = null

    /**
     * v1.11.0 EXIT (drawer button): stop the engine, clear the persisted run
     * intent so no resume path (sticky restart, boot, watchdog) brings it
     * back, tear the service down, then end the app process. Runs entirely
     * on a worker thread; the engine stop is SIGTERM-first (clean exit 0).
     */
    private fun performExit() {
        Thread({
            try {
                manager.logHost("[host] exit requested from the notification")
                suspender.forgetSuspension()
                manager.stop()
                val deadline = System.currentTimeMillis() + EXIT_STOP_TIMEOUT_MS
                while (System.currentTimeMillis() < deadline) {
                    val s = manager.state.state
                    if (s == EngineManager.State.DISABLED ||
                        s == EngineManager.State.ERROR ||
                        s == EngineManager.State.INIT
                    ) break
                    Thread.sleep(100)
                }
                manager.setShouldRun(false)
            } catch (t: Throwable) {
                Log.e(TAG, "exit path failed", t)
            }
            mainHandler.post {
                stopForeground(STOP_FOREGROUND_REMOVE)
                stopSelf()
                // Exit means exit: no lingering Flutter shell after the
                // engine is down and the run intent cleared.
                Process.killProcess(Process.myPid())
            }
        }, "EngineExit").start()
    }

    /**
     * Resumes the engine when this process was recreated by the system
     * (sticky restart, boot, package replace): the manager is fresh (INIT)
     * and the persisted user intent says the engine should run. The config
     * is generated only when genuinely absent — never overwritten (D1).
     */
    private fun resumeEngineIfIntended() {
        if (manager.state.state != EngineManager.State.INIT) return
        if (!manager.shouldRun()) {
            Log.i(TAG, "no resume: persisted intent says stopped")
            return
        }
        Thread({
            try {
                val ready = manager.ensureConfig()
                if (!ready) {
                    manager.markUnhealthy("configuration unreadable at resume")
                    return@Thread
                }
                // Re-check: the user may have acted during the config step.
                if (manager.state.state == EngineManager.State.INIT && manager.shouldRun()) {
                    manager.start()
                }
            } catch (t: Throwable) {
                Log.e(TAG, "engine resume failed", t)
                manager.markUnhealthy("resume failed: ${t.message}")
            }
        }, "EngineResume").start()
    }

    // --------------------------------------------------------------- watchdog

    private fun startWatchdog() {
        if (watchdogThread?.isAlive == true) return
        watchdogAlive = true
        watchdogThread = Thread({
            var consecutiveFailures = 0
            while (watchdogAlive) {
                try {
                    Thread.sleep(WATCHDOG_INTERVAL_MS)
                } catch (e: InterruptedException) {
                    break
                }
                if (!watchdogAlive) break
                val state = manager.state
                val watchable = state.state == EngineManager.State.ACTIVE
                val probeOk = if (watchable) {
                    val gui = try {
                        manager.guiConfig()
                    } catch (t: Throwable) {
                        null
                    }
                    gui != null && manager.healthOnce(gui.address)
                } else {
                    true
                }
                consecutiveFailures = if (probeOk) 0 else consecutiveFailures + 1
                val decision = WatchdogPolicy.decide(
                    stateActive = watchable,
                    processAlive = if (watchable) manager.isProcessAlive() else null,
                    consecutiveFailures = consecutiveFailures,
                )
                when (decision) {
                    WatchdogPolicy.Decision.NONE -> Unit
                    WatchdogPolicy.Decision.PROBE_FAILED ->
                        Log.w(TAG, "watchdog: health probe failed ($consecutiveFailures)")
                    WatchdogPolicy.Decision.RESTART -> {
                        consecutiveFailures = 0
                        val restarted = manager.attemptAutoRestart(
                            "watchdog: engine unresponsive after ${WatchdogPolicy.FAILURE_THRESHOLD} probes",
                        )
                        if (restarted) {
                            // v1.11.0: the user hears about real restarts.
                            events.notifyWatchdogRestart()
                        } else {
                            manager.markUnhealthy(
                                "engine stopped responding and was not recovered automatically " +
                                    "(auto-restart refused; check the engine log, then start the engine again)",
                            )
                        }
                    }
                }
            }
        }, "EngineWatchdog")
        watchdogThread?.isDaemon = true
        watchdogThread?.start()
    }

    private fun stopWatchdog() {
        watchdogAlive = false
        watchdogThread?.interrupt()
        watchdogThread = null
    }

    // ----------------------------------------------------------- notification

    private fun startInForeground() {
        val notification = buildNotification(manager.state)
        if (Build.VERSION.SDK_INT >= 34) {
            startForeground(
                NOTIFICATION_ID,
                notification,
                ServiceInfo.FOREGROUND_SERVICE_TYPE_SPECIAL_USE,
            )
        } else {
            startForeground(NOTIFICATION_ID, notification)
        }
    }

    private fun updateNotification(state: EngineManager.EngineState) {
        val manager_ = getSystemService(NOTIFICATION_SERVICE) as NotificationManager
        try {
            manager_.notify(NOTIFICATION_ID, buildNotification(state))
        } catch (t: Throwable) {
            Log.w(TAG, "notification update failed", t)
        }
    }

    /**
     * Formats a byte rate for the shade (Locale.ROOT — Latin digits on every
     * device, l10n policy: no Persian digits). Values below 1 kB/s stay raw.
     */
    private fun formatRate(bytesPerSecond: Long): String = when {
        bytesPerSecond >= 1_048_576 ->
            String.format(Locale.ROOT, "%.1f MB/s", bytesPerSecond / 1_048_576.0)
        bytesPerSecond >= 1_024 ->
            String.format(Locale.ROOT, "%.0f kB/s", bytesPerSecond / 1_024.0)
        bytesPerSecond > 0 ->
            String.format(Locale.ROOT, "%d B/s", bytesPerSecond)
        else -> "0 B/s"
    }

    /**
     * Builds the shade text for an ACTIVE engine from the last live
     * aggregate (v1.11.0). Nothing here invents values: until the first
     * successful poll the notification shows the plain running line, and a
     * suspension reason (condition or manual pause) always wins.
     *
     * v1.19.0 (device request): the UL/DL rates ride along in every
     * polled state — including zero folders configured, where the
     * connections deltas are still real data — so the shade always carries
     * the same speed pair as the dashboard. Only the pre-first-poll window
     * falls back to the plain running line.
     */
    private fun activeText(state: EngineManager.EngineState): String {
        val live = lastLive
        if (exiting) return getString(R.string.engine_state_disabled)
        if (live != null && live.suspended) {
            val reason = when (live.suspendReason) {
                "no_wifi" -> getString(R.string.notification_suspended_wifi)
                "not_charging" -> getString(R.string.notification_suspended_charging)
                "no_wifi_or_charger" -> getString(R.string.notification_suspended_both)
                else -> getString(R.string.notification_suspended_manual)
            }
            return reason
        }
        if (live == null) {
            return getString(R.string.engine_state_active)
        }
        val parts = mutableListOf<String>()
        if (live.totalFolders > 0) {
            parts.add(
                getString(
                    R.string.notification_live_uptodate,
                    live.upToDate, live.totalFolders,
                ),
            )
        }
        parts.add(
            getString(
                R.string.notification_live_rates,
                formatRate(live.outRateBytesPerSecond),
                formatRate(live.inRateBytesPerSecond),
            ),
        )
        StatusPoller.formatLastSync(live.lastSyncAtMillis)?.let {
            parts.add(getString(R.string.notification_live_last_sync, it))
        }
        return parts.joinToString(" · ")
    }

    private fun buildNotification(state: EngineManager.EngineState): Notification {
        val launchIntent = Intent(this, MainActivity::class.java)
        val pending = PendingIntent.getActivity(
            this, 0, launchIntent,
            PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
        )
        val text = when (state.state) {
            EngineManager.State.INIT -> getString(R.string.engine_state_init)
            EngineManager.State.STARTING -> getString(R.string.engine_state_starting)
            EngineManager.State.ACTIVE -> activeText(state)
            EngineManager.State.DISABLED -> getString(R.string.engine_state_disabled)
            EngineManager.State.ERROR ->
                // Richer notification (M2): surface the real failure detail so
                // an engine error is actionable from the shade itself.
                getString(R.string.engine_state_error) +
                    (state.detail?.take(120)?.let { " — $it" } ?: "")
        }
        val builder = if (Build.VERSION.SDK_INT >= 26) {
            Notification.Builder(this, CHANNEL_ID)
        } else {
            @Suppress("DEPRECATION")
            Notification.Builder(this)
        }
        // v1.11.0 (WS-A): drawer buttons while the engine runs. Every action
        // targets the service itself so it works with the UI long gone.
        if (state.state == EngineManager.State.ACTIVE ||
            state.state == EngineManager.State.STARTING
        ) {
            builder.addAction(
                0,
                getString(R.string.action_resume_all),
                servicePendingIntent(ACTION_RESUME_ALL, 1),
            )
            builder.addAction(
                0,
                getString(R.string.action_stop_all),
                servicePendingIntent(ACTION_PAUSE_ALL, 2),
            )
            builder.addAction(
                0,
                getString(R.string.action_exit),
                servicePendingIntent(ACTION_EXIT, 3),
            )
        }
        return builder
            // v1.8.0 defect: the status bar showed the launcher
            // mipmap as a squircle silhouette — notification small icons
            // render from the ALPHA channel only. Point at the dedicated
            // living-mark silhouette drawable instead.
            .setSmallIcon(R.drawable.ic_stat_livingmark)
            .setContentTitle(getString(R.string.notification_title))
            .setContentText(text)
            // Build identity in the shade: every notification screenshot
            // identifies the exact running build (D11 principle).
            .setSubText("v" + BuildConfig.VERSION_NAME)
            .setOngoing(true)
            .setContentIntent(pending)
            .build()
    }

    private fun servicePendingIntent(action: String, requestCode: Int): PendingIntent =
        PendingIntent.getService(
            this,
            requestCode,
            Intent(this, EngineService::class.java).setAction(action),
            PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
        )

    private fun createChannel() {
        if (Build.VERSION.SDK_INT >= 26) {
            val channel = NotificationChannel(
                CHANNEL_ID,
                getString(R.string.notification_channel_name),
                NotificationManager.IMPORTANCE_LOW,
            )
            val nm = getSystemService(NOTIFICATION_SERVICE) as NotificationManager
            nm.createNotificationChannel(channel)
        }
    }
}
