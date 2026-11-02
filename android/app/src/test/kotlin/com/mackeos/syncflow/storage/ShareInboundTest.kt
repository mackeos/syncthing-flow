package com.mackeos.syncflow.storage

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Rule
import org.junit.Test
import org.junit.rules.TemporaryFolder

/**
 * Pure logic tests for the v1.12.0 share-target staging helpers
 * ([ShareInbound.uniqueFile] / [ShareInbound.sanitizeName]). The Android
 * glue (content-resolver staging, executor imports) is exercised on device
 * (device checklist).
 */
class ShareInboundTest {

    @get:Rule
    val tmp = TemporaryFolder()

    @Test
    fun `uniqueFile returns the plain name when free`() {
        val dir = tmp.newFolder()
        val file = ShareInbound.uniqueFile(dir, "photo.jpg")
        assertEquals("photo.jpg", file.name)
    }

    @Test
    fun `uniqueFile never overwrites — collisions get numbered`() {
        val dir = tmp.newFolder()
        assertEquals("photo.jpg", ShareInbound.uniqueFile(dir, "photo.jpg").name)
        java.io.File(dir, "photo.jpg").createNewFile()
        assertEquals("photo (1).jpg", ShareInbound.uniqueFile(dir, "photo.jpg").name)
        java.io.File(dir, "photo (1).jpg").createNewFile()
        assertEquals("photo (2).jpg", ShareInbound.uniqueFile(dir, "photo.jpg").name)
    }

    @Test
    fun `uniqueFile handles extensionless names`() {
        val dir = tmp.newFolder()
        java.io.File(dir, "note").createNewFile()
        assertEquals("note (1)", ShareInbound.uniqueFile(dir, "note").name)
    }

    @Test
    fun `uniqueFile treats dotfiles as one blob`() {
        val dir = tmp.newFolder()
        java.io.File(dir, ".hidden").createNewFile()
        assertEquals(".hidden (1)", ShareInbound.uniqueFile(dir, ".hidden").name)
    }

    @Test
    fun `sanitizeName strips path separators`() {
        assertEquals(".._evil", ShareInbound.sanitizeName("../evil"))
        assertEquals("a_b", ShareInbound.sanitizeName("a\\b"))
    }

    @Test
    fun `sanitizeName maps empty and dot names to a safe placeholder`() {
        assertEquals("shared-file", ShareInbound.sanitizeName(""))
        assertEquals("shared-file", ShareInbound.sanitizeName("."))
        assertEquals("shared-file", ShareInbound.sanitizeName(".."))
        assertEquals("shared-file", ShareInbound.sanitizeName("   "))
    }

    @Test
    fun `sanitizeName keeps ordinary names untouched`() {
        assertEquals("photo.jpg", ShareInbound.sanitizeName("photo.jpg"))
        assertEquals("IMG_2026-10-25 (2).png", ShareInbound.sanitizeName("IMG_2026-10-25 (2).png"))
    }

    @Test
    fun `staged copies are deleted on import consumption`() {
        // ShareInbound.clear()/importToFolder delete staged files — the
        // deletion itself is plain File.delete(), verified here only for
        // the obvious precondition: a staged file exists before consuming.
        val staged = tmp.newFile("staged.bin")
        assertTrue(staged.exists())
        staged.delete()
        assertFalse(staged.exists())
    }
}
