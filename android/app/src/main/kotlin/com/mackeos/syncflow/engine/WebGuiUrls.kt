package com.mackeos.syncflow.engine

/**
 * Builds the external-browser Web GUI URL from the engine's configured GUI
 * address (M5, decision D7). Pure string logic, unit tested.
 *
 * Rules:
 *  * HTTPS only — the engine serves HTTPS with its self-signed certificate;
 *    an already-absolute URL from the config is passed through untouched.
 *  * Loopback only — a wildcard bind (empty host, 0.0.0.0, ::) is rewritten
 *    to 127.0.0.1 so the browser never opens the GUI on a routable address.
 *  * The API key is deliberately NEVER part of the URL or this class.
 */
object WebGuiUrls {

    fun fromGuiAddress(guiAddress: String): String {
        val raw = guiAddress.trim()
        if (raw.contains("://")) return raw
        val idx = raw.lastIndexOf(':')
        // An empty host (":8384") is the engine's wildcard-bind shorthand and
        // lands on idx == 0; only a colon-less address is truly malformed.
        if (idx < 0) {
            throw IllegalArgumentException(
                "engine GUI address does not contain a host:port (value not logged)",
            )
        }
        val host = raw.substring(0, idx).trim('[', ']')
        val port = raw.substring(idx + 1)
        val loopback = when (host) {
            "", "0.0.0.0", "::", "any" -> "127.0.0.1"
            else -> host
        }
        return "https://$loopback:$port/"
    }
}
