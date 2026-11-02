package com.mackeos.syncflow.engine

import android.Manifest
import android.app.Activity
import android.content.Context
import android.content.pm.PackageManager
import android.os.Build
import java.lang.ref.WeakReference

/**
 * POST_NOTIFICATIONS runtime-permission plumbing (Android 13+).
 *
 * M2 change: the M1 behavior fired the system dialog at activity creation,
 * before any explanation existed. Since M2 the Dart onboarding panel explains
 * what the notification is for and then calls the bridge explicitly — this
 * object is the platform side of that flow.
 *
 * Pure state transitions live in [PermissionState] (unit-tested on the JVM);
 * the Android glue records the foreground activity via a weak reference so a
 * bridge call can raise the system dialog without leaking the activity.
 */
object NotificationPermission {
    const val REQUEST_CODE = 1001

    private var activityRef: WeakReference<Activity>? = null
    val state = PermissionState()

    fun attachActivity(activity: Activity) {
        activityRef = WeakReference(activity)
    }

    fun detachActivity(activity: Activity) {
        if (activityRef?.get() === activity) activityRef = null
    }

    /**
     * Raises the system permission dialog when needed.
     *
     * Returns a map for the Dart bridge: {asked, granted, sdkInt, error?}.
     * `granted` is null while the dialog is pending (the asynchronous answer
     * arrives in [onPermissionsResult]). No fake success: when no activity is
     * attached the map says so via `error` and granted=false.
     */
    @android.annotation.SuppressLint("InlinedApi")
    fun request(context: Context): Map<String, Any?> {
        val sdk = Build.VERSION.SDK_INT
        if (sdk < 33) {
            return mapOf("asked" to false, "granted" to true, "sdkInt" to sdk)
        }
        if (currentlyGranted(context)) {
            return mapOf("asked" to false, "granted" to true, "sdkInt" to sdk)
        }
        val activity = activityRef?.get()
        return if (activity == null) {
            mapOf(
                "asked" to false,
                "granted" to false,
                "sdkInt" to sdk,
                "error" to "no-activity",
            )
        } else {
            state.markAsked()
            activity.requestPermissions(
                arrayOf(Manifest.permission.POST_NOTIFICATIONS),
                REQUEST_CODE,
            )
            mapOf("asked" to true, "granted" to null, "sdkInt" to sdk)
        }
    }

    /** Called by MainActivity.onRequestPermissionsResult. */
    fun onPermissionsResult(granted: Boolean) {
        state.recordResult(granted)
    }

    /** {granted, askedOnce, sdkInt} — read-only state for the settings UI. */
    @android.annotation.SuppressLint("InlinedApi")
    fun stateMap(context: Context): Map<String, Any?> = mapOf(
        "granted" to if (Build.VERSION.SDK_INT < 33) true else currentlyGranted(context),
        "askedOnce" to state.askedOnce,
        "sdkInt" to Build.VERSION.SDK_INT,
    )

    private fun currentlyGranted(context: Context): Boolean =
        context.checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) ==
            PackageManager.PERMISSION_GRANTED
}

/**
 * Pure permission state transitions (no Android imports) — unit-testable.
 * `lastResult` starts null (never answered); [recordResult] overwrites with
 * the most recent system answer, mirroring the platform semantics where the
 * user may change the grant in system settings at any time.
 */
class PermissionState {
    var askedOnce = false
        private set

    var lastResult: Boolean? = null
        private set

    fun markAsked() {
        askedOnce = true
    }

    fun recordResult(granted: Boolean) {
        lastResult = granted
    }
}
