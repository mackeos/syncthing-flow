package com.mackeos.syncflow.storage

import android.Manifest
import android.app.Activity
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.os.Environment
import android.provider.DocumentsContract
import android.provider.Settings
import java.lang.ref.WeakReference
import java.net.URLDecoder

/**
 * M3 storage bridge: SAF directory picking + real-path resolution +
 * storage-permission plumbing for the engine.
 *
 * Why real paths: the engine is a standalone Go binary that uses the plain
 * filesystem; content:// URIs mean nothing to it. The app therefore mirrors
 * the official Android client's strategy — ACTION_OPEN_DOCUMENT_TREE for the
 * UX, a resolved /storage/... path for the engine, and the app's own storage
 * permissions (All Files Access on 11+, WRITE_EXTERNAL_STORAGE on 10-)
 * covering the engine (same uid) as well.
 *
 * Pure path logic lives in [TreePathResolver] (JVM unit tests); this object
 * holds only the Android glue. Failures are honest: an unresolvable tree
 * (third-party provider) returns an error instead of a made-up path.
 */
object StorageBridge {
    const val RC_PICK_FOLDER = 2001
    private const val RC_WRITE_STORAGE = 2002
    const val RC_CREATE_BACKUP = 2003
    const val RC_OPEN_BACKUP = 2004

    private var activityRef: WeakReference<Activity>? = null
    private var pendingPick: io.flutter.plugin.common.MethodChannel.Result? = null
    private var pendingCreateBackup: io.flutter.plugin.common.MethodChannel.Result? = null
    private var pendingOpenBackup: io.flutter.plugin.common.MethodChannel.Result? = null

    fun attachActivity(activity: Activity) {
        activityRef = WeakReference(activity)
    }

    fun detachActivity(activity: Activity) {
        if (activityRef?.get() === activity) activityRef = null
    }

    /** MethodChannel handler; call from MainActivity wiring. */
    fun handle(
        context: Context,
        method: String,
        arguments: Any?,
        result: io.flutter.plugin.common.MethodChannel.Result,
    ) {
        when (method) {
            "pickFolder" -> pickFolder(result)
            "hasStorageAccess" -> result.success(mapOf("granted" to hasStorageAccess(context)))
            "requestStorageAccess" -> result.success(requestStorageAccess(context))
            "appStorageDir" -> {
                val dir = context.getExternalFilesDir(null)
                if (dir == null) {
                    result.error("unavailable", "App storage directory unavailable", null)
                } else {
                    result.success(mapOf("path" to dir.absolutePath))
                }
            }
            "pathExists" -> {
                val args = arguments as? Map<*, *>
                val p = args?.get("path") as? String ?: ""
                result.success(mapOf("exists" to (p.isNotEmpty() && java.io.File(p).exists())))
            }
            "shareText" -> {
                val args = arguments as? Map<*, *>
                val text = args?.get("text") as? String ?: ""
                val activity = activityRef?.get()
                if (text.isEmpty() || activity == null || activity.isFinishing) {
                    result.error(
                        "unavailable",
                        "No foreground activity to open the share sheet.",
                        null,
                    )
                } else {
                    val intent = Intent(Intent.ACTION_SEND).apply {
                        type = "text/plain"
                        putExtra(Intent.EXTRA_TEXT, text)
                    }
                    activity.startActivity(Intent.createChooser(intent, null))
                    result.success(mapOf("opened" to true))
                }
            }
            // ---- M5 backup/restore file pickers (D20) ----
            "createBackupFile" -> createBackupFile(arguments, result)
            "openBackupFile" -> openBackupFile(arguments, result)
            // ---- v1.10.0 (WS4): language-map template export / map import ----
            "writeTextFile" -> writeTextFile(context, arguments, result)
            "readTextFile" -> readTextFile(context, arguments, result)
            // ---- v1.14.0 conflict resolution (real-path file ops) ----
            "deleteFile" -> deleteFileSync(arguments, result)
            "overwriteFile" -> overwriteFile(arguments, result)
            else -> result.notImplemented()
        }
    }

    private fun pickFolder(result: io.flutter.plugin.common.MethodChannel.Result) {
        val activity = activityRef?.get()
        if (activity == null || activity.isFinishing) {
            result.success(
                mapOf(
                    "cancelled" to false,
                    "error" to "No foreground activity to raise the folder picker.",
                ),
            )
            return
        }
        if (pendingPick != null) {
            result.success(mapOf("cancelled" to false, "error" to "A folder picker is already open."))
            return
        }
        pendingPick = result
        val intent = Intent(Intent.ACTION_OPEN_DOCUMENT_TREE)
        intent.addFlags(
            Intent.FLAG_GRANT_READ_URI_PERMISSION or
                Intent.FLAG_GRANT_WRITE_URI_PERMISSION or
                Intent.FLAG_GRANT_PERSISTABLE_URI_PERMISSION,
        )
        activity.startActivityForResult(intent, RC_PICK_FOLDER)
    }

    /** Called from MainActivity.onActivityResult. */
    fun onPickResult(data: Intent?) {
        val result = pendingPick
        pendingPick = null
        if (result == null) return
        val uri = data?.data
        if (uri == null) {
            result.success(mapOf("cancelled" to true))
            return
        }
        val activity = activityRef?.get()
        if (activity != null) {
            try {
                activity.contentResolver.takePersistableUriPermission(
                    uri,
                    Intent.FLAG_GRANT_READ_URI_PERMISSION or Intent.FLAG_GRANT_WRITE_URI_PERMISSION,
                )
            } catch (e: SecurityException) {
                result.success(
                    mapOf(
                        "cancelled" to false,
                        "error" to "The system did not grant a persistent permission for this " +
                            "location (${e.message}). The grant would expire, so the folder was not accepted.",
                    ),
                )
                return
            }
        }
        val docId = try {
            DocumentsContract.getTreeDocumentId(uri)
        } catch (e: IllegalArgumentException) {
            null
        }
        val path = docId?.let { TreePathResolver.resolve(it) }
        if (path == null) {
            result.success(
                mapOf(
                    "cancelled" to false,
                    "error" to "This location is not on the device's local storage, so the sync " +
                        "engine cannot use it. Pick a folder from internal storage or an SD card.",
                ),
            )
            return
        }
        result.success(
            mapOf(
                "cancelled" to false,
                "uri" to uri.toString(),
                "path" to path,
                "name" to TreePathResolver.displayName(docId),
            ),
        )
    }

    /**
     * M5 (D20): raises ACTION_CREATE_DOCUMENT so the user names the
     * configuration backup. The picker grant is single-shot (no persistable
     * flag needed) — the export writes once through the returned URI.
     */
    private fun createBackupFile(
        arguments: Any?,
        result: io.flutter.plugin.common.MethodChannel.Result,
    ) {
        val activity = activityRef?.get()
        if (activity == null || activity.isFinishing) {
            result.error("unavailable", "No foreground activity to raise the file picker.", null)
            return
        }
        if (pendingCreateBackup != null) {
            result.error("busy", "A file picker is already open.", null)
            return
        }
        val args = arguments as? Map<*, *>
        val suggested = (args?.get("suggestedName") as? String)
            ?: "syncthing-flow-config-backup.zip"
        // v1.10.0 (WS4): the same ACTION_CREATE_DOCUMENT flow serves the
        // language-map template export with a JSON mime.
        val mime = (args?.get("mime") as? String) ?: "application/zip"
        pendingCreateBackup = result
        val intent = Intent(Intent.ACTION_CREATE_DOCUMENT).apply {
            addCategory(Intent.CATEGORY_OPENABLE)
            type = mime
            putExtra(Intent.EXTRA_TITLE, suggested)
        }
        activity.startActivityForResult(intent, RC_CREATE_BACKUP)
    }

    /** M5 (D20): raises ACTION_OPEN_DOCUMENT for an existing backup ZIP.
     *  v1.10.0 (WS4): optional mime override so language-map JSONs are
     *  selectable in the document browser. */
    private fun openBackupFile(
        arguments: Any?,
        result: io.flutter.plugin.common.MethodChannel.Result,
    ) {
        val activity = activityRef?.get()
        if (activity == null || activity.isFinishing) {
            result.error("unavailable", "No foreground activity to raise the file picker.", null)
            return
        }
        if (pendingOpenBackup != null) {
            result.error("busy", "A file picker is already open.", null)
            return
        }
        val args = arguments as? Map<*, *>
        val mime = (args?.get("mime") as? String) ?: "application/zip"
        pendingOpenBackup = result
        val intent = Intent(Intent.ACTION_OPEN_DOCUMENT).apply {
            addCategory(Intent.CATEGORY_OPENABLE)
            type = mime
        }
        activity.startActivityForResult(intent, RC_OPEN_BACKUP)
    }

    /** Called from MainActivity.onActivityResult for [RC_CREATE_BACKUP]. */
    fun onCreateBackupResult(data: Intent?) {
        val result = pendingCreateBackup
        pendingCreateBackup = null
        if (result == null) return
        val uri = data?.data
        if (uri == null) {
            result.success(mapOf("cancelled" to true))
            return
        }
        result.success(mapOf("cancelled" to false, "uri" to uri.toString()))
    }

    /** Called from MainActivity.onActivityResult for [RC_OPEN_BACKUP]. */
    fun onOpenBackupResult(data: Intent?) {
        val result = pendingOpenBackup
        pendingOpenBackup = null
        if (result == null) return
        val uri = data?.data
        if (uri == null) {
            result.success(mapOf("cancelled" to true))
            return
        }
        result.success(mapOf("cancelled" to false, "uri" to uri.toString()))
    }

    /** v1.10.0 (WS4): UTF-8 text write into a SAF document — the language-map
     *  template export. Fails honestly on provider errors; never truncates
     *  silently (the stream is opened once and fully written or the call
     *  errors). */
    private fun writeTextFile(
        context: Context,
        arguments: Any?,
        result: io.flutter.plugin.common.MethodChannel.Result,
    ) {
        val args = arguments as? Map<*, *>
        val uri = (args?.get("uri") as? String) ?: ""
        val content = (args?.get("content") as? String) ?: ""
        try {
            if (uri.isEmpty()) throw IllegalArgumentException("uri is required")
            val stream = context.contentResolver.openOutputStream(android.net.Uri.parse(uri))
                ?: throw IllegalStateException("the provider refused the output stream")
            stream.use { it.write(content.toByteArray(Charsets.UTF_8)) }
            result.success(mapOf("written" to true))
        } catch (e: Exception) {
            result.error("io", e.message ?: "write failed", null)
        }
    }

    /** v1.10.0 (WS4): UTF-8 text read from a SAF document — language-map
     *  import, capped at 4 MiB (a full-catalog map is ~60 KiB). */
    private fun readTextFile(
        context: Context,
        arguments: Any?,
        result: io.flutter.plugin.common.MethodChannel.Result,
    ) {
        val args = arguments as? Map<*, *>
        val uri = (args?.get("uri") as? String) ?: ""
        try {
            if (uri.isEmpty()) throw IllegalArgumentException("uri is required")
            val stream = context.contentResolver.openInputStream(android.net.Uri.parse(uri))
                ?: throw IllegalStateException("the provider refused the input stream")
            val bytes = stream.use { input ->
                val buffer = java.io.ByteArrayOutputStream()
                val chunk = ByteArray(64 * 1024)
                var total = 0
                while (true) {
                    val n = input.read(chunk)
                    if (n < 0) break
                    total += n
                    if (total > 4 * 1024 * 1024) {
                        throw IllegalArgumentException(
                            "file too large for a language map (4 MiB cap)")
                    }
                    buffer.write(chunk, 0, n)
                }
                buffer.toByteArray()
            }
            result.success(mapOf("content" to String(bytes, Charsets.UTF_8)))
        } catch (e: Exception) {
            result.error("io", e.message ?: "read failed", null)
        }
    }

    /** v1.14.0: deletes a file at a real filesystem path (conflict-copy
     *  resolution). `deleted=false` when it was already gone — honest, not
     *  an error. Direct java.io.File access is the same pattern pathExists
     *  uses (the app holds All Files Access on API 30+). */
    private fun deleteFileSync(
        arguments: Any?,
        result: io.flutter.plugin.common.MethodChannel.Result,
    ) {
        val args = arguments as? Map<*, *>
        val p = args?.get("path") as? String ?: ""
        try {
            if (p.isEmpty()) throw IllegalArgumentException("path is required")
            val f = java.io.File(p)
            result.success(mapOf("deleted" to (f.exists() && f.delete())))
        } catch (e: Exception) {
            result.error("io", e.message ?: "delete failed", null)
        }
    }

    /** v1.14.0: copies [src] over [dst] and removes [src] — the conflict
     *  copy "restore over original" operation. Ordering contract: the copy
     *  lands FIRST; the source is deleted only after a successful copy, so
     *  a failure never loses content. */
    private fun overwriteFile(
        arguments: Any?,
        result: io.flutter.plugin.common.MethodChannel.Result,
    ) {
        val args = arguments as? Map<*, *>
        val src = args?.get("src") as? String ?: ""
        val dst = args?.get("dst") as? String ?: ""
        try {
            if (src.isEmpty() || dst.isEmpty()) {
                throw IllegalArgumentException("src and dst are required")
            }
            val s = java.io.File(src)
            if (!s.exists()) {
                throw IllegalStateException("the conflict copy no longer exists on disk")
            }
            s.copyTo(java.io.File(dst), overwrite = true)
            if (!s.delete()) {
                throw IllegalStateException(
                    "the copy landed but the conflict copy refused deletion")
            }
            result.success(mapOf("overwritten" to true))
        } catch (e: Exception) {
            result.error("io", e.message ?: "overwrite failed", null)
        }
    }

    /** Android 11+: All Files Access; 10-: WRITE_EXTERNAL_STORAGE. */
    fun hasStorageAccess(context: Context): Boolean = if (Build.VERSION.SDK_INT >= 30) {
        Environment.isExternalStorageManager()
    } else {
        context.checkSelfPermission(Manifest.permission.WRITE_EXTERNAL_STORAGE) ==
            PackageManager.PERMISSION_GRANTED
    }

    /**
     * Guides the user to grant storage access. `{granted: null}` means a
     * system page was opened — the Dart side re-queries [hasStorageAccess]
     * when the user returns. For the runtime-dialog path the fresh answer is
     * delivered through MainActivity.onRequestPermissionsResult and is also
     * observable by re-querying.
     */
    fun requestStorageAccess(context: Context): Map<String, Any?> {
        if (hasStorageAccess(context)) {
            return mapOf("granted" to true, "sdkInt" to Build.VERSION.SDK_INT)
        }
        val activity = activityRef?.get()
        if (activity == null || activity.isFinishing) {
            return mapOf(
                "granted" to false,
                "sdkInt" to Build.VERSION.SDK_INT,
                "error" to "No foreground activity to raise the permission flow.",
            )
        }
        if (Build.VERSION.SDK_INT >= 30) {
            val intent = Intent(Settings.ACTION_MANAGE_APP_ALL_FILES_ACCESS_PERMISSION)
            intent.data = Uri.parse("package:${activity.packageName}")
            try {
                activity.startActivity(intent)
            } catch (e: Exception) {
                // Some ROMs lack the per-app page; fall back to the generic page.
                try {
                    activity.startActivity(
                        Intent(Settings.ACTION_MANAGE_ALL_FILES_ACCESS_PERMISSION),
                    )
                } catch (e2: Exception) {
                    return mapOf(
                        "granted" to false,
                        "sdkInt" to Build.VERSION.SDK_INT,
                        "error" to "Could not open the All-Files-Access settings page (${e2.message}).",
                    )
                }
            }
            return mapOf("granted" to null, "sdkInt" to Build.VERSION.SDK_INT)
        }
        activity.requestPermissions(
            arrayOf(Manifest.permission.WRITE_EXTERNAL_STORAGE),
            RC_WRITE_STORAGE,
        )
        return mapOf("granted" to null, "sdkInt" to Build.VERSION.SDK_INT)
    }
}

/**
 * Pure tree-document-ID → filesystem-path mapping (JVM unit tested).
 *
 * Covers the external-storage documents provider, whose document IDs look
 * like `<volume>:<relative/path>`:
 *   primary:Documents          -> /storage/emulated/0/Documents
 *   primary:                   -> /storage/emulated/0
 *   1234-ABCD:Music/ari        -> /storage/1234-ABCD/Music/ari
 * Anything else (no colon, blank volume, `..` escape) resolves to null —
 * the caller reports "not local storage" instead of guessing.
 */
object TreePathResolver {
    const val PRIMARY_VOLUME = "primary"

    /** Path of [volume] under the given primary root ("/storage/emulated/0"). */
    fun volumePath(volume: String, primaryRoot: String): String = when (volume) {
        PRIMARY_VOLUME -> primaryRoot.trimEnd('/')
        else -> "/storage/$volume"
    }

    /**
     * Resolves a decoded tree document ID to an absolute path, or null when
     * it cannot be mapped to local storage.
     */
    fun resolve(treeDocumentId: String, primaryRoot: String = "/storage/emulated/0"): String? {
        val decoded = decode(treeDocumentId)
        val idx = decoded.indexOf(':')
        if (idx <= 0) return null
        val volume = decoded.substring(0, idx)
        val rel = decoded.substring(idx + 1)
        if (volume.isBlank()) return null
        if (rel.contains("..")) return null
        val base = volumePath(volume, primaryRoot)
        val trimmedRel = rel.trim('/')
        return if (trimmedRel.isEmpty()) base else "$base/$trimmedRel"
    }

    /** Last path segment as a display name, or the volume name at the root. */
    fun displayName(treeDocumentId: String): String {
        val decoded = decode(treeDocumentId)
        val idx = decoded.indexOf(':')
        if (idx <= 0) return decoded
        val rel = decoded.substring(idx + 1).trim('/')
        if (rel.isNotEmpty()) return rel.substringAfterLast('/')
        return decoded.substring(0, idx)
    }

    private fun decode(s: String): String = try {
        URLDecoder.decode(s, "UTF-8")
    } catch (e: IllegalArgumentException) {
        s
    }
}
