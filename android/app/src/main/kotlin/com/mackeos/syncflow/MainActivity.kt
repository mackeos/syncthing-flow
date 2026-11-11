package com.mackeos.syncflow

import android.content.Intent
import android.content.pm.PackageManager
import android.os.Bundle
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import com.mackeos.syncflow.engine.EngineBridge
import com.mackeos.syncflow.engine.LauncherIcon
import com.mackeos.syncflow.engine.NotificationPermission
import com.mackeos.syncflow.engine.SystemIntents
import com.mackeos.syncflow.storage.ShareInbound
import com.mackeos.syncflow.storage.StorageBridge

// v1.18.0: FlutterFragmentActivity (instead of FlutterActivity) — the
// local_auth BiometricPrompt gate requires a FragmentActivity host. The
// embedding exposes the same overrides this file relies on
// (configureFlutterEngine / onNewIntent / onActivityResult), so every
// channel, shortcut, and share-target path is unchanged.
class MainActivity : FlutterFragmentActivity() {

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val app = application as SyncthingFlowApp
        EngineBridge.install(
            manager = app.engineManager,
            messenger = flutterEngine.dartExecutor.binaryMessenger,
            appContext = applicationContext,
        )
        // M3: SAF folder picking + storage permissions for the engine.
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "com.mackeos.syncflow/storage",
        ).setMethodCallHandler { call, result ->
            StorageBridge.handle(applicationContext, call.method, call.arguments, result)
        }
        // M6: launcher icon switcher (D24).
        LauncherIcon.install(applicationContext, flutterEngine.dartExecutor.binaryMessenger)
        // v1.14.0: launcher-intent routing (share screen vs Home).
        IntentRouter.install(flutterEngine)
        // v1.12.0: share-target inbound staging (ACTION_SEND / SEND_MULTIPLE).
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "com.mackeos.syncflow/share",
        ).setMethodCallHandler { call, result ->
            ShareInbound.handle(applicationContext, call.method, call.arguments, result)
        }
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        // v1.15.0: a launcher shortcut can COLD-start the app; stage the
        // action before Dart runs so the shell's startup pull delivers it
        // (a fire-and-forget invoke would be silently dropped).
        IntentRouter.stageFromIntent(intent)
        // M2: the POST_NOTIFICATIONS dialog is raised from the Dart onboarding
        // panel (after its explanation) via the engine bridge — no silent
        // fire-on-create request anymore. The activity registers as the
        // permission host so the bridge call can reach the system dialog.
        NotificationPermission.attachActivity(this)
        // M3: same host pattern for the SAF picker and storage permissions.
        StorageBridge.attachActivity(this)
        // M5: battery-exemption dialog and external-browser Web GUI action.
        SystemIntents.attachActivity(this)
        // v1.12.0: share-target host + cold-start share intent staging.
        ShareInbound.attachActivity(this)
        ShareInbound.onIntent(intent)
    }

    override fun onDestroy() {
        NotificationPermission.detachActivity(this)
        StorageBridge.detachActivity(this)
        SystemIntents.detachActivity(this)
        ShareInbound.detachActivity(this)
        super.onDestroy()
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        // v1.13.0: warm-start share (singleTask) — a share arriving while the
        // task is alive lands HERE (v1.12.0's singleTop + taskAffinity=""
        // never routed it to the running instance; it spawned a second task
        // with a second isolate instead — the split-brain bug).
        // Stage while the sender's URI grant is alive; the Dart resume poll
        // (_HomeState) then opens the import screen with warm app state.
        ShareInbound.onIntent(intent)
        // v1.14.0: a launcher tap must feel like "open the app" — if the
        // share-import screen is on top (cold share start), Dart drops it.
        IntentRouter.onNewIntent(intent)
    }

    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        val payload = if (resultCode == RESULT_OK) data else null
        when (requestCode) {
            StorageBridge.RC_PICK_FOLDER -> StorageBridge.onPickResult(payload)
            StorageBridge.RC_CREATE_BACKUP -> StorageBridge.onCreateBackupResult(payload)
            StorageBridge.RC_OPEN_BACKUP -> StorageBridge.onOpenBackupResult(payload)
        }
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray,
    ) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode == NotificationPermission.REQUEST_CODE &&
            permissions.any { it == android.Manifest.permission.POST_NOTIFICATIONS }
        ) {
            NotificationPermission.onPermissionsResult(
                grantResults.isNotEmpty() &&
                    grantResults[0] == PackageManager.PERMISSION_GRANTED,
            )
        }
        // Storage WRITE (Android 10-) result: no callback plumbing needed —
        // the Dart side re-queries hasStorageAccess() after the flow returns,
        // which reads the fresh system state.
    }
}
