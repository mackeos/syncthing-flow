package com.mackeos.syncflow.engine

/**
 * Pure decision logic for the service watchdog (M5 background hardening,
 * decision D18). Extracted from [EngineService] so the failure
 * policy is unit-testable without threads or Android dependencies.
 *
 * Field evidence that motivated D18 (build 1.3.0+10): the engine could die
 * while the notification still said "running" — the ACTIVE state was
 * latched from a single startup health check and never re-verified, and a
 * system-initiated process kill could not be recovered from because the
 * sticky-restarted service had no engine-start path of its own.
 *
 * The policy answers one question per probe cycle: what should the service
 * do about the engine's apparent health?
 */
object WatchdogPolicy {

    /** Consecutive failed health probes before the engine is considered dead. */
    const val FAILURE_THRESHOLD = 3

    enum class Decision {
        /** Engine healthy (or not watchable yet) — keep observing. */
        NONE,

        /** Probe failed but the threshold is not reached — keep counting. */
        PROBE_FAILED,

        /**
         * The engine did not respond to [FAILURE_THRESHOLD] consecutive
         * probes while the state claimed ACTIVE — restart it.
         */
        RESTART,
    }

    /**
     * @param stateActive        the manager state currently claims ACTIVE
     * @param processAlive       whether the engine child process is still
     *   tracked and alive (null = unknown/not tracked)
     * @param consecutiveFailures failures counted so far, INCLUDING the
     *   probe this cycle just made
     */
    fun decide(
        stateActive: Boolean,
        processAlive: Boolean?,
        consecutiveFailures: Int,
    ): Decision {
        if (!stateActive) return Decision.NONE
        // A dead child process is the manager's own waitFor() concern: it
        // classifies the exit and transitions the state. The watchdog only
        // owns the "process alive but unresponsive" case.
        if (processAlive == false) return Decision.NONE
        return when {
            consecutiveFailures >= FAILURE_THRESHOLD -> Decision.RESTART
            consecutiveFailures > 0 -> Decision.PROBE_FAILED
            else -> Decision.NONE
        }
    }
}
