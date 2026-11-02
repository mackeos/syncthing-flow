package com.mackeos.syncflow.engine

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertTrue
import org.junit.Rule
import org.junit.Test
import org.junit.rules.TemporaryFolder
import java.io.ByteArrayInputStream
import java.io.ByteArrayOutputStream
import java.io.File
import java.util.zip.ZipEntry
import java.util.zip.ZipOutputStream

/**
 * Lifecycle tests for the M5 configuration backup (D20): export → inspect →
 * restore roundtrip, validation-before-touch, and rollback safety. These run
 * on the JVM against real files and real ZIPs — the same code the device
 * executes behind the SAF streams.
 */
class ConfigBackupTest {

    @get:Rule
    val tmp = TemporaryFolder()

    // ------------------------------------------------------------- fixtures

    /** Minimal, clearly-fake engine config (values are dummies, not secrets). */
    private fun configXml(deviceCount: Int = 1, folderCount: Int = 1): String {
        val devices = (1..deviceCount).joinToString("") { i ->
            """<device id="DEVICEID-${i}REPLACED-XYZTEST" name="peer$i" compression="metadata">
  <address>dynamic</address>
</device>
"""
        }
        val folders = (1..folderCount).joinToString("") { i ->
            """<folder id="folder-$i" label="Folder $i" path="/tmp/folder-$i" type="sendreceive">
  <device id="DEVICEID-2REPLACED-XYZTEST"></device>
</folder>
"""
        }
        return """
<configuration version="37">
  <gui enabled="true" tls="true">
    <address>127.0.0.1:8384</address>
    <apikey>FAKEKEY-not-a-secret-000000000000</apikey>
  </gui>
$devices$folders</configuration>
""".trimIndent()
    }

    private fun homeWithConfig(deviceCount: Int = 2, folderCount: Int = 1): File {
        val home = tmp.newFolder("home-${System.nanoTime()}")
        File(home, "config.xml").writeText(configXml(deviceCount, folderCount))
        File(home, "cert.pem").writeText("-----BEGIN CERTIFICATE-----\nfake\n-----END CERTIFICATE-----\n")
        File(home, "key.pem").writeText("-----BEGIN PRIVATE KEY-----\nfake\n-----END PRIVATE KEY-----\n")
        return home
    }

    private fun zipOf(entries: Map<String, ByteArray>): ByteArray {
        val out = ByteArrayOutputStream()
        ZipOutputStream(out).use { zip ->
            for ((name, bytes) in entries) {
                zip.putNextEntry(ZipEntry(name))
                zip.write(bytes)
                zip.closeEntry()
            }
        }
        return out.toByteArray()
    }

    // --------------------------------------------------------------- export

    @Test
    fun `export packs existing engine files plus a manifest`() {
        val home = homeWithConfig()
        File(home, "https-cert.pem").writeText("-----BEGIN CERTIFICATE-----\nfake2\n-----END CERTIFICATE-----\n")
        val out = ByteArrayOutputStream()
        val result = ConfigBackup.export(home, "v1.4.0 (test)", out)

        // Math: config, cert, key, https-cert exist (4) + manifest = 5 entries.
        assertEquals(5, result.fileCount)
        val bytes = out.toByteArray()
        val contents = ConfigBackup.inspect(ByteArrayInputStream(bytes))
        assertTrue(contents.hasConfigXml)
        assertTrue(contents.hasCertPem)
        assertTrue(contents.hasKeyPem)
        assertTrue(contents.manifest!!.contains("v1.4.0 (test)"))
        // v1.14.0 rebrand: the manifest says Syncthing Flow.
        assertTrue(
            "manifest must carry the rebranded app name",
            contents.manifest!!.contains("Syncthing Flow configuration backup"),
        )
    }

    @Test
    fun `export without config fails honestly`() {
        val empty = tmp.newFolder("empty-home")
        try {
            ConfigBackup.export(empty, "test", ByteArrayOutputStream())
            throw AssertionError("export without config.xml must fail")
        } catch (expected: IllegalArgumentException) {
            assertTrue(expected.message!!.contains("config.xml"))
        }
    }

    // -------------------------------------------------------------- inspect

    @Test
    fun `inspect reports top-level counts without folder-member inflation`() {
        val zip = zipOf(
            mapOf(
                "config.xml" to configXml(deviceCount = 2, folderCount = 2).toByteArray(),
                "cert.pem" to "cert".toByteArray(),
                "key.pem" to "key".toByteArray(),
            ),
        )
        val contents = ConfigBackup.inspect(ByteArrayInputStream(zip))
        assertTrue(contents.hasConfigXml)
        assertTrue(contents.hasCertPem)
        assertTrue(contents.hasKeyPem)
        // 2 top-level devices (the folder members must NOT be counted).
        assertEquals(2, contents.deviceCount)
        assertEquals(2, contents.folderCount)
        assertEquals(null, contents.manifest)
    }

    @Test
    fun `inspect of a non-backup archive reports no config`() {
        val zip = zipOf(mapOf("some/file.txt" to "hello".toByteArray()))
        val contents = ConfigBackup.inspect(ByteArrayInputStream(zip))
        assertFalse(contents.hasConfigXml)
        assertFalse(contents.restorable)
    }

    @Test
    fun `countTopLevelEntities ignores nested members and self-closing tags`() {
        val xml = """
<configuration version="37">
  <options></options>
  <device id="LOCAL" name="this"/>
  <device id="PEER" name="peer"></device>
  <folder id="f1" path="/x">
    <device id="NESTED-SHOULD-NOT-COUNT"></device>
    <device id="NESTED2-SHOULD-NOT-COUNT"></device>
  </folder>
  <guessed tagName="device" id="NOT-A-REAL-CHILD"></guessed>
</configuration>
""".trimIndent()
        val (devices, folders) = ConfigBackup.countTopLevelEntities(xml)
        assertEquals(2, devices)
        assertEquals(1, folders)
    }

    // -------------------------------------------------------------- restore

    @Test
    fun `restore roundtrip replaces files and keeps a safety backup`() {
        val home = homeWithConfig()
        val originalConfig = File(home, "config.xml").readText()

        // A "new" identity: different config content + no key.pem in archive.
        val newConfig = configXml(deviceCount = 5, folderCount = 3)
            .replace("FAKEKEY-not-a-secret", "FAKEKEY-restored-identity")
        val zip = zipOf(
            mapOf(
                "config.xml" to newConfig.toByteArray(),
                "cert.pem" to "-----BEGIN CERTIFICATE-----\nrestored\n-----END CERTIFICATE-----\n".toByteArray(),
            ),
        )

        val outcome = ConfigBackup.restore(home, ByteArrayInputStream(zip))
        assertTrue(outcome is ConfigBackup.RestoreOutcome.Success)
        val success = outcome as ConfigBackup.RestoreOutcome.Success
        assertTrue(success.restoredNames.contains("config.xml"))
        assertTrue(success.restoredNames.contains("cert.pem"))

        assertEquals(newConfig, File(home, "config.xml").readText())
        assertTrue(File(home, "cert.pem").readText().contains("restored"))
        // key.pem was not in the archive — untouched.
        assertTrue(File(home, "key.pem").readText().contains("BEGIN PRIVATE KEY"))

        // The previous identity is preserved in the safety backup dir.
        val backupDir = File(home, success.backupDirName)
        assertTrue(backupDir.isDirectory)
        assertEquals(originalConfig, File(backupDir, "config.xml").readText())

        // The restored config must be accepted by the production parser.
        val gui = EngineConfig.loadGuiConfig(File(home, "config.xml"))
        assertNotNull(gui)
        assertEquals("127.0.0.1:8384", gui!!.address)
    }

    @Test
    fun `restore rejects an archive without config and changes nothing`() {
        val home = homeWithConfig()
        val before = File(home, "config.xml").readText()
        val zip = zipOf(mapOf("random.txt" to "junk".toByteArray()))

        val outcome = ConfigBackup.restore(home, ByteArrayInputStream(zip))
        assertTrue(outcome is ConfigBackup.RestoreOutcome.Failed)
        assertTrue((outcome as ConfigBackup.RestoreOutcome.Failed).reason.contains("config.xml"))
        assertEquals(before, File(home, "config.xml").readText())
    }

    @Test
    fun `restore rejects an unparsable config and changes nothing`() {
        val home = homeWithConfig()
        val before = File(home, "config.xml").readText()
        val zip = zipOf(mapOf("config.xml" to "this is not xml at all <<<<".toByteArray()))

        val outcome = ConfigBackup.restore(home, ByteArrayInputStream(zip))
        assertTrue(outcome is ConfigBackup.RestoreOutcome.Failed)
        assertEquals(before, File(home, "config.xml").readText())
    }

    @Test
    fun `restore ignores unknown and directory entries (zip-slip safe)`() {
        val home = homeWithConfig()
        val newConfig = configXml()
        val zip = zipOf(
            mapOf(
                "config.xml" to newConfig.toByteArray(),
                "../../evil.txt" to "nope".toByteArray(),
                "sub/dir/extra.xml" to "nope".toByteArray(),
            ),
        )
        val outcome = ConfigBackup.restore(home, ByteArrayInputStream(zip))
        assertTrue(outcome is ConfigBackup.RestoreOutcome.Success)
        // Only config.xml landed; nothing escaped the home dir.
        assertEquals(newConfig, File(home, "config.xml").readText())
        assertFalse(File(home.parentFile, "evil.txt").exists())
        assertFalse(File(home, "sub").exists())
    }

    @Test
    fun `restore of config missing the gui section is refused`() {
        val home = homeWithConfig()
        val before = File(home, "config.xml").readText()
        val zip = zipOf(
            mapOf("config.xml" to "<configuration version=\"37\"><options></options></configuration>".toByteArray()),
        )
        val outcome = ConfigBackup.restore(home, ByteArrayInputStream(zip))
        assertTrue(outcome is ConfigBackup.RestoreOutcome.Failed)
        assertEquals(before, File(home, "config.xml").readText())
    }

    // -------------------------------------------------- oversized-entry guard
    // v1.11.3: archive entries are read with the same 4 MiB bound EngineConfig
    // uses for its raw scan — the archive is untrusted user input.

    @Test
    fun `inspect refuses an oversized config entry instead of slurping it`() {
        // 4 MiB + 1: just past the documented bound. If the bound ever
        // moves, this test fails loudly and must be revisited.
        val oversized = ByteArray(4 * 1024 * 1024 + 1) { 'x'.code.toByte() }
        val zip = zipOf(mapOf("config.xml" to oversized))

        val contents = ConfigBackup.inspect(ByteArrayInputStream(zip))

        assertFalse(contents.hasConfigXml)
        assertFalse(contents.restorable)
    }

    @Test
    fun `restore refuses an oversized entry and changes nothing`() {
        val home = homeWithConfig()
        val before = File(home, "config.xml").readText()
        val oversized = ByteArray(4 * 1024 * 1024 + 1) { 'x'.code.toByte() }
        val zip = zipOf(mapOf("config.xml" to oversized))

        val outcome = ConfigBackup.restore(home, ByteArrayInputStream(zip))

        assertTrue(outcome is ConfigBackup.RestoreOutcome.Failed)
        val failure = outcome as ConfigBackup.RestoreOutcome.Failed
        assertTrue(failure.reason.contains("too large"))
        assertTrue(failure.reason.contains("nothing was changed"))
        assertEquals(before, File(home, "config.xml").readText())
        // The staging area was discarded by the finally block.
        assertTrue(home.listFiles { f -> f.name.startsWith("import-stage-") }.isNullOrEmpty())
    }
}
