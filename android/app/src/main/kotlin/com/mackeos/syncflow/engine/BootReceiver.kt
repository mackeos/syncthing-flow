package com.mackeos.syncflow.engine

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.os.Build
import android.util.Log

/**
 * M5 background hardening (decision D18): resumes the engine after a
 * device reboot or an app update — but ONLY when a configuration exists AND
 * the persisted user intent says the engine was running. The receiver never
 * creates configuration, never starts an engine the user stopped, and
 * delegates the actual start (config handling, notification, watchdog) to
 * [EngineService] via a plain foreground-service start.
 *
 * Upstream reference: syncthing/syncthing-android `receiver/BootReceiver.java`
 * (same BOOT_COMPLETED + MY_PACKAGE_REPLACED pattern, exported=false — the
 * system delivers protected broadcasts to non-exported receivers).
 */
class BootReceiver : BroadcastReceiver() {

    companion object {
        private const val TAG = "BootReceiver"
    }

    override fun onReceive(context: Context, intent: Intent) {
        val action = intent.action
        if (action != Intent.ACTION_BOOT_COMPLETED &&
            action != Intent.ACTION_MY_PACKAGE_REPLACED
        ) {
            return
        }
        val configFile = EngineConfig.configFile(context.getFilesDir())
        if (!configFile.exists()) {
            Log.i(TAG, "no engine configuration yet; nothing to resume")
            return
        }
        val app = context.applicationContext as? com.mackeos.syncflow.SyncthingFlowApp
        val shouldRun = try {
            app?.engineManager?.shouldRun() ?: false
        } catch (t: Throwable) {
            Log.w(TAG, "could not read run intent", t)
            false
        }
        if (!shouldRun) {
            Log.i(TAG, "persisted intent says stopped; not resuming after $action")
            return
        }
        // v1.11.0 (WS-A): explicit "resume after boot" switch (default ON —
        // this receiver always resumed before the switch existed; the switch
        // makes the behavior visible and revocable from the settings).
        val resumeAfterBoot = RunConditionsStore(context).resumeAfterBoot
        if (!BootPolicy.shouldResume(shouldRun = true, resumeAfterBootEnabled = resumeAfterBoot)) {
            Log.i(TAG, "resume-after-boot switch is off; not resuming after $action")
            return
        }
        Log.i(TAG, "resuming engine after $action")
        val service = Intent(context, EngineService::class.java)
            .setAction(EngineService.ACTION_START)
        try {
            if (Build.VERSION.SDK_INT >= 26) {
                context.startForegroundService(service)
            } else {
                context.startService(service)
            }
        } catch (t: Throwable) {
            // Background FGS-start restrictions on some OEM skins can reject
            // the start; the sticky service restart remains the second path.
            Log.w(TAG, "fgs start after $action rejected", t)
        }
    }
}
