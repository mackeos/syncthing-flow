package com.mackeos.syncflow.engine

import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test

/**
 * Web-GUI URL construction for the external-browser action (M5, D7): HTTPS,
 * loopback-only, API key never present.
 */
class WebGuiUrlsTest {

    @Test
    fun `default loopback address passes through`() {
        assertEquals("https://127.0.0.1:8384/", WebGuiUrls.fromGuiAddress("127.0.0.1:8384"))
    }

    @Test
    fun `wildcard binds are rewritten to loopback`() {
        assertEquals("https://127.0.0.1:8384/", WebGuiUrls.fromGuiAddress("0.0.0.0:8384"))
        assertEquals("https://127.0.0.1:8384/", WebGuiUrls.fromGuiAddress(":8384"))
        assertEquals("https://127.0.0.1:8384/", WebGuiUrls.fromGuiAddress("[::]:8384"))
        assertEquals("https://127.0.0.1:8384/", WebGuiUrls.fromGuiAddress(":::8384"))
    }

    @Test
    fun `explicit non-wildcard host is kept`() {
        assertEquals(
            "https://192.168.1.10:8384/",
            WebGuiUrls.fromGuiAddress("192.168.1.10:8384"),
        )
    }

    @Test(expected = IllegalArgumentException::class)
    fun `address without a port is rejected`() {
        WebGuiUrls.fromGuiAddress("localhost-only-no-port")
    }

    @Test
    fun `no api key ever appears in the url`() {
        val url = WebGuiUrls.fromGuiAddress("127.0.0.1:8384")
        assertTrue(!url.contains("apikey"))
        assertTrue(!url.contains("key="))
        assertTrue(url.startsWith("https://"))
    }
}
