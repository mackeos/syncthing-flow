package com.mackeos.syncflow.engine

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

/**
 * v1.11.0 (WS-A): the pure parts of the live status notification —
 * up-to-date counting, sync-completed transitions, rate math, timestamp
 * rendering. All Latin-digit/locale-stable by design.
 */
class StatusPollerLogicTest {

    // ------------------------------------------------------------ up to date

    @Test
    fun `idle folder with no need is up to date`() {
        assertTrue(StatusPoller.isUpToDate("idle", needBytes = 0, paused = false))
    }

    @Test
    fun `folder with needBytes is not up to date`() {
        assertFalse(StatusPoller.isUpToDate("idle", needBytes = 100, paused = false))
    }

    @Test
    fun `syncing folder is not up to date`() {
        assertFalse(StatusPoller.isUpToDate("syncing", needBytes = 0, paused = false))
    }

    @Test
    fun `paused folder is excluded (condition or manual suspension)`() {
        assertFalse(StatusPoller.isUpToDate("idle", needBytes = 0, paused = true))
    }

    // ------------------------------------------------------- just completed

    @Test
    fun `syncing then idle is a completion`() {
        assertTrue(StatusPoller.justCompleted("syncing", "idle"))
        assertTrue(StatusPoller.justCompleted("sync-preparing", "idle"))
        assertTrue(StatusPoller.justCompleted("sync-waiting", "idle"))
    }

    @Test
    fun `idle then idle is not a completion`() {
        assertFalse(StatusPoller.justCompleted("idle", "idle"))
    }

    @Test
    fun `no previous state is not a completion (fresh poller)`() {
        assertFalse(StatusPoller.justCompleted(null, "idle"))
    }

    // ----------------------------------------------------------------- rates

    @Test
    fun `rate is delta over elapsed seconds`() {
        assertEquals(500L, StatusPoller.computeRate(nowBytes = 1500, previousBytes = 1000, dtSeconds = 1.0))
        assertEquals(500L, StatusPoller.computeRate(nowBytes = 2000, previousBytes = 1000, dtSeconds = 2.0))
    }

    @Test
    fun `engine restart resets totals - rate clamps at zero`() {
        assertEquals(0L, StatusPoller.computeRate(nowBytes = 10, previousBytes = 9000, dtSeconds = 1.0))
    }

    @Test
    fun `no previous sample means zero rate`() {
        assertEquals(0L, StatusPoller.computeRate(nowBytes = 5000, previousBytes = null, dtSeconds = 1.0))
    }

    @Test
    fun `non-positive dt means zero rate`() {
        assertEquals(0L, StatusPoller.computeRate(nowBytes = 5000, previousBytes = 1000, dtSeconds = 0.0))
    }

    // ----------------------------------------------------------- timestamps

    @Test
    fun `rfc3339 Z timestamps parse to epoch millis`() {
        // 2026-10-22T00:00:00Z == 1792627200000
        assertEquals(1792627200000L, StatusPoller.parseStateChanged("2026-10-22T00:00:00Z"))
    }

    @Test
    fun `fractional seconds parse`() {
        val parsed = StatusPoller.parseStateChanged("2026-10-22T00:00:00.500Z")
        assertEquals(1792627200500L, parsed)
    }

    @Test
    fun `numeric offsets parse to UTC`() {
        // +03:30 ahead: UTC = 00:00:00 - 03:30 == previous day 20:30
        assertEquals(
            1792627200000L - (3 * 3_600_000L + 30 * 60_000L),
            StatusPoller.parseStateChanged("2026-10-22T00:00:00+03:30"),
        )
    }

    @Test
    fun `garbage parses to null without throwing`() {
        assertNull(StatusPoller.parseStateChanged(""))
        assertNull(StatusPoller.parseStateChanged("not-a-date"))
    }

    @Test
    fun `last sync renders latin HHmm in the device timezone`() {
        val cal = java.util.Calendar.getInstance()
        cal.clear()
        cal.set(2026, 9, 22, 9, 41, 0)
        assertEquals("09:41", StatusPoller.formatLastSync(cal.timeInMillis))
        assertNull(StatusPoller.formatLastSync(null))
    }

    // ------------------------------------------------------- folder plans

    @Test
    fun `suspension targets only currently running folders`() {
        val folders = listOf(
            "photos" to false,
            "docs" to true, // already paused by the user
            "music" to false,
        )
        assertEquals(listOf("photos", "music"), FolderSuspender.FolderPlan.toPause(folders))
    }

    @Test
    fun `resume touches only recorded folders that are still paused`() {
        val folders = listOf(
            "photos" to true,  // we paused it — resume
            "docs" to true,    // paused by the user BEFORE our suspension —
                               // never recorded by us, so untouched
            "music" to false,  // already resumed/removed — no PATCH
        )
        val recorded = listOf("photos", "music")
        assertEquals(listOf("photos"), FolderSuspender.FolderPlan.toResume(recorded, folders))
    }

    @Test
    fun `resume ignores recorded folders deleted since the suspension`() {
        val folders = listOf("docs" to true)
        val recorded = listOf("photos", "docs")
        assertEquals(listOf("docs"), FolderSuspender.FolderPlan.toResume(recorded, folders))
    }
}
