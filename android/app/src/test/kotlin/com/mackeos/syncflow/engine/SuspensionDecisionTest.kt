package com.mackeos.syncflow.engine

import org.junit.Assert.assertEquals
import org.junit.Test

/**
 * v1.11.1 (field audit): the suspension transition decision. The critical
 * regression pinned here — a MANUAL suspension (notification drawer "Stop
 * All") must never be lifted by automatic condition evaluation; before the
 * guard, the next network or power event with satisfied conditions resumed
 * every folder the user had just stopped.
 */
class SuspensionDecisionTest {

    private val none = RunConditionsPolicy.Reason.NONE
    private val noWifi = RunConditionsPolicy.Reason.NO_WIFI

    @Test
    fun `manual suspension is never touched by automatic evaluation`() {
        // Conditions satisfied (reason NONE) — the old code resumed here.
        assertEquals(
            SuspensionDecision.Action.NONE,
            SuspensionDecision.decide(
                currentSuspended = true,
                currentReason = SuspensionDecision.MANUAL_REASON,
                reason = none,
            ),
        )
        // Conditions unsatisfied — pausing again over a manual stop would
        // also be wrong (folders are already paused; the manual reason wins).
        assertEquals(
            SuspensionDecision.Action.NONE,
            SuspensionDecision.decide(
                currentSuspended = true,
                currentReason = SuspensionDecision.MANUAL_REASON,
                reason = noWifi,
            ),
        )
    }

    @Test
    fun `condition suspension resumes when conditions become satisfied`() {
        assertEquals(
            SuspensionDecision.Action.RESUME,
            SuspensionDecision.decide(
                currentSuspended = true,
                currentReason = "no_wifi",
                reason = none,
            ),
        )
    }

    @Test
    fun `unsatisfied conditions pause a running sync`() {
        assertEquals(
            SuspensionDecision.Action.PAUSE,
            SuspensionDecision.decide(
                currentSuspended = false,
                currentReason = "none",
                reason = noWifi,
            ),
        )
    }

    @Test
    fun `reason change while suspended only updates the reason`() {
        assertEquals(
            SuspensionDecision.Action.UPDATE_REASON,
            SuspensionDecision.decide(
                currentSuspended = true,
                currentReason = "not_charging",
                reason = RunConditionsPolicy.Reason.NO_WIFI_AND_NOT_CHARGING,
            ),
        )
    }

    @Test
    fun `same reason while suspended is a no-op`() {
        assertEquals(
            SuspensionDecision.Action.NONE,
            SuspensionDecision.decide(
                currentSuspended = true,
                currentReason = "no_wifi",
                reason = noWifi,
            ),
        )
    }

    @Test
    fun `satisfied conditions with no suspension are a no-op`() {
        assertEquals(
            SuspensionDecision.Action.NONE,
            SuspensionDecision.decide(
                currentSuspended = false,
                currentReason = "none",
                reason = none,
            ),
        )
    }

    @Test
    fun `manual reason constant matches the drawer semantics`() {
        assertEquals("manual", SuspensionDecision.MANUAL_REASON)
        assertEquals(SuspensionDecision.MANUAL_REASON, FolderSuspender.MANUAL_REASON)
    }
}
