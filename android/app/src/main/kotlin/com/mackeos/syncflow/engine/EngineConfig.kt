package com.mackeos.syncflow.engine

import java.io.File
import java.security.MessageDigest
import java.security.cert.CertificateFactory
import java.security.cert.X509Certificate
import javax.xml.XMLConstants
import javax.xml.parsers.DocumentBuilderFactory

/**
 * Reads engine bootstrap values from the engine-owned `config.xml`.
 *
 * Clean-room reimplementation informed by upstream
 * syncthing/syncthing-android `util/ConfigXml.java` (getApiKey/getWebGuiUrl):
 * the engine's GUI section carries `address` and `apikey`, and the engine's
 * self-signed HTTPS certificate lives in `https-cert.pem`.
 *
 * Secrets are intentionally never logged by this class; [ConfigReadException]
 * diagnostics carry file sizes and boolean presence flags only, never values.
 */
data class GuiConfig(
    val address: String,
    val apiKey: String,
)

/**
 * config.xml exists but its GUI credentials could not be read by any
 * available strategy.
 *
 * Extends [RuntimeException] DELIBERATELY (decision D12): the Flutter
 * Android embedding wraps channel handlers in a `catch (RuntimeException)`
 * only (verified at bytecode level in shipped build v1.0.3+5). A checked
 * exception thrown by a handler crosses the JNI boundary uncaught, is dropped
 * by the engine, and reaches Dart as a misleading `MissingPluginException` —
 * the exact failure mode field-reported on device for builds 1.0.2+4 and
 * 1.0.3+5. Every exception that can escape a bridge handler must therefore be
 * a RuntimeException so it surfaces as a typed, visible PlatformException.
 */
class ConfigReadException(diagnostics: String) : RuntimeException(diagnostics)

object EngineConfig {

    private const val MISSING = ""

    /**
     * Upper bound for the raw-scan strategy. A real engine config.xml is a few
     * KiB; anything far beyond that is abnormal and is diagnosed by size
     * instead of being slurped into memory.
     */
    private const val MAX_SCAN_BYTES = 4L * 1024 * 1024

    fun configFile(homeDir: File): File = File(homeDir, "config.xml")

    fun httpsCertFile(homeDir: File): File = File(homeDir, "https-cert.pem")

    /**
     * Returns null when config.xml does not exist yet.
     *
     * When the file exists but the credentials cannot be read, throws
     * [ConfigReadException] carrying sanitized diagnostics (sizes and boolean
     * presence flags only — never file values).
     *
     * Resilience background (device-test rounds 2, 4 and 5): the original
     * implementation enabled `FEATURE_SECURE_PROCESSING` unconditionally and
     * let parser exceptions propagate as checked exceptions. On the
     * device under test the read failed with a CHECKED exception, which the Flutter
     * embedding does not catch; the engine dropped it and Dart saw
     * `MissingPluginException(getConfigInfo)` while every earlier bridge call
     * had succeeded. This loader therefore (a) treats parser hardening as
     * best-effort — the file is app-private engine output, not untrusted
     * input, (b) falls back to a literal scan that involves no XML parser at
     * all, and (c) fails with a typed, diagnosable RuntimeException instead
     * of ever throwing a checked exception.
     */
    fun loadGuiConfig(configFile: File): GuiConfig? {
        if (!configFile.exists()) return null
        val notes = mutableListOf<String>()

        // Strategy 1: DOM parser (with optional hardening).
        try {
            val dbf = DocumentBuilderFactory.newInstance()
            try {
                dbf.setFeature(XMLConstants.FEATURE_SECURE_PROCESSING, true)
            } catch (t: Throwable) {
                // Android parser implementations vary in the features they
                // accept; several reject unknown features with a CHECKED
                // ParserConfigurationException. Skipping hardening here is
                // safe: the file is engine-generated inside app-private
                // storage, and the fallback below is literal (no entity
                // processing at all).
            }
            dbf.isNamespaceAware = false
            val doc = dbf.newDocumentBuilder().parse(configFile)
            val guiList = doc.getElementsByTagName("gui")
            if (guiList.length > 0) {
                val gui = guiList.item(0)
                val address = childText(gui, "address")
                val apiKey = childText(gui, "apikey")
                if (!address.isNullOrEmpty() && !apiKey.isNullOrEmpty()) {
                    return GuiConfig(address = address, apiKey = apiKey)
                }
                notes.add(
                    "dom: <gui> present but address=" +
                        (!address.isNullOrEmpty()) + " apikey=" + (!apiKey.isNullOrEmpty()),
                )
            } else {
                notes.add("dom: no <gui> element")
            }
        } catch (t: Throwable) {
            // Class name only: parser messages can quote file fragments, and
            // config.xml contains the API key. Diagnostics must stay secret-free.
            notes.add("dom: ${t.javaClass.simpleName}")
        }

        // Strategy 2: literal scan — no XML parser involved. Recovers from
        // parser quirks (feature rejection, entity/tokenizer behavior) as long
        // as the engine-generated markup is present in the file.
        try {
            val size = configFile.length()
            if (size > MAX_SCAN_BYTES) {
                notes.add("scan: file too large to scan ($size bytes)")
            } else {
                val raw = configFile.readText()
                val guiSection = Regex("<gui[\\s>].*?</gui>", RegexOption.DOT_MATCHES_ALL)
                    .find(raw)
                    ?.value
                if (guiSection == null) {
                    notes.add("scan: no <gui> element in raw markup")
                } else {
                    val address = Regex("<address>\\s*(.*?)\\s*</address>", RegexOption.DOT_MATCHES_ALL)
                        .find(guiSection)
                        ?.groupValues
                        ?.get(1)
                    val apiKey = Regex("<apikey>\\s*(.*?)\\s*</apikey>", RegexOption.DOT_MATCHES_ALL)
                        .find(guiSection)
                        ?.groupValues
                        ?.get(1)
                    if (!address.isNullOrEmpty() && !apiKey.isNullOrEmpty()) {
                        return GuiConfig(address = address, apiKey = apiKey)
                    }
                    notes.add(
                        "scan: <gui> present but address=" +
                            (!address.isNullOrEmpty()) + " apikey=" + (!apiKey.isNullOrEmpty()),
                    )
                }
            }
        } catch (t: Throwable) {
            notes.add("scan: ${t.javaClass.simpleName}")
        }

        throw ConfigReadException(
            "config.xml unreadable (${configFile.length()} bytes): ${notes.joinToString("; ")}",
        )
    }

    /** SHA-256 fingerprint (hex, lowercase, colon-free) of the engine HTTPS cert. */
    fun certSha256Fingerprint(certFile: File): String? {
        if (!certFile.exists()) return null
        val factory = CertificateFactory.getInstance("X.509")
        val cert = factory.generateCertificate(certFile.inputStream().buffered()) as X509Certificate
        return fingerprintOf(cert)
    }

    fun fingerprintOf(cert: X509Certificate): String {
        val digest = MessageDigest.getInstance("SHA-256").digest(cert.encoded)
        return digest.joinToString("") { "%02x".format(it) }
    }

    private fun childText(parent: org.w3c.dom.Node, name: String): String? {
        val children = parent.childNodes
        for (i in 0 until children.length) {
            val child = children.item(i)
            if (child.nodeType == org.w3c.dom.Node.ELEMENT_NODE && child.nodeName == name) {
                return child.textContent?.trim()
            }
        }
        return null
    }
}
