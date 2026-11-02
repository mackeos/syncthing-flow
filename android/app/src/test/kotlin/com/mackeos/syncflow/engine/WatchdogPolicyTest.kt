package com.mackeos.syncflow.engine

import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test

/**
 * Decision-table tests for the M5 service watchdog policy (D18). The field
 * defect being guarded against: an engine that stopped responding while the
 * state machine still reported ACTIVE.
 */
class WatchdogPolicyTest {

    @Test
    fun `no decision when the state is not ACTIVE`() {
        // Any failure count is irrelevant while the engine is starting,
        // stopped or errored — the manager's own paths own those states.
        assertEquals(WatchdogPolicy.Decision.NONE, WatchdogPolicy.decide(false, true, 0))
        assertEquals(WatchdogPolicy.Decision.NONE, WatchdogPolicy.decide(false, false, 9))
        assertEquals(WatchdogPolicy.Decision.NONE, WatchdogPolicy.decide(false, null, 2))
    }

    @Test
    fun `no decision when the process is reported dead`() {
        // A dead child process is the manager's waitFor()+exit-classification
        // concern; the watchdog must not race it.
        assertEquals(WatchdogPolicy.Decision.NONE, WatchdogPolicy.decide(true, false, 9))
    }

    @Test
    fun `healthy probe keeps observing`() {
        assertEquals(WatchdogPolicy.Decision.NONE, WatchdogPolicy.decide(true, true, 0))
    }

    @Test
    fun `failures below the threshold only count`() {
        assertEquals(WatchdogPolicy.Decision.PROBE_FAILED, WatchdogPolicy.decide(true, true, 1))
        assertEquals(
            WatchdogPolicy.Decision.PROBE_FAILED,
            WatchdogPolicy.decide(true, true, WatchdogPolicy.FAILURE_THRESHOLD - 1),
        )
    }

    @Test
    fun `threshold reached requests a restart`() {
        assertEquals(WatchdogPolicy.Decision.RESTART, WatchdogPolicy.decide(true, true, WatchdogPolicy.FAILURE_THRESHOLD))
        assertEquals(WatchdogPolicy.Decision.RESTART, WatchdogPolicy.decide(true, true, WatchdogPolicy.FAILURE_THRESHOLD + 5))
    }

    @Test
    fun `unknown process liveness still watchdogs on probe results`() {
        // processAlive == null (no tracker) must not disable the watchdog:
        // a hung engine can present exactly this shape.
        assertEquals(WatchdogPolicy.Decision.NONE, WatchdogPolicy.decide(true, null, 0))
        assertEquals(
            WatchdogPolicy.Decision.PROBE_FAILED,
            WatchdogPolicy.decide(true, null, 1),
        )
        assertEquals(
            WatchdogPolicy.Decision.RESTART,
            WatchdogPolicy.decide(true, null, WatchdogPolicy.FAILURE_THRESHOLD),
        )
        assertTrue(WatchdogPolicy.FAILURE_THRESHOLD >= 2)
    }
}
