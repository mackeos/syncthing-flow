package com.mackeos.syncflow.engine

import org.junit.Assert.assertEquals
import org.junit.Test

class EngineProcessBuilderTest {

    @Test
    fun `main command uses verified v2 CLI style`() {
        val launch = EngineProcessBuilder.buildLaunch(
            binaryPath = "/native/lib/libsyncthing.so",
            homeDir = "/data/app/files",
            command = EngineCommand.MAIN,
        )
        assertEquals(
            listOf("/native/lib/libsyncthing.so", "--home=/data/app/files", "--no-browser", "--logflags=0"),
            launch.command,
        )
    }

    @Test
    fun `generate command uses the generate subcommand`() {
        val launch = EngineProcessBuilder.buildLaunch(
            binaryPath = "/bin/libsyncthing.so",
            homeDir = "/home",
            command = EngineCommand.GENERATE,
        )
        assertEquals(listOf("/bin/libsyncthing.so", "generate", "--home=/home"), launch.command)
    }

    @Test
    fun `environment carries upstream-proven values`() {
        val launch = EngineProcessBuilder.buildLaunch(
            binaryPath = "/bin/libsyncthing.so",
            homeDir = "/home",
            command = EngineCommand.MAIN,
        )
        assertEquals("/home", launch.environment["HOME"])
        assertEquals("1", launch.environment["STNOUPGRADE"])
        assertEquals("1", launch.environment["STMONITORED"])
        assertEquals("minio", launch.environment["STHASHING"])
        assertEquals("", launch.environment["STTRACE"])
    }

    @Test
    fun `sttrace propagates debug facilities`() {
        val launch = EngineProcessBuilder.buildLaunch(
            binaryPath = "/bin/libsyncthing.so",
            homeDir = "/home",
            command = EngineCommand.MAIN,
            sttrace = "connections events",
        )
        assertEquals("connections events", launch.environment["STTRACE"])
    }
}
