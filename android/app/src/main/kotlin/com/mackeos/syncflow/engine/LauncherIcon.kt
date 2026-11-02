package com.mackeos.syncflow.engine

import android.content.ComponentName
import android.content.Context
import android.content.pm.PackageManager
import io.flutter.plugin.common.MethodChannel

/**
 * Launcher icon switcher (decision D24).
 *
 * The manifest carries two activity-aliases for the LAUNCHER intent, one per
 * Node Ring finish: `.LauncherDark` (manifest default, enabled) and
 * `.LauncherLight` (disabled). Switching enables exactly one alias via
 * [PackageManager.setComponentEnabledSetting]. The source of truth is the
 * system component state itself — no separate preference is kept here, so a
 * re-install or force-stop cannot desync the setting from reality.
 *
 * Known platform behavior (documented for testers): some launchers refresh
 * the icon after a short delay; a few OEM launchers only refresh after the
 * launcher process restarts. The switch itself never kills the app process
 * (DONT_KILL_APP).
 */
object LauncherIcon {

    private const val CHANNEL = "com.mackeos.syncflow/appearance"

    fun install(context: Context, messenger: io.flutter.plugin.common.BinaryMessenger) {
        MethodChannel(messenger, CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "getLauncherIcon" -> result.success(current(context))
                "setLauncherIcon" -> {
                    val variant = call.arguments as? String
                    if (variant != "dark" && variant != "light") {
                        result.error("badVariant", "expected 'dark' or 'light'", null)
                    } else {
                        result.success(set(context, variant))
                    }
                }
                else -> result.notImplemented()
            }
        }
    }

    /** The active finish, derived from live system state. Default: dark. */
    fun current(context: Context): String {
        val pm = context.packageManager
        val light = ComponentName(context.packageName, "${context.packageName}.LauncherLight")
        return when (pm.getComponentEnabledSetting(light)) {
            PackageManager.COMPONENT_ENABLED_STATE_ENABLED -> "light"
            else -> "dark"
        }
    }

    /** Enables [variant], disables the other; idempotent. Returns the state. */
    fun set(context: Context, variant: String): String {
        val pm = context.packageManager
        val pkg = context.packageName
        val dark = ComponentName(pkg, "$pkg.LauncherDark")
        val light = ComponentName(pkg, "$pkg.LauncherLight")
        val (enable, disable) = if (variant == "light") light to dark else dark to light
        pm.setComponentEnabledSetting(
            enable,
            PackageManager.COMPONENT_ENABLED_STATE_ENABLED,
            PackageManager.DONT_KILL_APP,
        )
        pm.setComponentEnabledSetting(
            disable,
            PackageManager.COMPONENT_ENABLED_STATE_DISABLED,
            PackageManager.DONT_KILL_APP,
        )
        return current(context)
    }
}
