package com.mackeos.syncflow.engine

/**
 * Builds the command line and environment for the Syncthing engine binary.
 *
 * Clean-room reimplementation informed by:
 *  - upstream syncthing/syncthing-android `service/SyncthingRunnable.java`
 *    (mCommand construction and buildEnvironment());
 *  - the maintained fork `Catfriend1/syncthing-android` (same integration);
 *  - Milestone-1 verification against engine v2.1.6: the v2 CLI accepts
 *    `--home=<dir> --no-browser --logflags=0` and the `generate` subcommand
 *    (`generate --home=<dir>`). The v1-era `--device-id` flag no longer
 *    exists in v2 ("unknown flag"), so the device ID is read over REST
 *    (`/rest/system/status` -> `myID`) instead — see docs/REST-VERIFICATION.md.
 *
 * Environment values mirror upstream (proven settings):
 *   HOME          - engine home/config dir (M1: app files dir; upstream used
 *                   external storage for its GUI folder picker, which M1 has not)
 *   STNOUPGRADE   - the app controls engine upgrades, never self-upgrade
 *   STMONITORED   - engine health monitoring
 *   STHASHING     - minio: skip hash benchmark for faster startup
 *                   (upstream ref: syncthing issue #4348)
 *   STTRACE       - debug facilities, empty by default
 */
enum class EngineCommand { GENERATE, MAIN }

data class EngineLaunch(
    val command: List<String>,
    val environment: Map<String, String>,
)

object EngineProcessBuilder {

    const val ENGINE_BINARY_NAME: String = "libsyncthing.so"

    fun buildLaunch(
        binaryPath: String,
        homeDir: String,
        command: EngineCommand,
        sttrace: String = "",
    ): EngineLaunch {
        val args: List<String> = when (command) {
            EngineCommand.GENERATE -> listOf(binaryPath, "generate", "--home=$homeDir")
            EngineCommand.MAIN -> listOf(
                binaryPath,
                "--home=$homeDir",
                "--no-browser",
                "--logflags=0",
            )
        }
        val env = mapOf(
            "HOME" to homeDir,
            "STNOUPGRADE" to "1",
            "STMONITORED" to "1",
            "STHASHING" to "minio",
            "STTRACE" to sttrace,
        )
        return EngineLaunch(command = args, environment = env)
    }
}
