package com.mackeos.syncflow.engine

import android.util.Log
import org.json.JSONObject
import java.io.File
import java.net.URL
import java.net.URLEncoder
import javax.net.ssl.HttpsURLConnection

/**
 * v1.11.0 (WS-A): minimal REST client for the NATIVE side of the background
 * features — run-condition enforcement (pause/resume folders), the live
 * status notification, and pending-device discovery.
 *
 * The Dart [SyncthingRestClient] remains the UI's client; this helper exists
 * because enforcement must keep working when the Flutter engine (and with it
 * the whole Dart isolate) is not running. It reuses the exact trust model:
 * the connection is pinned to the engine's HTTPS certificate via
 * [EngineTrust.forCertFile] (decision D7) and authenticated with the
 * `X-API-Key` header read from the engine config — the same verified surface
 * the Dart client uses (headers/paths mirrored from lib/engine/rest_client.dart).
 *
 * Failure posture: every method returns null / -1 on ANY failure and never
 * throws — background enforcement must be able to fail silently and retry on
 * the next cycle without killing the service. Callers log the observable
 * outcome to the engine log ([EngineManager.logHost]) so the user can see
 * what the background feature actually did.
 */
object EngineRest {

    private const val TAG = "EngineRest"
    private const val CONNECT_TIMEOUT_MS = 5_000
    private const val READ_TIMEOUT_MS = 10_000

    /**
     * GET returning the parsed body, or null on any failure. `query` entries
     * are URL-encoded; a null value omits the parameter.
     */
    fun getJson(guiAddress: String, apiKey: String, certFile: File, path: String, query: Map<String, String?> = emptyMap()): JSONObject? {
        val url = buildUrl(guiAddress, path, query) ?: return null
        return try {
            val conn = open(url, apiKey, certFile)
            conn.requestMethod = "GET"
            val code = conn.responseCode
            if (code != 200) {
                Log.i(TAG, "GET $path -> $code")
                conn.disconnect()
                return null
            }
            conn.inputStream.bufferedReader().use { reader ->
                JSONObject(reader.readText())
            }.also { conn.disconnect() }
        } catch (t: Throwable) {
            Log.i(TAG, "GET $path failed: ${t.javaClass.simpleName}")
            null
        }
    }

    /** GET returning a JSON ARRAY body (`/rest/config/folders`), or null. */
    fun getArray(guiAddress: String, apiKey: String, certFile: File, path: String): org.json.JSONArray? {
        val url = buildUrl(guiAddress, path, emptyMap()) ?: return null
        return try {
            val conn = open(url, apiKey, certFile)
            conn.requestMethod = "GET"
            val code = conn.responseCode
            if (code != 200) {
                Log.i(TAG, "GET $path -> $code")
                conn.disconnect()
                return null
            }
            conn.inputStream.bufferedReader().use { reader ->
                org.json.JSONArray(reader.readText())
            }.also { conn.disconnect() }
        } catch (t: Throwable) {
            Log.i(TAG, "GET $path failed: ${t.javaClass.simpleName}")
            null
        }
    }

    /**
     * PATCH with a JSON body; returns the HTTP status code, or -1 on any
     * transport failure. 200 is the caller's success (verified PATCH config
     * surface — the Dart settings editor uses the same verb/paths).
     */
    fun patchJson(guiAddress: String, apiKey: String, certFile: File, path: String, body: JSONObject): Int {
        val url = buildUrl(guiAddress, path, emptyMap()) ?: return -1
        return try {
            val conn = open(url, apiKey, certFile)
            conn.requestMethod = "PATCH"
            conn.doOutput = true
            conn.setRequestProperty("Content-Type", "application/json")
            conn.outputStream.use { out ->
                out.write(body.toString().toByteArray(Charsets.UTF_8))
                out.flush()
            }
            val code = conn.responseCode
            // Drain the error stream so the connection can be reused/closed cleanly.
            if (code >= 400) {
                conn.errorStream?.close()
            } else {
                conn.inputStream?.close()
            }
            conn.disconnect()
            code
        } catch (t: Throwable) {
            Log.i(TAG, "PATCH $path failed: ${t.javaClass.simpleName}")
            -1
        }
    }

    private fun buildUrl(guiAddress: String, path: String, query: Map<String, String?>): URL? {
        val normalized = if (guiAddress.contains("://")) guiAddress else "https://$guiAddress"
        val sb = StringBuilder(normalized).append(path)
        val entries = query.filterValues { it != null }
        if (entries.isNotEmpty()) {
            sb.append('?')
            sb.append(
                entries.entries.joinToString("&") { (k, v) ->
                    "${URLEncoder.encode(k, "UTF-8")}=${URLEncoder.encode(v, "UTF-8")}"
                },
            )
        }
        return try {
            URL(sb.toString())
        } catch (t: Throwable) {
            Log.i(TAG, "bad URL for $path: ${t.message}")
            null
        }
    }

    private fun open(url: URL, apiKey: String, certFile: File): HttpsURLConnection {
        val conn = url.openConnection() as HttpsURLConnection
        conn.connectTimeout = CONNECT_TIMEOUT_MS
        conn.readTimeout = READ_TIMEOUT_MS
        conn.sslSocketFactory = EngineTrust.forCertFile(certFile).socketFactory
        // Identity is pinned to the engine's exact certificate; the hostname
        // check is redundant under this pinning model (same as the health probe).
        conn.hostnameVerifier = javax.net.ssl.HostnameVerifier { _, _ -> true }
        conn.setRequestProperty("X-API-Key", apiKey)
        return conn
    }
}
