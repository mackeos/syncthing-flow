package com.mackeos.syncflow.engine

import org.junit.Assert.assertEquals
import org.junit.Test

class PidScanTest {

    @Test
    fun `toybox ps -A output parses pids`() {
        val output = """
            USER           PID  PPID  VSZ  RSS WCHAN            ADDR S NAME
            root            1     0  9292  3564 do_wait 0                  init
            u0_a123       4512   923 4321234 123456 0 0 libsyncthing.so
            u0_a123       4530   923 4321234 123456 0 0 com.android.chrome
            u0_a123       4601   923 4321234 123456 0 0 libsyncthing.so
        """.trimIndent()
        assertEquals(listOf(4512, 4601), PidScan.extractPids(output))
    }

    @Test
    fun `classic toolbox ps output parses pids`() {
        val output = """
            USER     PID   PPID  VSIZE  RSS     WCHAN    NAME
            u0_a123  2284  923   1234567 56789 futex_wait libsyncthing.so
        """.trimIndent()
        assertEquals(listOf(2284), PidScan.extractPids(output))
    }

    @Test
    fun `no matching process yields empty list`() {
        val output = "root 1 0 init\nu0_a1 99 1 com.android.chrome"
        assertEquals(emptyList<Int>(), PidScan.extractPids(output))
    }

    @Test
    fun `duplicates are deduplicated`() {
        assertEquals(listOf(42), PidScan.extractPids("a 42 libsyncthing.so\nb 42 libsyncthing.so"))
    }

    @Test
    fun `binary name is libsyncthing dot so`() {
        assertEquals("libsyncthing.so", PidScan.ENGINE_BINARY_NAME)
    }
}
