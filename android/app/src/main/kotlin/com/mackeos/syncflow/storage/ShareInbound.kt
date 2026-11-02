package com.mackeos.syncflow.storage

import android.app.Activity
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.provider.OpenableColumns
import android.util.Log
import java.io.File
import java.lang.ref.WeakReference
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale
import java.util.concurrent.Executors

/**
 * v1.12.0 share-target inbound staging ("share into
 * Syncthing Flow").
 *
 * MainActivity declares ACTION_SEND / ACTION_SEND_MULTIPLE intent filters.
 * Whatever other apps hand over is COPIED into a private staging directory
 * immediately, on a background thread, while the sender's temporary URI
 * grant is alive. Nothing is ever trusted later: the import step works on
 * the staged copies (plain files), so a revoked grant can never break or
 * poison the import. The channel API is:
 *
 *   pullInbound     -> {files: [{name, mime, size}], text: String?}
 *                      peek only — staging stays for import/discard
 *   importToFolder  -> {folderPath} copies every staged file into the
 *                      chosen sync folder (unique-name rule on collision),
 *                      writes shared text as a timestamped .txt, deletes
 *                      the staged copies, {results: [{name, ok, error?,
 *                      path?}]}
 *   discardInbound  -> clears the staging area, {cleared: true}
 *
 * MethodChannel.Result must be touched on the main thread — every handler
 * posts its answer through the main-looper handler after the work runs on
 * the single staging executor.
 */
object ShareInbound {
    private const val TAG = "ShareInbound"
    private const val STAGING_DIR = "share-inbound"

    /** One staged inbound file: a private copy, no content URI left inside. */
    class StagedItem(
        val file: File,
        val displayName: String,
        val mime: String,
        val sizeBytes: Long,
    )

    private val lock = Any()
    private var activityRef: WeakReference<Activity>? = null
    private var appContext: Context? = null
    private val staged = ArrayList<StagedItem>()
    private var stagedText: String? = null
    private val executor = Executors.newSingleThreadExecutor()

    // Lazy: the pure helpers (uniqueFile/sanitizeName) are JVM unit tested,
    // where android.os.Handler is a stub that would explode the object
    // initializer; the handler is only touched by the channel paths.
    private val main by lazy { Handler(Looper.getMainLooper()) }

    fun attachActivity(activity: Activity) {
        activityRef = WeakReference(activity)
        appContext = activity.applicationContext
    }

    fun detachActivity(activity: Activity) {
        if (activityRef?.get() === activity) activityRef = null
    }

    /** Called from MainActivity.onCreate / onNewIntent. */
    fun onIntent(intent: Intent?) {
        if (intent == null) return
        val action = intent.action ?: return
        if (action != Intent.ACTION_SEND && action != Intent.ACTION_SEND_MULTIPLE) return
        val context = appContext ?: run {
            Log.w(TAG, "share intent arrived before an activity attached; dropped")
            return
        }
        val fallbackMime = intent.type ?: "*/*"
        val text = intent.getStringExtra(Intent.EXTRA_TEXT)
        val uris = collectStreamUris(intent, action)
        if (text != null && uris.isEmpty()) {
            synchronized(lock) { stagedText = text }
        }
        if (uris.isEmpty()) return
        // Stage NOW, on the executor, while the grant is alive.
        executor.execute {
            for (uri in uris) {
                try {
                    val item = stageOne(context, uri, fallbackMime) ?: continue
                    synchronized(lock) { staged.add(item) }
                } catch (t: Throwable) {
                    Log.w(TAG, "staging a shared stream failed", t)
                }
            }
        }
    }

    private fun collectStreamUris(intent: Intent, action: String): List<Uri> {
        @Suppress("DEPRECATION")
        fun <T : Any> legacyExtra(key: String): T? =
            if (Build.VERSION.SDK_INT >= 33) {
                @Suppress("DEPRECATION")
                intent.getParcelableExtra(key) as? T
            } else {
                @Suppress("DEPRECATION")
                intent.getParcelableExtra(key)
            }

        return when (action) {
            Intent.ACTION_SEND -> {
                val stream = if (Build.VERSION.SDK_INT >= 33) {
                    intent.getParcelableExtra(Intent.EXTRA_STREAM, Uri::class.java)
                } else {
                    legacyExtra<Uri>(Intent.EXTRA_STREAM)
                }
                if (stream != null) listOf(stream) else emptyList()
            }
            Intent.ACTION_SEND_MULTIPLE -> {
                val list = if (Build.VERSION.SDK_INT >= 33) {
                    intent.getParcelableArrayListExtra(Intent.EXTRA_STREAM, Uri::class.java)
                } else {
                    @Suppress("DEPRECATION")
                    intent.getParcelableArrayListExtra<Uri>(Intent.EXTRA_STREAM)
                }
                list?.filterNotNull() ?: emptyList()
            }
            else -> emptyList()
        }
    }

    /** Copies one content stream into the staging area. Returns null when unreadable. */
    private fun stageOne(context: Context, uri: Uri, fallbackMime: String): StagedItem? {
        val resolver = context.contentResolver
        val rawName = queryDisplayName(resolver, uri)
            ?: "shared-${System.currentTimeMillis()}"
        val safeName = sanitizeName(rawName)
        val type = resolver.getType(uri) ?: fallbackMime
        val dir = File(context.cacheDir, STAGING_DIR).apply { mkdirs() }
        val dest = uniqueFile(dir, safeName)
        val input = resolver.openInputStream(uri) ?: return null
        input.use { stream ->
            dest.outputStream().use { output -> stream.copyTo(output, 64 * 1024) }
        }
        return StagedItem(dest, dest.name, type, dest.length())
    }

    /** Channel entry point; call from MainActivity wiring. */
    fun handle(
        context: Context,
        method: String,
        arguments: Any?,
        result: io.flutter.plugin.common.MethodChannel.Result,
    ) {
        when (method) {
            "pullInbound" -> result.success(pullInbound())
            "importToFolder" -> importToFolder(context, arguments, result)
            "discardInbound" -> {
                clear()
                result.success(mapOf("cleared" to true))
            }
            else -> result.notImplemented()
        }
    }

    /** Peek at the staging area (metadata only; nothing is consumed). */
    fun pullInbound(): Map<String, Any?> = synchronized(lock) {
        mapOf(
            "files" to staged.map {
                mapOf(
                    "name" to it.displayName,
                    "mime" to it.mime,
                    "size" to it.sizeBytes,
                )
            },
            "text" to stagedText,
        )
    }

    /**
     * Copies every staged file into [folderPath] (a real sync-folder path —
     * the app holds All Files Access, the engine syncs that path directly),
     * writes shared text as a timestamped .txt, then clears the staging
     * area. Results are per-item and honest: a failed copy reports its
     * error and does not abort the rest.
     */
    fun importToFolder(
        context: Context,
        arguments: Any?,
        result: io.flutter.plugin.common.MethodChannel.Result,
    ) {
        val args = arguments as? Map<*, *>
        val folderPath = args?.get("folderPath") as? String ?: ""
        if (folderPath.isBlank()) {
            result.error("argument", "folderPath is required", null)
            return
        }
        val destDir = File(folderPath)
        executor.execute {
            val results = ArrayList<Map<String, Any?>>()
            val items = synchronized(lock) { ArrayList(staged) }
            for (item in items) {
                try {
                    val dest = uniqueFile(destDir, item.displayName)
                    item.file.copyTo(dest, overwrite = false)
                    results.add(
                        mapOf(
                            "name" to item.displayName,
                            "ok" to true,
                            "path" to dest.absolutePath,
                        ),
                    )
                } catch (t: Throwable) {
                    Log.w(TAG, "import of ${item.displayName} failed", t)
                    results.add(
                        mapOf(
                            "name" to item.displayName,
                            "ok" to false,
                            "error" to (t.message ?: "copy failed"),
                        ),
                    )
                }
            }
            val text = synchronized(lock) { stagedText }
            if (text != null) {
                try {
                    val stamp = SimpleDateFormat(
                        "yyyyMMdd-HHmmss",
                        Locale.ROOT,
                    ).format(Date())
                    val dest = uniqueFile(destDir, "syncthing-flow-note-$stamp.txt")
                    dest.writeText(text, Charsets.UTF_8)
                    results.add(
                        mapOf("name" to dest.name, "ok" to true, "path" to dest.absolutePath),
                    )
                } catch (t: Throwable) {
                    results.add(
                        mapOf(
                            "name" to "text note",
                            "ok" to false,
                            "error" to (t.message ?: "write failed"),
                        ),
                    )
                }
            }
            // Consume: delete staged copies (imported or failed) and clear.
            synchronized(lock) {
                for (item in items) item.file.delete()
                staged.clear()
                stagedText = null
            }
            main.post {
                result.success(
                    mapOf(
                        "results" to results,
                        "importedCount" to results.count { it["ok"] == true },
                    ),
                )
            }
        }
    }

    /** Drops everything staged (user cancelled the share flow). */
    fun clear() {
        val items = synchronized(lock) {
            val copy = ArrayList(staged)
            staged.clear()
            stagedText = null
            copy
        }
        executor.execute {
            for (item in items) item.file.delete()
        }
    }

    /** Dangling staging cleanup on cold start (previous session crashed). */
    fun cleanupStaleStaging(context: Context) {
        executor.execute {
            val dir = File(context.cacheDir, STAGING_DIR)
            dir.listFiles()?.forEach { it.delete() }
        }
    }

    // ------------------------------------------------------------------ util

    private fun queryDisplayName(resolver: android.content.ContentResolver, uri: Uri): String? {
        return try {
            resolver.query(uri, arrayOf(OpenableColumns.DISPLAY_NAME), null, null, null)
                ?.use { cursor ->
                    if (cursor.moveToFirst()) {
                        cursor.getString(0)?.takeIf { it.isNotBlank() }
                    } else {
                        null
                    }
                }
        } catch (t: Throwable) {
            null
        }
    }

    /** Strips anything path-like out of a provider-supplied display name. */
    fun sanitizeName(name: String): String {
        val cleaned = name.replace('/', '_').replace('\\', '_').trim()
        if (cleaned.isEmpty() || cleaned == "." || cleaned == "..") return "shared-file"
        return cleaned
    }

    /**
     * First free `base (n).ext` for [name] inside [dir] — the collision
     * rule for both staging and the import destination (nothing a share
     * hands over may ever overwrite a synced file).
     */
    fun uniqueFile(dir: File, name: String): File {
        val candidate = File(dir, name)
        if (!candidate.exists()) return candidate
        val dot = name.lastIndexOf('.')
        val base = if (dot > 0) name.substring(0, dot) else name
        val ext = if (dot > 0) name.substring(dot) else ""
        var n = 1
        while (true) {
            val numbered = File(dir, "$base ($n)$ext")
            if (!numbered.exists()) return numbered
            n++
        }
    }
}
