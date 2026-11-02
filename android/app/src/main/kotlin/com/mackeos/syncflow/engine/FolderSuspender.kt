package com.mackeos.syncflow.engine

import android.content.Context
import org.json.JSONObject
import java.io.File

/**
 * v1.11.0 (WS-A): applies run conditions and the notification-drawer buttons
 * by pausing/resuming ALL folders through the engine config API.
 *
 * Design constraints:
 *  - **Surgical resume.** Only folders THIS class paused are resumed: the
 *    IDs are recorded durably ([RunConditionsStore.suspendedFolders]) at
 *    pause time. A folder the user paused manually before a suspension is
 *    never silently resumed by a condition flip or the Resume All button.
 *  - **Honest bookkeeping.** Every pause/resume outcome is written to the
 *    engine log ("[host] ..."), the persisted suspension flag + reason are
 *    kept in sync, and partial failures are reported truthfully (the
 *    suspension stays active for the folders that were actually paused).
 *  - **Worker threads only.** Every network call here blocks; callers wrap
 *    invocations in their own worker thread.
 *
 * The pure folder-selection logic is factored into [FolderPlan] and unit
 * tested; this class is the thin IO executor around it.
 */
class FolderSuspender(
    private val appContext: Context,
    private val manager: EngineManager,
) {
    companion object {
        /** Reason recorded when the user pauses from the drawer (Stop All). */
        const val MANUAL_REASON = SuspensionDecision.MANUAL_REASON
    }

    private val store = RunConditionsStore(appContext)

    // ------------------------------------------------------------- planning

    /**
     * Pure decision of which folder IDs to PAUSE given the config list and
     * the desired state. Verified against the real engine config surface:
     * `paused` is absent/JSON-false on running folders.
     */
    object FolderPlan {
        /** Folders that would need a `paused=true` PATCH (currently running). */
        fun toPause(folders: List<Pair<String, Boolean>>): List<String> =
            folders.filter { !it.second }.map { it.first }

        /**
         * Folders to RESUME from a recorded suspension set: only IDs that
         * still exist in the config AND are currently paused (a folder
         * deleted or re-paused by the user meanwhile is left alone).
         */
        fun toResume(recordedIds: List<String>, folders: List<Pair<String, Boolean>>): List<String> {
            val pausedNow = folders.filter { it.second }.map { it.first }.toSet()
            return recordedIds.filter { it in pausedNow }
        }
    }

    // --------------------------------------------------------------- state

    data class SuspensionState(
        val suspended: Boolean,
        val reason: String,
    )

    fun state(): SuspensionState =
        SuspensionState(suspended = store.suspended, reason = store.suspendReason)

    // ------------------------------------------------------------ execution

    /** Reads the configured folders as (id, paused) pairs; null on failure. */
    private fun readFolders(): List<Pair<String, Boolean>>? {
        val gui = manager.guiConfig() ?: return null
        val cert = EngineConfig.httpsCertFile(manager.homeDir())
        val body = EngineRest.getArray(
            gui.address, gui.apiKey, cert, "/rest/config/folders",
        ) ?: return null
        val out = mutableListOf<Pair<String, Boolean>>()
        for (i in 0 until body.length()) {
            val folder = body.optJSONObject(i) ?: continue
            val id = folder.optString("id", "")
            if (id.isNotEmpty()) out.add(id to folder.optBoolean("paused", false))
        }
        return out
    }

    private fun patchPaused(guiAddress: String, apiKey: String, cert: File, folderId: String, paused: Boolean): Boolean {
        val body = JSONObject().put("paused", paused)
        // v1.11.1 (audit): folder IDs are user-chosen and may contain spaces
        // or other characters that are illegal in a URL path segment — the
        // Dart client has always encoded them (Uri.encodeComponent); mirror
        // that here or conditions enforcement 404s on such folders.
        val encoded = java.net.URLEncoder.encode(folderId, "UTF-8")
        val code = EngineRest.patchJson(
            guiAddress, apiKey, cert, "/rest/config/folders/$encoded", body,
        )
        return code == 200
    }

    /**
     * Pauses every running folder. `reason` is one of
     * [RunConditionsPolicy.reasonKey] values (or "manual" for the drawer
     * button). Returns true when ALL targeted folders were actually paused.
     */
    fun pauseAll(reason: String): Boolean {
        val gui = manager.guiConfig() ?: run {
            manager.logHost("[host] run conditions: engine config unreadable; cannot pause")
            return false
        }
        val cert = EngineConfig.httpsCertFile(manager.homeDir())
        val folders = readFolders() ?: run {
            manager.logHost("[host] run conditions: folder list unreadable; cannot pause")
            return false
        }
        val targets = FolderPlan.toPause(folders)
        if (targets.isEmpty()) {
            // Nothing running — still record the state so the UI/reason agree.
            store.suspended = true
            store.suspendReason = reason
            store.suspendedFolders = store.suspendedFolders
            manager.logHost("[host] sync paused ($reason): nothing running")
            return true
        }
        val pausedIds = mutableListOf<String>()
        for (id in targets) {
            val ok = patchPaused(gui.address, gui.apiKey, cert, id, true)
            if (ok) pausedIds.add(id)
        }
        val complete = pausedIds.size == targets.size
        // Record what WE paused (merged with any earlier suspension set).
        store.suspendedFolders = (store.suspendedFolders + pausedIds).distinct()
        store.suspended = true
        store.suspendReason = reason
        manager.logHost(
            "[host] sync paused ($reason): ${pausedIds.size}/${targets.size} folders paused" +
                if (complete) "" else " (partial — retry on next condition evaluation)",
        )
        return complete
    }

    /**
     * Resumes exactly the folders this feature paused. Returns true when the
     * suspension is fully cleared (no recorded folder left paused).
     */
    fun resumeAll(): Boolean {
        val gui = manager.guiConfig() ?: run {
            manager.logHost("[host] run conditions: engine config unreadable; cannot resume")
            return false
        }
        val cert = EngineConfig.httpsCertFile(manager.homeDir())
        val recorded = store.suspendedFolders
        if (!store.suspended && recorded.isEmpty()) return true
        val folders = readFolders() ?: return false
        val targets = FolderPlan.toResume(recorded, folders)
        var failures = 0
        for (id in targets) {
            val ok = patchPaused(gui.address, gui.apiKey, cert, id, false)
            if (!ok) failures++
        }
        if (failures > 0) {
            manager.logHost("[host] sync resume: $failures folder(s) failed to resume; suspension kept")
            return false
        }
        store.clearSuspension()
        manager.logHost(
            if (targets.isEmpty()) "[host] sync resumed (nothing recorded to resume)"
            else "[host] sync resumed: ${targets.size} folder(s)",
        )
        return true
    }

    /**
     * Evaluates the run conditions against the live system state and applies
     * the transition (suspend / resume) when one is due. Safe to call from
     * any trigger (service start, broadcasts, the Dart bridge); the policy
     * itself is pure and unit tested ([SuspensionDecision]).
     */
    fun applyConditions(): SuspensionState {
        val reason = RunConditionsPolicy.shouldSuspend(
            wifiOnly = store.wifiOnly,
            chargingOnly = store.chargingOnly,
            onWifi = SystemProbes.onWifi(appContext),
            charging = SystemProbes.charging(appContext),
        )
        val current = state()
        when (SuspensionDecision.decide(current.suspended, current.reason, reason)) {
            SuspensionDecision.Action.RESUME -> resumeAll()
            SuspensionDecision.Action.PAUSE ->
                pauseAll(RunConditionsPolicy.reasonKey(reason))
            SuspensionDecision.Action.UPDATE_REASON ->
                // Already suspended by a condition but the reason changed
                // (e.g. lost Wi-Fi AND unplugged): keep folders paused,
                // update the reason so the notification stays truthful.
                store.suspendReason = RunConditionsPolicy.reasonKey(reason)
            SuspensionDecision.Action.NONE -> Unit
        }
        return state()
    }

    /** Clears a manual/user suspension WITHOUT resuming folders (Exit path). */
    fun forgetSuspension() = store.clearSuspension()
}
