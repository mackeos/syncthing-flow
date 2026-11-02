package com.mackeos.syncflow.engine

import android.content.Context
import org.json.JSONObject
import java.io.File
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale

/**
 * v1.11.0 (WS-A): the native poller behind the LIVE status notification.
 *
 * While the engine is ACTIVE this daemon thread reads the same verified REST
 * surface the Dart dashboard uses (paths/shapes mirrored from
 * lib/engine/rest_client.dart), computes the aggregate the shade shows, and
 * reports:
 *  - **Up to date x/y** — folders whose `needBytes` is 0 and are not paused,
 *    over all configured folders. Paused folders are excluded from the
 *    denominator entirely: the user (or a run condition) suspended them on
 *    purpose, and the shade never scolds.
 *  - **Rates** — computed from /rest/system/connections byte-total deltas
 *    between consecutive polls (engine v2 removed per-connection rates;
 *    same math as the Dart dashboard, clamped at zero).
 *  - **Last sync** — the most recent `stateChanged` of a folder that left
 *    the syncing states, formatted HH:mm (Locale.ROOT — Latin digits even
 *    on Persian devices, per l10n policy).
 *  - **Sync completed** transitions — syncing* → idle emits one event per
 *    folder (throttled: at most one per folder per 60 s).
 *  - **Pending devices** — /rest/cluster/pending/devices is checked every
 *    [PENDING_CHECK_EVERY_N] cycles; unseen device IDs emit an event.
 *
 * Honesty: a failed read keeps the previous notification content (the shade
 * never invents values); when the engine is not ACTIVE the poller reports
 * nothing and lets the state-driven notification speak.
 */
class StatusPoller(
    private val appContext: Context,
    private val manager: EngineManager,
) {
    /** Live aggregate delivered to the notification renderer. */
    data class LiveStatus(
        val upToDate: Int,
        val totalFolders: Int,
        val inRateBytesPerSecond: Long,
        val outRateBytesPerSecond: Long,
        val lastSyncAtMillis: Long?,
        val suspended: Boolean,
        val suspendReason: String,
    )

    interface Listener {
        fun onLiveStatus(status: LiveStatus)
        fun onSyncCompleted(folderCount: Int)
        fun onPendingDevice(deviceId: String)
    }

    companion object {
        /** Poll cadence. Local HTTPS reads; deliberately slower than the UI. */
        const val POLL_INTERVAL_MS = 15_000L

        /** Pending-device discovery runs every Nth cycle (cheap but not hot). */
        const val PENDING_CHECK_EVERY_N = 4

        /** Sync-completed events per folder are throttled to this window. */
        const val COMPLETED_THROTTLE_MS = 60_000L

        /** Folder states that mean "still moving bytes". */
        val SYNCING_STATES = setOf("syncing", "sync-preparing", "sync-waiting")

        /** Pure: is a folder "up to date" for the notification count? */
        fun isUpToDate(state: String, needBytes: Long, paused: Boolean): Boolean =
            !paused && state == "idle" && needBytes <= 0

        /** Pure: did this folder just finish a real sync? */
        fun justCompleted(previousState: String?, currentState: String): Boolean =
            previousState != null &&
                previousState in SYNCING_STATES &&
                currentState == "idle"

        /** Pure rate computation from byte totals (clamped at zero). */
        fun computeRate(nowBytes: Long, previousBytes: Long?, dtSeconds: Double): Long {
            if (previousBytes == null || dtSeconds <= 0.0) return 0
            val delta = (nowBytes - previousBytes).coerceAtLeast(0)
            return (delta / dtSeconds).toLong()
        }

        /** Pure: HH:mm rendering of a wall-clock timestamp (Latin digits). */
        fun formatLastSync(millis: Long?): String? {
            if (millis == null || millis <= 0) return null
            val fmt = SimpleDateFormat("HH:mm", Locale.ROOT)
            return fmt.format(Date(millis))
        }

        /**
         * Pure: RFC3339 ("2026-10-22T09:41:07Z", Go's RFC3339Nano with a
         * numeric offset, optional fractional seconds) → epoch millis, or
         * null on garbage. Hand-rolled against Calendar: java.time needs
         * API 26 or desugaring, and this project is minSdk 23 with neither.
         */
        fun parseStateChanged(raw: String?): Long? {
            if (raw.isNullOrEmpty()) return null
            val m = Regex(
                "^([0-9]{4})-([0-9]{2})-([0-9]{2})T([0-9]{2}):([0-9]{2}):([0-9]{2})" +
                    "(?:\\.([0-9]+))?(Z|[+-][0-9]{2}:?[0-9]{2})?$",
            ).find(raw.trim()) ?: return null
            return try {
                val year = m.groupValues[1].toInt()
                val month = m.groupValues[2].toInt()
                val day = m.groupValues[3].toInt()
                val hour = m.groupValues[4].toInt()
                val minute = m.groupValues[5].toInt()
                val second = m.groupValues[6].toInt()
                val cal = java.util.Calendar.getInstance(
                    java.util.TimeZone.getTimeZone("UTC"), Locale.ROOT,
                )
                cal.clear()
                cal.set(year, month - 1, day, hour, minute, second)
                var millis = cal.timeInMillis
                // Fractional seconds: keep millisecond precision only.
                val frac = m.groupValues[7]
                if (frac.isNotEmpty()) {
                    millis += frac.take(3).padEnd(3, '0').toInt()
                }
                // Offset: subtract to land on UTC ("Z" / absent = 0).
                val off = m.groupValues[8]
                if (off.isNotEmpty() && off != "Z") {
                    val sign = if (off[0] == '-') -1 else 1
                    val digits = off.substring(1).replace(":", "")
                    val offHours = digits.substring(0, 2).toInt()
                    val offMinutes = digits.substring(2, 4).toInt()
                    millis -= sign * (offHours * 3_600_000L + offMinutes * 60_000L)
                }
                millis
            } catch (t: Throwable) {
                null
            }
        }
    }

    private val store = RunConditionsStore(appContext)
    @Volatile private var alive = false
    private var thread: Thread? = null
    @Volatile var listener: Listener? = null

    // Per-cycle memory (single poller thread — no locking needed).
    private var cachedFolders: List<Triple<String, String, Boolean>> = emptyList() // (id, label, paused)
    private var previousFolderStates: Map<String, String> = emptyMap()
    private var previousInBytes: Long? = null
    private var previousOutBytes: Long? = null
    private var previousAt: Long? = null
    private var cycleCount = 0L
    private val completedAt = HashMap<String, Long>()
    private val seenPendingDevices = HashSet<String>()
    private var lastSyncAt: Long? = null

    fun start() {
        if (alive) return
        alive = true
        thread = Thread({
            pollLoop()
        }, "EngineStatusPoller").apply {
            isDaemon = true
            start()
        }
    }

    fun stop() {
        alive = false
        thread?.interrupt()
        thread = null
    }

    private fun pollLoop() {
        while (alive) {
            try {
                Thread.sleep(POLL_INTERVAL_MS)
            } catch (e: InterruptedException) {
                break
            }
            if (!alive) break
            // Only meaningful while the engine is ACTIVE; sleeps are cheap.
            if (manager.state.state != EngineManager.State.ACTIVE) continue
            try {
                pollOnce()
            } catch (t: Throwable) {
                manager.logHost("[host] live status poll failed: ${t.javaClass.simpleName}")
            }
        }
    }

    private fun pollOnce() {
        val gui = manager.guiConfig() ?: return
        val cert: File = EngineConfig.httpsCertFile(manager.homeDir())
        cycleCount++

        // ---- folders (config refreshed every cycle; N is small) -------------
        val foldersArray = EngineRest.getArray(gui.address, gui.apiKey, cert, "/rest/config/folders")
        if (foldersArray != null) {
            val parsed = mutableListOf<Triple<String, String, Boolean>>()
            for (i in 0 until foldersArray.length()) {
                val f = foldersArray.optJSONObject(i) ?: continue
                val id = f.optString("id", "")
                if (id.isNotEmpty()) {
                    parsed.add(Triple(id, f.optString("label", "").ifEmpty { id }, f.optBoolean("paused", false)))
                }
            }
            cachedFolders = parsed
        }

        var upToDate = 0
        var completedNow = 0
        val nextStates = HashMap<String, String>()
        for ((id, label, paused) in cachedFolders) {
            val status = EngineRest.getJson(
                gui.address, gui.apiKey, cert, "/rest/db/status",
                query = mapOf("folder" to id),
            ) ?: continue
            val state = status.optString("state", "")
            val needBytes = status.optLong("needBytes", 0)
            nextStates[id] = state
            if (isUpToDate(state, needBytes, paused)) upToDate++
            if (!paused && justCompleted(previousFolderStates[id], state)) {
                completedNow++
                parseStateChanged(status.optString("stateChanged", ""))?.let { at ->
                    if (at > (lastSyncAt ?: 0)) lastSyncAt = at
                }
                val now = System.currentTimeMillis()
                val last = completedAt[id] ?: 0
                if (now - last > COMPLETED_THROTTLE_MS) {
                    completedAt[id] = now
                    manager.logHost("[host] sync completed: $label")
                }
            }
        }
        previousFolderStates = nextStates

        // ---- rates from /rest/system/connections deltas ----------------------
        var inRate = 0L
        var outRate = 0L
        val conns = EngineRest.getJson(gui.address, gui.apiKey, cert, "/rest/system/connections")
        if (conns != null) {
            // Shape (verified, mirrors ConnectionsSnapshot.fromJson):
            // {"total": {"inBytesTotal": N, "outBytesTotal": M, ...}, ...}
            val total = conns.optJSONObject("total")
            val totalIn = total?.optLong("inBytesTotal", 0) ?: 0L
            val totalOut = total?.optLong("outBytesTotal", 0) ?: 0L
            val now = System.currentTimeMillis()
            val dt = previousAt?.let { (now - it) / 1000.0 } ?: 0.0
            inRate = computeRate(totalIn, previousInBytes, dt)
            outRate = computeRate(totalOut, previousOutBytes, dt)
            previousInBytes = totalIn
            previousOutBytes = totalOut
            previousAt = now
        }

        val live = LiveStatus(
            upToDate = upToDate,
            totalFolders = cachedFolders.size,
            inRateBytesPerSecond = inRate,
            outRateBytesPerSecond = outRate,
            lastSyncAtMillis = lastSyncAt,
            suspended = store.suspended,
            suspendReason = store.suspendReason,
        )

        // ---- pending devices (every Nth cycle) -------------------------------
        if (cycleCount % PENDING_CHECK_EVERY_N == 0L && store.eventsEnabled) {
            val pending = EngineRest.getJson(
                gui.address, gui.apiKey, cert, "/rest/cluster/pending/devices",
            )
            if (pending != null) {
                pending.keys().forEach { key ->
                    val value: JSONObject? = pending.optJSONObject(key)
                    if (value != null && seenPendingDevices.add(key)) {
                        listener?.onPendingDevice(key)
                    }
                }
            }
        }

        listener?.onLiveStatus(live)
        if (completedNow > 0 && store.eventsEnabled) {
            listener?.onSyncCompleted(completedNow)
        }
    }
}
