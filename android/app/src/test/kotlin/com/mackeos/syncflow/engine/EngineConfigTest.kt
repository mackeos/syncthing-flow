package com.mackeos.syncflow.engine

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Rule
import org.junit.Test
import org.junit.rules.TemporaryFolder
import java.io.File

class EngineConfigTest {

    @get:Rule
    val tmp = TemporaryFolder()

    private fun writeConfig(address: String = "127.0.0.1:8384", apiKey: String = "unit-test-key"): File {
        val f = tmp.newFile("config.xml")
        f.writeText(
            """
            <configuration version="52">
                <folders></folders>
                <gui enabled="true" tls="true">
                    <address>$address</address>
                    <apikey>$apiKey</apikey>
                </gui>
            </configuration>
            """.trimIndent(),
        )
        return f
    }

    @Test
    fun `parses gui address and api key`() {
        val gui = EngineConfig.loadGuiConfig(writeConfig())
        assertEquals("127.0.0.1:8384", gui?.address)
        assertEquals("unit-test-key", gui?.apiKey)
    }

    @Test
    fun `missing file returns null`() {
        val gui = EngineConfig.loadGuiConfig(File(tmp.root, "absent.xml"))
        assertNull(gui)
    }

    @Test
    fun `malformed xml falls back to scan and throws typed diagnostics`() {
        // The DOM parser rejects this file; the fallback scan cannot find the
        // credentials either (no <gui>...</gui> pair). The result must be a
        // typed ConfigReadException with sanitized diagnostics — never a
        // checked exception (D12: checked exceptions crossing JNI surface in
        // Dart as misleading MissingPluginException, device-proven).
        val f = tmp.newFile("broken.xml")
        f.writeText("<configuration><gui>")
        try {
            EngineConfig.loadGuiConfig(f)
            throw AssertionError("expected ConfigReadException")
        } catch (expected: ConfigReadException) {
            assertTrue(expected.message!!.startsWith("config.xml unreadable ("))
            assertTrue(expected.message!!.contains("dom:"))
            assertTrue(expected.message!!.contains("scan:"))
        }
    }

    @Test
    fun `fallback scan recovers credentials when parser rejects file`() {
        // `&amp` without terminating semicolon is invalid XML that makes the
        // DOM parser throw, while the literal markup remains scannable. This
        // mirrors the device class of failure where parser setup/parse throws
        // but the engine-generated file is intact.
        val f = tmp.newFile("parser-hostile.xml")
        f.writeText(
            """
            <configuration version="52">
                <gui enabled="true" tls="true">
                    <address>127.0.0.1:8384</address>
                    <apikey>unit-test-key&amp</apikey>
                </gui>
            </configuration>
            """.trimIndent(),
        )
        val gui = EngineConfig.loadGuiConfig(f)
        assertEquals("127.0.0.1:8384", gui?.address)
        assertEquals("unit-test-key&amp", gui?.apiKey)
    }

    @Test
    fun `empty config file yields size diagnostic`() {
        val f = tmp.newFile("empty.xml")
        f.writeBytes(ByteArray(0))
        try {
            EngineConfig.loadGuiConfig(f)
            throw AssertionError("expected ConfigReadException")
        } catch (expected: ConfigReadException) {
            assertTrue(expected.message!!.contains("(0 bytes)"))
        }
    }

    @Test
    fun `config without gui section yields diagnostic`() {
        val f = tmp.newFile("nogui.xml")
        f.writeText("<configuration version=\"52\"><folders></folders></configuration>")
        try {
            EngineConfig.loadGuiConfig(f)
            throw AssertionError("expected ConfigReadException")
        } catch (expected: ConfigReadException) {
            assertTrue(expected.message!!.contains("no <gui> element"))
        }
    }

    @Test
    fun `gui section with missing apikey yields presence flags not values`() {
        val f = tmp.newFile("nokey.xml")
        f.writeText(
            """
            <configuration version="52">
                <gui enabled="true" tls="true">
                    <address>127.0.0.1:8384</address>
                    <apikey></apikey>
                </gui>
            </configuration>
            """.trimIndent(),
        )
        try {
            EngineConfig.loadGuiConfig(f)
            throw AssertionError("expected ConfigReadException")
        } catch (expected: ConfigReadException) {
            // Presence booleans are fine; the actual address value must never
            // appear in diagnostics (config.xml embeds the API key).
            assertTrue(expected.message!!.contains("address=true"))
            assertTrue(expected.message!!.contains("apikey=false"))
            assertFalse(expected.message!!.contains("8384"))
        }
    }

    @Test
    fun `config read exception is a runtime exception`() {
        // D12 embedding contract: only RuntimeExceptions thrown by channel
        // handlers reach Dart as visible PlatformExceptions.
        assertTrue(RuntimeException::class.java.isAssignableFrom(ConfigReadException::class.java))
    }

    @Test
    fun `cert fingerprint matches independently computed value`() {
        val pem = javaClass.classLoader!!.getResource("fixture-cert.pem")!!
        val f = File(tmp.root, "https-cert.pem")
        f.writeBytes(pem.readBytes())
        val fp = EngineConfig.certSha256Fingerprint(f)
        // Computed externally with python hashlib over the DER body.
        assertEquals(
            "b41a21504ce333dafff2e50db554d90db4703a1926655e5e7df445638ab539d1",
            fp,
        )
    }

    @Test
    fun `missing cert yields null fingerprint`() {
        assertNull(EngineConfig.certSha256Fingerprint(File(tmp.root, "absent.pem")))
    }
}
