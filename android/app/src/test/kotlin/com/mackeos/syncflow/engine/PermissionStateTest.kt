package com.mackeos.syncflow.engine

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

/**
 * Pure state-transition tests for the M2 notification-permission flow
 * ([PermissionState]); the Android glue ([NotificationPermission.request])
 * is exercised on device (round-8 checklist).
 */
class PermissionStateTest {

    @Test
    fun `fresh state has never asked and never answered`() {
        val state = PermissionState()
        assertFalse(state.askedOnce)
        assertNull(state.lastResult)
    }

    @Test
    fun `markAsked records that the dialog was raised`() {
        val state = PermissionState()
        state.markAsked()
        assertTrue(state.askedOnce)
        assertNull(state.lastResult)
    }

    @Test
    fun `result recording reflects the latest system answer`() {
        val state = PermissionState()
        state.markAsked()
        state.recordResult(false)
        assertTrue(state.askedOnce)
        assertEquals(false, state.lastResult)
        // The user can change the grant in system settings; a later request
        // overwrites the recorded outcome (platform semantics).
        state.recordResult(true)
        assertEquals(true, state.lastResult)
    }
}
