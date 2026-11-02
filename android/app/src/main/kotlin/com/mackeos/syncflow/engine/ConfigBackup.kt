package com.mackeos.syncflow.engine

import java.io.ByteArrayInputStream
import java.io.ByteArrayOutputStream
import java.io.File
import java.io.InputStream
import java.io.OutputStream
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale
import java.util.zip.ZipEntry
import java.util.zip.ZipInputStream
import java.util.zip.ZipOutputStream

/**
 * Engine configuration backup / restore (M5, decisions D1 + D20).
 *
 * Exports the engine identity and configuration files (config.xml plus the
 * certificate/key material the engine generated on first start) into a ZIP
 * the user places via the system file picker; imports such a ZIP back.
 *
 * Honesty & safety contract:
 *  * The export contains the engine's API key and private key material —
 *    it is written ONLY to the user-chosen destination and its names/sizes
 *    are the only details ever logged. No secrets in logs, ever.
 *  * An import replaces the device IDENTITY (the engine generates a new
 *    device ID from the imported certificate) and the whole configuration.
 *    It therefore requires an explicit two-step confirmation in the UI and
 *    refuses to run while the engine is up (the bridge enforces this).
 *  * Before anything is overwritten, the current files are copied to a
 *    timestamped backup directory inside the engine home; ANY failure
 *    (unparsable config, missing entries, I/O error mid-copy) rolls the
 *    original files back before the error surfaces. The engine never
 *    boots against a half-written configuration.
 *   * `inspect` reads the archive and reports structure (entry presence,
 *    counts of top-level devices/folders) WITHOUT applying anything and
 *    WITHOUT returning secret values — enough for the confirmation dialog.
 *
 * Pure JVM (java.util.zip + files) so the whole lifecycle is unit-testable;
 * the Android side only supplies streams from content resolvers.
 */
object ConfigBackup {

    /** Files that fully capture the engine identity + configuration. */
    val BACKED_UP_FILES = listOf(
        "config.xml",
        "cert.pem",
        "key.pem",
        "https-cert.pem",
        "https-key.pem",
    )

    const val MANIFEST_ENTRY = "manifest.txt"
    private const val BACKUP_DIR_PREFIX = "pre-import-backup-"

    /**
     * Upper bounds for archive entries read into memory (v1.11.3, mirrors
     * EngineConfig's scan bound): a real config.xml is a few KiB and a real
     * manifest a few hundred bytes. The archive is user-supplied untrusted
     * input — inspect and staging therefore refuse entries beyond these
     * limits instead of slurping them (OOM guard, honesty: nothing is
     * changed when the limit trips).
     */
    private const val MAX_CONFIG_ENTRY_BYTES = 4L * 1024 * 1024
    private const val MAX_MANIFEST_ENTRY_BYTES = 64L * 1024

    /**
     * Reads up to [maxBytes] bytes; returns null when the stream yields more
     * (the caller treats that as a refused entry — never a partial read).
     */
    private fun readBounded(input: InputStream, maxBytes: Long): ByteArray? {
        val buffer = ByteArrayOutputStream()
        val chunk = ByteArray(64 * 1024)
        var total = 0L
        while (true) {
            val n = input.read(chunk)
            if (n < 0) break
            total += n
            if (total > maxBytes) return null
            buffer.write(chunk, 0, n)
        }
        return buffer.toByteArray()
    }

    class ExportResult(
        val fileCount: Int,
        val totalBytes: Long,
    )

    /** Structure report for the confirmation dialog (no secret values). */
    class BackupContents(
        val hasConfigXml: Boolean,
        val hasCertPem: Boolean,
        val hasKeyPem: Boolean,
        val deviceCount: Int,
        val folderCount: Int,
        val manifest: String?,
    ) {
        val restorable: Boolean get() = hasConfigXml
    }

    sealed class RestoreOutcome {
        /** Files were replaced; [restoredNames] lists what landed. */
        class Success(val restoredNames: List<String>, val backupDirName: String) : RestoreOutcome()

        /** Nothing was changed; the reason states what went wrong. */
        class Failed(val reason: String) : RestoreOutcome()
    }

    // ------------------------------------------------------------------ export

    fun export(
        homeDir: File,
        appVersionName: String,
        out: OutputStream,
    ): ExportResult {
        val existing = BACKED_UP_FILES
            .map { name -> name to File(homeDir, name) }
            .filter { (_, file) -> file.exists() && file.length() > 0 }
        require(existing.any { it.first == "config.xml" }) {
            "config.xml does not exist yet — there is nothing to export"
        }
        var total = 0L
        ZipOutputStream(out.buffered()).use { zip ->
            val stamp = SimpleDateFormat("yyyy-MM-dd HH:mm:ss", Locale.US).format(Date())
            zip.putNextEntry(ZipEntry(MANIFEST_ENTRY))
            zip.write(
                """
                Syncthing Flow configuration backup
                created: $stamp
                app version: $appVersionName
                entries: ${existing.joinToString(", ") { it.first }}
                NOTE: contains the engine's API key and private identity key —
                keep the file private; restoring it on another device makes
                that device take over this identity.
                """.trimIndent().toByteArray(),
            )
            zip.closeEntry()
            for ((name, file) in existing) {
                zip.putNextEntry(ZipEntry(name))
                file.inputStream().use { it.copyTo(zip) }
                zip.closeEntry()
                total += file.length()
            }
        }
        return ExportResult(fileCount = existing.size + 1, totalBytes = total)
    }

    // ----------------------------------------------------------------- inspect

    fun inspect(input: InputStream): BackupContents {
        var hasConfig = false
        var hasCert = false
        var hasKey = false
        var manifest: String? = null
        var configXml: String? = null
        ZipInputStream(input.buffered()).use { zip ->
            var entry: ZipEntry? = zip.nextEntry
            while (entry != null) {
                when (entry.name) {
                    "config.xml" -> {
                        // v1.11.3: bounded read — an oversized entry means
                        // the archive is not a real backup; reporting it as
                        // absent keeps restorable=false (honest refusal).
                        val bytes = readBounded(zip, MAX_CONFIG_ENTRY_BYTES)
                        if (bytes != null) {
                            hasConfig = true
                            configXml = bytes.toString(Charsets.UTF_8)
                        }
                    }
                    "cert.pem" -> hasCert = true
                    "key.pem" -> hasKey = true
                    MANIFEST_ENTRY ->
                        manifest = readBounded(zip, MAX_MANIFEST_ENTRY_BYTES)
                            ?.toString(Charsets.UTF_8)
                }
                zip.closeEntry()
                entry = zip.nextEntry
            }
        }
        val counts = configXml?.let { countTopLevelEntities(it) } ?: (0 to 0)
        return BackupContents(
            hasConfigXml = hasConfig,
            hasCertPem = hasCert,
            hasKeyPem = hasKey,
            deviceCount = counts.first,
            folderCount = counts.second,
            manifest = manifest,
        )
    }

    /**
     * Counts DIRECT children of the configuration root: `<device>` elements
     * include the local device and the folder-sharing members, so the count
     * is taken at depth 1 only (a shared folder's member devices must not
     * inflate it). Minimal tag scanner — no XML puller dependency, tolerant
     * of attributes and self-closing tags.
     */
    fun countTopLevelEntities(configXml: String): Pair<Int, Int> {
        var depth = 0
        var devices = 0
        var folders = 0
        val tagRegex = Regex("""<(/?)([A-Za-z][A-Za-z0-9_-]*)((?:\s[^<>]*?)?)(/?)>""")
        for (match in tagRegex.findAll(configXml)) {
            val (closing, name, _, selfClosing) = match.destructured
            val isSelfClosing = selfClosing == "/"
            when {
                closing == "/" -> depth--
                isSelfClosing -> {
                    if (depth == 1) {
                        when (name.lowercase(Locale.US)) {
                            "device" -> devices++
                            "folder" -> folders++
                        }
                    }
                }
                else -> {
                    if (depth == 1) {
                        when (name.lowercase(Locale.US)) {
                            "device" -> devices++
                            "folder" -> folders++
                        }
                    }
                    depth++
                }
            }
        }
        return devices to folders
    }

    // ----------------------------------------------------------------- restore

    /**
     * Replaces the engine files from a backup ZIP with rollback safety.
     *
     * Sequence: stage the ZIP's files into a temp dir inside [homeDir] →
     * validate config.xml parses through the production parser
     * ([EngineConfig.loadGuiConfig], which throws on garbage) → copy the
     * current files into a timestamped backup dir → move staged files into
     * place → on ANY exception, copy the backup files back and rethrow.
     * The caller owns engine-lifecycle gating (must be stopped) and stream
     * provision; this function owns the file dance.
     */
    fun restore(homeDir: File, input: InputStream): RestoreOutcome {
        // 1. Stage the archive.
        val stage = File(homeDir, "import-stage-${System.currentTimeMillis()}")
        if (!stage.mkdirs()) {
            return RestoreOutcome.Failed("could not create staging directory in ${homeDir.path}")
        }
        val stagedNames = mutableListOf<String>()
        try {
            ZipInputStream(input.buffered()).use { zip ->
                var entry: ZipEntry? = zip.nextEntry
                while (entry != null) {
                    val name = entry.name
                    // Zip-slip protection: only known flat entries are used.
                    if (name in BACKED_UP_FILES && !entry.isDirectory) {
                        // v1.11.3: bounded staging — an oversized entry is
                        // refused BEFORE any live file is touched (the stage
                        // directory is discarded by the finally block).
                        val bytes = readBounded(zip, MAX_CONFIG_ENTRY_BYTES)
                            ?: return RestoreOutcome.Failed(
                                "archive entry \"$name\" is too large " +
                                    "(limit $MAX_CONFIG_ENTRY_BYTES bytes); nothing was changed",
                            )
                        File(stage, name).outputStream().use { it.write(bytes) }
                        stagedNames.add(name)
                    }
                    zip.closeEntry()
                    entry = zip.nextEntry
                }
            }
            if (!stagedNames.contains("config.xml")) {
                return RestoreOutcome.Failed(
                    "the archive contains no config.xml — this is not a Syncthing Flow backup",
                )
            }

            // 2. Validate BEFORE touching the live files: the production
            //    parser must accept the staged configuration.
            val stagedConfig = File(stage, "config.xml")
            val gui = EngineConfig.loadGuiConfig(stagedConfig)
            if (gui == null || gui.address.isBlank()) {
                return RestoreOutcome.Failed("the staged config.xml has no usable GUI section")
            }
            // 3. Back up the current files (whatever exists of them).
            val stamp = SimpleDateFormat("yyyyMMdd-HHmmss", Locale.US).format(Date())
            val backupDir = File(homeDir, "$BACKUP_DIR_PREFIX$stamp")
            if (!backupDir.mkdirs()) {
                return RestoreOutcome.Failed("could not create the safety backup directory")
            }
            val currentFiles = BACKED_UP_FILES.map { File(homeDir, it) }.filter { it.exists() }
            for (file in currentFiles) {
                file.copyTo(File(backupDir, file.name), overwrite = true)
            }

            // 4. Move staged files into place; on failure roll back.
            val restored = mutableListOf<String>()
            try {
                for (name in stagedNames) {
                    File(stage, name).copyTo(File(homeDir, name), overwrite = true)
                    restored.add(name)
                }
            } catch (t: Throwable) {
                for (name in restored) {
                    runCatching { File(backupDir, name).copyTo(File(homeDir, name), overwrite = true) }
                }
                return RestoreOutcome.Failed("import failed mid-copy and was rolled back: ${t.message}")
            }

            // 5. Clean the staging area; the safety backup dir is KEPT (it is
            //    the only remaining copy of the previous identity).
            stage.deleteRecursively()
            return RestoreOutcome.Success(restored, backupDir.name)
        } catch (t: Throwable) {
            return RestoreOutcome.Failed("import failed before any file was changed: ${t.message}")
        } finally {
            if (stage.exists()) stage.deleteRecursively()
        }
    }
}
