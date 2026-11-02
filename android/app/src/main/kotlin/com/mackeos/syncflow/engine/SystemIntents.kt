package com.mackeos.syncflow.engine

import android.app.Activity
import android.content.ActivityNotFoundException
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.os.PowerManager
import android.util.Log
import java.util.Locale
import java.lang.ref.WeakReference

/**
 * M5 system-intent helpers that need a foreground activity:
 * battery-optimization exemption request (D18) and the external-browser
 * Web GUI action (D7 — never a WebView, API key never in the URL).
 *
 * Both actions are fire-and-observe: the platform cannot report the final
 * grant synchronously, so the map returned to Dart says what was OBSERVED
 * (intent opened / browser absent) and the Dart side re-queries state when
 * the user comes back — the same honest pattern as the storage-permission
 * flow.
 */
object SystemIntents {

    private const val TAG = "SystemIntents"
    private var activityRef: WeakReference<Activity>? = null

    fun attachActivity(activity: Activity) {
        activityRef = WeakReference(activity)
    }

    fun detachActivity(activity: Activity) {
        if (activityRef?.get() === activity) activityRef = null
    }

    fun batteryState(context: Context): Map<String, Any?> {
        val pm = context.getSystemService(Context.POWER_SERVICE) as PowerManager
        // isIgnoringBatteryOptimizations exists since API 23; minSdk is 24 (D2).
        val ignoring = pm.isIgnoringBatteryOptimizations(context.packageName)
        return mapOf(
            "ignoring" to ignoring,
            "sdkInt" to Build.VERSION.SDK_INT,
        )
    }

    /**
     * Raises the system "Allow app to ignore battery optimizations?" dialog.
     * The user still answers explicitly — this only shows the prompt; the
     * state must be re-read afterwards.
     */
    fun requestBatteryExemption(context: Context): Map<String, Any?> {
        val activity = activityRef?.get()
        if (activity == null || activity.isFinishing) {
            return mapOf("opened" to false, "error" to "No foreground activity to raise the system dialog.")
        }
        val intent = Intent(android.provider.Settings.ACTION_REQUEST_IGNORE_BATTERY_OPTIMIZATIONS)
            .setData(Uri.parse("package:${context.packageName}"))
        return try {
            activity.startActivity(intent)
            mapOf("opened" to true)
        } catch (t: ActivityNotFoundException) {
            // Some ROMs ship without the dialog; fall back to the general
            // battery-optimization list where the app can be excluded.
            val fallback = Intent(android.provider.Settings.ACTION_IGNORE_BATTERY_OPTIMIZATION_SETTINGS)
            return try {
                activity.startActivity(fallback)
                mapOf("opened" to true, "fallback" to true)
            } catch (t2: ActivityNotFoundException) {
                Log.w(TAG, "battery exemption intents unavailable", t2)
                mapOf(
                    "opened" to false,
                    "error" to "This Android build does not expose battery-optimization settings; " +
                        "the engine still runs but the system may stop it under heavy load.",
                )
            }
        }
    }

    /**
     * Opens the engine Web GUI in the EXTERNAL browser (decision D7:
     * no WebView). The URL carries no API key — the GUI session authenticates
     * through the engine's own mechanism; the user sees the browser's
     * self-signed-certificate warning for the engine's local HTTPS endpoint
     * (expected, explained in the app's confirmation dialog).
     */
    fun openWebGui(url: String): Map<String, Any?> {
        val activity = activityRef?.get()
        if (activity == null || activity.isFinishing) {
            return mapOf("opened" to false, "error" to "No foreground activity to open the browser.")
        }
        return try {
            activity.startActivity(Intent(Intent.ACTION_VIEW, Uri.parse(url)))
            mapOf("opened" to true)
        } catch (t: ActivityNotFoundException) {
            mapOf(
                "opened" to false,
                "error" to "No browser is installed on this device.",
            )
        }
    }

    // ---- v1.11.0 (WS-A): OEM battery-killer / autostart guidance -----------

    /**
     * Known per-OEM entry points for the "allow autostart / unrestricted
     * background" screens. OEMs keep MOVING these activities between
     * versions, so every candidate is best-effort: the first one that
     * resolves wins, and when none does the app's own system-details page
     * opens (always available) — the honest, documented fallback.
     */
    private val oemCandidates: List<Pair<String, Array<String>>> = listOf(
        "xiaomi" to arrayOf(
            "com.miui.securitycenter/com.miui.permcenter.autostart.AutoStartManagementActivity",
        ),
        "redmi" to arrayOf(
            "com.miui.securitycenter/com.miui.permcenter.autostart.AutoStartManagementActivity",
        ),
        "poco" to arrayOf(
            "com.miui.securitycenter/com.miui.permcenter.autostart.AutoStartManagementActivity",
        ),
        "huawei" to arrayOf(
            "com.huawei.systemmanager/.startupmgr.StartupNormalAppListActivity",
            "com.huawei.systemmanager/.appcontrol.activity.StartupAppControlActivity",
        ),
        "honor" to arrayOf(
            "com.huawei.systemmanager/.startupmgr.StartupNormalAppListActivity",
        ),
        "oppo" to arrayOf(
            "com.coloros.safecenter/.permission.startup.StartupAppListActivity",
            "com.coloros.safecenter/com.coloros.safecenter.startupapp.StartupAppListActivity",
            "com.oppo.safe/.permission.startup.StartupAppListActivity",
        ),
        "oneplus" to arrayOf(
            "com.coloros.safecenter/.permission.startup.StartupAppListActivity",
            "com.oneplus.security/.chainstart.ChainStartListActivity",
        ),
        "realme" to arrayOf(
            "com.coloros.safecenter/.permission.startup.StartupAppListActivity",
        ),
        "vivo" to arrayOf(
            "com.vivo.permissionmanager/.activity.BgStartUpManagerActivity",
            "com.iqoo.secure/.ui.phoneoptimize.BgStartUpManager",
        ),
        "iqoo" to arrayOf(
            "com.iqoo.secure/.ui.phoneoptimize.BgStartUpManager",
        ),
        "samsung" to arrayOf(
            "com.samsung.android.lox/.battery.BatteryActivity",
        ),
        "asus" to arrayOf(
            "com.asus.mobilemanager/.entry.FunctionMainActivity",
        ),
    )

    /**
     * Tries the manufacturer's autostart / background-restrictions screen;
     * falls back to this app's system details page (battery & background
     * controls live there on stock Android). Returns what was OBSERVED —
     * never a claim about what the user does afterwards.
     */
    fun openOemAutostartSettings(context: Context): Map<String, Any?> {
        val manufacturer = (android.os.Build.MANUFACTURER ?: "").lowercase(Locale.ROOT).trim()
        val candidates = oemCandidates
            .filter { manufacturer.startsWith(it.first) }
            .flatMap { it.second.toList() }
        for (component in candidates) {
            val intent = Intent().setComponent(
                android.content.ComponentName.unflattenFromString(component),
            )
            intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            try {
                context.startActivity(intent)
                Log.i(TAG, "OEM autostart screen opened: $component")
                return mapOf("opened" to true)
            } catch (t: Throwable) {
                Log.i(TAG, "OEM component unavailable: $component")
            }
        }
        // Fallback: the app's own system settings page — always resolvable,
        // holds the battery/background controls on stock Android.
        return try {
            context.startActivity(
                Intent(android.provider.Settings.ACTION_APPLICATION_DETAILS_SETTINGS)
                    .setData(Uri.parse("package:${context.packageName}"))
                    .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK),
            )
            mapOf("opened" to true, "fallback" to true)
        } catch (t: Throwable) {
            Log.w(TAG, "app-details fallback failed", t)
            mapOf(
                "opened" to false,
                "error" to "No manufacturer settings page is available on this device.",
            )
        }
    }
}
