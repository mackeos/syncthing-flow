package com.mackeos.syncflow.storage

import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Test

/**
 * JVM tests for the SAF tree-document-ID → filesystem-path mapping used to
 * hand the engine real paths. The primary volume is the Android internal
 * emulated storage; secondary volumes (SD cards, USB OTG) map to
 * /storage/<volume-id>. Cases reflect the document-ID shapes produced by
 * Android's external-storage documents provider (com.android.
 * externalstorage.documents).
 */
class TreePathResolverTest {

    @Test
    fun `primary root resolves to emulated storage root`() {
        assertEquals(
            "/storage/emulated/0",
            TreePathResolver.resolve("primary:"),
        )
    }

    @Test
    fun `primary subdirectory resolves under emulated storage`() {
        assertEquals(
            "/storage/emulated/0/Documents",
            TreePathResolver.resolve("primary:Documents"),
        )
    }

    @Test
    fun `nested primary path keeps its segments`() {
        assertEquals(
            "/storage/emulated/0/DCIM/Camera",
            TreePathResolver.resolve("primary:DCIM/Camera"),
        )
    }

    @Test
    fun `secondary volume resolves to its storage root`() {
        assertEquals(
            "/storage/0000-FFFF",
            TreePathResolver.resolve("0000-FFFF:"),
        )
    }

    @Test
    fun `secondary volume subdirectory resolves under the card`() {
        assertEquals(
            "/storage/0000-FFFF/Music/backup",
            TreePathResolver.resolve("0000-FFFF:Music/backup"),
        )
    }

    @Test
    fun `url-encoded document ids are decoded before mapping`() {
        assertEquals(
            "/storage/emulated/0/My Folder",
            TreePathResolver.resolve("primary:My%20Folder"),
        )
    }

    @Test
    fun `leading and trailing slashes in the relative part are normalized`() {
        assertEquals(
            "/storage/emulated/0/Documents",
            TreePathResolver.resolve("primary:/Documents/"),
        )
    }

    @Test
    fun `id without a volume separator is rejected`() {
        assertNull(TreePathResolver.resolve("just-a-name"))
    }

    @Test
    fun `blank volume is rejected`() {
        assertNull(TreePathResolver.resolve(":Documents"))
    }

    @Test
    fun `parent traversal is rejected`() {
        assertNull(TreePathResolver.resolve("primary:../etc"))
    }

    @Test
    fun `custom primary root is honored`() {
        assertEquals(
            "/custom/root/Pictures",
            TreePathResolver.resolve("primary:Pictures", primaryRoot = "/custom/root"),
        )
    }

    @Test
    fun `volumePath trims the root trailing slash`() {
        assertEquals("/r", TreePathResolver.volumePath("primary", "/r/"))
        assertEquals("/storage/X", TreePathResolver.volumePath("X", "/r"))
    }

    @Test
    fun `displayName returns the last segment`() {
        assertEquals("Camera", TreePathResolver.displayName("primary:DCIM/Camera"))
        assertEquals("Documents", TreePathResolver.displayName("primary:Documents"))
        assertEquals("primary", TreePathResolver.displayName("primary:"))
    }
}
