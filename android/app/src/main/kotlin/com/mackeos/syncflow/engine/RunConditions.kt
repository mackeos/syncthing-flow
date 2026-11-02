package com.mackeos.syncflow.engine

import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.net.ConnectivityManager
import android.net.Network
import android.net.NetworkCapabilities
import android.os.BatteryManager
import android.util.Log
import org.json.JSONArray

/**
 * v1.11.0 "Always-on" (WS-A): user-configured run conditions that suspend or
 * resume synchronization automatically.
 *
 * Two independent switches, both DEFAULT OFF (the app never changes sync
 * behavior the user did not ask for):
 *  - **Wi-Fi only** — pause all folders while the device has no Wi-Fi
 *    (Ethernet counts as unmetered too; mobile data / no network suspends).
 *  - **Charging only** — pause all folders while the device is not charging.
 *
 * Enforcement lives NATIVELY (service + receiver scope), not in the Flutter
 * UI: conditions must keep working while the app is closed — that is the
 * whole point of "always-on". The mechanism is the engine's config API:
 * pausing a folder PATCHes `/rest/config/folders/{id}` `paused=true` (the
 * same verified surface the Dart settings editor uses), so the ENGINE itself
 * stops moving files for that folder; the process keeps running so it can
 * resume instantly and stay discoverable.
 *
 * Honesty rules (no fake states):
 *  - only folders THIS feature paused are resumed afterwards (the set is
 *    recorded durably) — a folder the user paused manually in the UI is
 *    never silently resumed by a condition flip;
 *  - the current suspension state and its reason are persisted, so the
 *    notification, the UI and a reboot agree;
 *  - the pure decision lives in [RunConditionsPolicy] (unit tested); the
 *    system probes are thin and verified by integration on device.
 */
object RunConditionsPolicy {

    enum class Reason { NONE, NO_WIFI, NOT_CHARGING, NO_WIFI_AND_NOT_CHARGING }

    /**
     * The single decision function: true = folders should be suspended.
     * `onWifi` means an unmetered, internet-capable network is active
     * (Wi-Fi or Ethernet); `charging` includes AC/USB/wireless.
     */
    fun shouldSuspend(
        wifiOnly: Boolean,
        chargingOnly: Boolean,
        onWifi: Boolean,
        charging: Boolean,
    ): Reason {
        val noWifi = wifiOnly && !onWifi
        val noCharger = chargingOnly && !charging
        return when {
            noWifi && noCharger -> Reason.NO_WIFI_AND_NOT_CHARGING
            noWifi -> Reason.NO_WIFI
            noCharger -> Reason.NOT_CHARGING
            else -> Reason.NONE
        }
    }

    /** Human-readable reason key for the persisted state / notification. */
    fun reasonKey(reason: Reason): String = when (reason) {
        Reason.NONE -> "none"
        Reason.NO_WIFI -> "no_wifi"
        Reason.NOT_CHARGING -> "not_charging"
        Reason.NO_WIFI_AND_NOT_CHARGING -> "no_wifi_or_charger"
    }
}

/**
 * Pure decision for boot resume (v1.11.0): the engine resumes after boot
 * only when the persisted run intent says it was running AND the explicit
 * "resume after boot" switch allows it (default ON — matches the previous
 * always-resume behavior; the switch makes it visible and revocable).
 */
object BootPolicy {
    fun shouldResume(shouldRun: Boolean, resumeAfterBootEnabled: Boolean): Boolean =
        shouldRun && resumeAfterBootEnabled
}

/**
 * Pure transition decision for [FolderSuspender.applyConditions] — which
 * action (if any) the condition evaluation should take given the persisted
 * suspension state and the policy reason. Unit tested.
 *
 * v1.11.1 fix (field audit): an explicit MANUAL suspension — the
 * notification drawer's "Stop All" button, reason `manual` — is the
 * user's decision. Before this guard, the next network or power event
 * with satisfied conditions silently RESUMED every folder the user had
 * just stopped: `reason == NONE && suspended -> resumeAll()` did not
 * distinguish who suspended. Now a manual suspension is only ever lifted
 * by the drawer's "Resume All" (or an explicit bridge call), never by an
 * automatic condition evaluation.
 */
object SuspensionDecision {

    /** Reason key recorded by the drawer's Stop All button. */
    const val MANUAL_REASON = "manual"

    enum class Action { NONE, RESUME, PAUSE, UPDATE_REASON }

    fun decide(
        currentSuspended: Boolean,
        currentReason: String,
        reason: RunConditionsPolicy.Reason,
    ): Action = when {
        currentSuspended && currentReason == MANUAL_REASON -> Action.NONE
        reason == RunConditionsPolicy.Reason.NONE && currentSuspended -> Action.RESUME
        reason != RunConditionsPolicy.Reason.NONE && !currentSuspended -> Action.PAUSE
        reason != RunConditionsPolicy.Reason.NONE && currentSuspended &&
            currentReason != RunConditionsPolicy.reasonKey(reason) -> Action.UPDATE_REASON
        else -> Action.NONE
    }
}

/**
 * Durable store for the v1.11.0 background switches and the live suspension
 * state. Plain SharedPreferences — the same seam [EngineManager] uses for
 * the run intent, so the service, the receiver and the bridge agree even
 * across process death.
 */
class RunConditionsStore(context: Context) {

    companion object {
        const val PREFS_FILE = "run_conditions"
        const val KEY_WIFI_ONLY = "wifi_only"
        const val KEY_CHARGING_ONLY = "charging_only"
        const val KEY_RESUME_AFTER_BOOT = "resume_after_boot"
        const val KEY_EVENTS_ENABLED = "events_enabled"
        const val KEY_SUSPENDED = "suspended"
        const val KEY_SUSPEND_REASON = "suspend_reason"
        const val KEY_SUSPENDED_FOLDERS = "suspended_folders"
    }

    private val prefs =
        context.getSharedPreferences(PREFS_FILE, Context.MODE_PRIVATE)

    // ---- switches (defaults OFF / ON / ON — never surprise the user) ----

    val wifiOnly: Boolean get() = prefs.getBoolean(KEY_WIFI_ONLY, false)
    val chargingOnly: Boolean get() = prefs.getBoolean(KEY_CHARGING_ONLY, false)
    val resumeAfterBoot: Boolean get() = prefs.getBoolean(KEY_RESUME_AFTER_BOOT, true)
    val eventsEnabled: Boolean get() = prefs.getBoolean(KEY_EVENTS_ENABLED, true)

    fun setWifiOnly(value: Boolean) =
        prefs.edit().putBoolean(KEY_WIFI_ONLY, value).apply()

    fun setChargingOnly(value: Boolean) =
        prefs.edit().putBoolean(KEY_CHARGING_ONLY, value).apply()

    fun setResumeAfterBoot(value: Boolean) =
        prefs.edit().putBoolean(KEY_RESUME_AFTER_BOOT, value).apply()

    fun setEventsEnabled(value: Boolean) =
        prefs.edit().putBoolean(KEY_EVENTS_ENABLED, value).apply()

    // ---- live suspension state ----

    var suspended: Boolean
        get() = prefs.getBoolean(KEY_SUSPENDED, false)
        set(value) = prefs.edit().putBoolean(KEY_SUSPENDED, value).apply()

    var suspendReason: String
        get() = prefs.getString(KEY_SUSPEND_REASON, "none") ?: "none"
        set(value) = prefs.edit().putString(KEY_SUSPEND_REASON, value).apply()

    /** Folder IDs this feature paused; resume touches ONLY these. */
    var suspendedFolders: List<String>
        get() {
            val raw = prefs.getString(KEY_SUSPENDED_FOLDERS, null) ?: return emptyList()
            return try {
                val array = JSONArray(raw)
                (0 until array.length()).mapNotNull { i ->
                    if (array.isNull(i)) null else array.getString(i)
                }
            } catch (t: Throwable) {
                Log.w("RunConditions", "suspended_folders unreadable", t)
                emptyList()
            }
        }
        set(value) {
            val array = JSONArray()
            value.forEach { array.put(it) }
            prefs.edit().putString(KEY_SUSPENDED_FOLDERS, array.toString()).apply()
        }

    fun clearSuspension() {
        prefs.edit()
            .putBoolean(KEY_SUSPENDED, false)
            .putString(KEY_SUSPEND_REASON, "none")
            .putString(KEY_SUSPENDED_FOLDERS, "[]")
            .apply()
    }
}

/**
 * Thin system-state probes for the two conditions. Network state uses the
 * modern [ConnectivityManager.NetworkCallback]-era API surface (the probe
 * itself only needs minSdk-23 APIs; the API-24 service callback is guarded
 * at its registration site); charging state reads the sticky battery
 * broadcast (upstream-proven).
 */
object SystemProbes {

    /**
     * True when the default network is internet-capable AND unmetered in
     * practice: Wi-Fi or Ethernet transport. VPN-only or mobile transports
     * answer false (the engine must not burn mobile data behind the user's
     * back when "Wi-Fi only" is on).
     */
    fun onWifi(context: Context): Boolean {
        val cm =
            context.getSystemService(Context.CONNECTIVITY_SERVICE) as? ConnectivityManager
                ?: return false
        val network = cm.activeNetwork ?: return false
        val caps = cm.getNetworkCapabilities(network) ?: return false
        if (!caps.hasCapability(NetworkCapabilities.NET_CAPABILITY_INTERNET)) {
            return false
        }
        return caps.hasTransport(NetworkCapabilities.TRANSPORT_WIFI) ||
            caps.hasTransport(NetworkCapabilities.TRANSPORT_ETHERNET)
    }

    /** True while the device is plugged in (AC, USB, wireless or Dock). */
    fun charging(context: Context): Boolean {
        val intent =
            context.registerReceiver(null, IntentFilter(Intent.ACTION_BATTERY_CHANGED))
                ?: return false
        val status = intent.getIntExtra(BatteryManager.EXTRA_STATUS, -1)
        if (status == BatteryManager.BATTERY_STATUS_CHARGING ||
            status == BatteryManager.BATTERY_STATUS_FULL
        ) {
            return true
        }
        val plugged = intent.getIntExtra(BatteryManager.EXTRA_PLUGGED, 0)
        return plugged == BatteryManager.BATTERY_PLUGGED_AC ||
            plugged == BatteryManager.BATTERY_PLUGGED_USB ||
            plugged == BatteryManager.BATTERY_PLUGGED_WIRELESS
    }
}
