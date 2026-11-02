package com.mackeos.syncflow

import android.content.Intent
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

/**
 * v1.14.0: routes launcher intents to the Dart side.
 *
 * v1.13.0 defect: after a COLD share start (task rooted by an
 * ACTION_SEND intent), opening the app from the launcher kept showing the
 * share-import screen "as if it were the main screen". With singleTask the
 * launcher tap is delivered to the live MainActivity via onNewIntent — this
 * router forwards MAIN/LAUNCHER intents to Dart ("launcher" method on
 * com.mackeos.syncflow/nav) so the shell can drop the share route and land
 * on Home, the way "opening the app from the launcher" is supposed to feel.
 *
 * v1.15.0: launcher shortcuts ride the same channel. A shortcut intent is a
 * COLD start as often as a warm one (long-press menu on a stopped app), and
 * a fire-and-forget invokeMethod into a not-yet-registered Dart handler is
 * silently dropped by the platform. So cold launches STAGE the action here;
 * Dart pulls it once at startup (pullPendingShortcut). Warm launches arrive
 * while the handler is alive and are invoked directly.
 */
object IntentRouter {
    private const val CHANNEL = "com.mackeos.syncflow/nav"
    private var channel: MethodChannel? = null

    /** v1.15.0: shortcut action staged for the Dart startup pull (cold path). */
    @Volatile
    var pendingShortcutAction: String? = null
        private set

    /** Package-scoped shortcut intent actions (res/xml/shortcuts.xml). */
    const val ACTION_PAUSE_ALL_FOLDERS = "com.mackeos.syncflow.action.PAUSE_ALL_FOLDERS"
    const val ACTION_RESUME_ALL_FOLDERS = "com.mackeos.syncflow.action.RESUME_ALL_FOLDERS"
    const val ACTION_ADD_FOLDER = "com.mackeos.syncflow.action.ADD_FOLDER"

    fun install(engine: FlutterEngine) {
        channel = MethodChannel(engine.dartExecutor.binaryMessenger, CHANNEL)
        channel?.setMethodCallHandler { call, result ->
            when (call.method) {
                "pullPendingShortcut" -> {
                    val action = pendingShortcutAction
                    pendingShortcutAction = null
                    result.success(action)
                }
                else -> result.notImplemented()
            }
        }
    }

    /** Called from MainActivity.onCreate BEFORE Dart runs: cold-start staging. */
    fun stageFromIntent(intent: Intent?) {
        val action = shortcutActionFor(intent?.action) ?: return
        pendingShortcutAction = action
    }

    /** Called from MainActivity.onNewIntent for every warm intent. */
    fun onNewIntent(intent: Intent?) {
        val i = intent ?: return
        val shortcut = shortcutActionFor(i.action)
        if (shortcut != null) {
            // Warm path: the Dart handler is registered (the activity that
            // receives onNewIntent is alive with a running isolate).
            channel?.invokeMethod("shortcut", shortcut)
        } else if (isLauncherIntent(i.action, i.hasCategory(Intent.CATEGORY_LAUNCHER))) {
            channel?.invokeMethod("launcher", null)
        }
    }

    /**
     * Pure decision core (unit-testable without android.jar method stubs):
     * a launcher tap is ACTION_MAIN carrying CATEGORY_LAUNCHER. Share
     * intents (ACTION_SEND / SEND_MULTIPLE) and anything else are ignored
     * — ShareInbound owns those.
     */
    fun isLauncherIntent(action: String?, hasLauncherCategory: Boolean): Boolean =
        action == Intent.ACTION_MAIN && hasLauncherCategory

    /**
     * Pure mapping core (v1.15.0): a package-scoped shortcut action string
     * becomes the Dart command; everything else is null. String-in/string-out
     * so the unit tests never need android.jar stubs.
     */
    fun shortcutActionFor(action: String?): String? = when (action) {
        ACTION_PAUSE_ALL_FOLDERS -> "pause_all_folders"
        ACTION_RESUME_ALL_FOLDERS -> "resume_all_folders"
        ACTION_ADD_FOLDER -> "add_folder"
        else -> null
    }
}
