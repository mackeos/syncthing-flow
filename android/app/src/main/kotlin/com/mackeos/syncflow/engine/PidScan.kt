package com.mackeos.syncflow.engine

/**
 * Extracts PIDs of the running engine from `ps` output.
 *
 * Clean-room reimplementation of upstream
 * syncthing/syncthing-android `service/SyncthingRunnable.java#getSyncthingPIDs()`:
 * upstream scans `ps` lines for the binary name and takes the PID column.
 * The binary is packaged as `libsyncthing.so` inside nativeLibraryDir, so its
 * argv[0]/name contains that file name.
 *
 * Kept tolerant of different toybox/toolbox `ps` layouts: any numeric token in
 * a matching line is treated as the PID candidate (first one wins).
 */
object PidScan {

    const val ENGINE_BINARY_NAME: String = "libsyncthing.so"

    fun extractPids(psOutput: String, binaryName: String = ENGINE_BINARY_NAME): List<Int> {
        return psOutput.lineSequence()
            .filter { it.contains(binaryName) }
            .mapNotNull { line ->
                line.trim().split(Regex("\\s+"))
                    .firstOrNull { it.matches(Regex("\\d+")) }
                    ?.toIntOrNull()
            }
            .distinct()
            .toList()
    }
}
