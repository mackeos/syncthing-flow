package com.mackeos.syncflow.engine

/**
 * Exit-code classification for the Syncthing engine process.
 *
 * Clean-room reimplementation of behavior verified in upstream
 * syncthing/syncthing-android `service/SyncthingRunnable.java` (run(): switch on ret):
 *   0        - clean shutdown (API-triggered or signal)
 *   137      - killed by SIGKILL (treated as clean)
 *   1        - another instance already running -> restart
 *   3        - restart requested via REST API -> restart
 *   other    - crash
 *
 * The 0 / 137 / 1 / 3 semantics were additionally confirmed against the pinned
 * engine v2.1.6 on a host build (docs/REST-VERIFICATION.md: SIGINT and SIGTERM
 * both produced exit code 0).
 *
 * 141 (128+13, SIGPIPE) is classified as a clean shutdown based on device
 * evidence (device log, engine v2.1.6, arm64, build 1.0.1+3): after a
 * requested SIGTERM stop the engine consistently exited 141 instead of 0 —
 * the graceful shutdown completes (configuration and index stay consistent,
 * a subsequent start succeeds), but the Go runtime dies from a write to
 * stdout/stderr during teardown. Upstream's own precedent supports treating
 * signal-mediated termination during a stop as non-crash (137 = SIGKILL is
 * classified clean there). Surfaced to the user as "Engine stopped".
 */
enum class ExitAction {
    CLEAN_SHUTDOWN,
    REQUEST_RESTART,
    CRASH,
}

object ExitCodes {
    fun classify(exitCode: Int): ExitAction = when (exitCode) {
        0, 137, 141 -> ExitAction.CLEAN_SHUTDOWN
        1, 3 -> ExitAction.REQUEST_RESTART
        else -> ExitAction.CRASH
    }
}
