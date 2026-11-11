package com.mackeos.syncflow.engine

import org.junit.Assert.assertEquals
import org.junit.Test

class ExitCodesTest {
    @Test
    fun `clean shutdown codes`() {
        assertEquals(ExitAction.CLEAN_SHUTDOWN, ExitCodes.classify(0))
        assertEquals(ExitAction.CLEAN_SHUTDOWN, ExitCodes.classify(137))
        // 141 = SIGPIPE during graceful teardown; observed on-device with
        // engine v2.1.6 after a requested SIGTERM stop (config preserved).
        assertEquals(ExitAction.CLEAN_SHUTDOWN, ExitCodes.classify(141))
    }

    @Test
    fun `restart-requested codes`() {
        // 1: another instance running; 3: restart requested via REST.
        assertEquals(ExitAction.REQUEST_RESTART, ExitCodes.classify(1))
        assertEquals(ExitAction.REQUEST_RESTART, ExitCodes.classify(3))
    }

    @Test
    fun `everything else is a crash`() {
        assertEquals(ExitAction.CRASH, ExitCodes.classify(2))
        assertEquals(ExitAction.CRASH, ExitCodes.classify(127))
        assertEquals(ExitAction.CRASH, ExitCodes.classify(-1))
        assertEquals(ExitAction.CRASH, ExitCodes.classify(139))
    }
}
