package com.mackeos.syncflow

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

/**
 * Pure logic tests for the v1.14.0 launcher-intent routing
 * ([IntentRouter.isLauncherIntent]). The channel side is glue exercised on
 * device (checklist: launcher tap after a cold share start must land
 * on Home, not the share screen).
 */
class IntentRouterTest {

    @Test
    fun `launcher tap is ACTION_MAIN with LAUNCHER category`() {
        assertTrue(
            IntentRouter.isLauncherIntent(
                "android.intent.action.MAIN",
                hasLauncherCategory = true,
            )
        )
    }

    @Test
    fun `MAIN without the LAUNCHER category is not a launcher tap`() {
        assertFalse(
            IntentRouter.isLauncherIntent(
                "android.intent.action.MAIN",
                hasLauncherCategory = false,
            )
        )
    }

    @Test
    fun `share intents are never launcher taps`() {
        assertFalse(
            IntentRouter.isLauncherIntent(
                "android.intent.action.SEND",
                hasLauncherCategory = true,
            )
        )
        assertFalse(
            IntentRouter.isLauncherIntent(
                "android.intent.action.SEND_MULTIPLE",
                hasLauncherCategory = false,
            )
        )
    }

    @Test
    fun `null or unknown actions are ignored`() {
        assertFalse(
            IntentRouter.isLauncherIntent(null, hasLauncherCategory = true)
        )
        assertFalse(
            IntentRouter.isLauncherIntent(
                "android.intent.action.VIEW",
                hasLauncherCategory = true,
            )
        )
    }

    // ---- v1.15.0: launcher shortcut action mapping ----------------------

    @Test
    fun `the three shortcut actions map to their Dart commands`() {
        assertEquals(
            "pause_all_folders",
            IntentRouter.shortcutActionFor(
                "com.mackeos.syncflow.action.PAUSE_ALL_FOLDERS"
            ),
        )
        assertEquals(
            "resume_all_folders",
            IntentRouter.shortcutActionFor(
                "com.mackeos.syncflow.action.RESUME_ALL_FOLDERS"
            ),
        )
        assertEquals(
            "add_folder",
            IntentRouter.shortcutActionFor(
                "com.mackeos.syncflow.action.ADD_FOLDER"
            ),
        )
    }

    @Test
    fun `non-shortcut actions never map to a shortcut command`() {
        assertNull(IntentRouter.shortcutActionFor(null))
        assertNull(IntentRouter.shortcutActionFor("android.intent.action.MAIN"))
        assertNull(IntentRouter.shortcutActionFor("android.intent.action.SEND"))
        assertNull(
            IntentRouter.shortcutActionFor(
                "com.mackeos.syncflow.action.PAUSE_ALL_FOLDERS.lowercased"
            )
        )
        assertNull(
            IntentRouter.shortcutActionFor(
                "com.other.app.action.PAUSE_ALL_FOLDERS"
            )
        )
    }
}
