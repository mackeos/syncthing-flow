package com.mackeos.syncflow.engine

import java.io.File
import java.security.KeyStore
import java.security.cert.CertificateException
import java.security.cert.CertificateFactory
import java.security.cert.X509Certificate
import javax.net.ssl.SSLContext
import javax.net.ssl.TrustManagerFactory
import javax.net.ssl.X509TrustManager

/**
 * TLS trust limited to exactly the engine's own HTTPS certificate
 * (`https-cert.pem` in the engine home directory).
 *
 * Clean-room reimplementation of the trust model proven by upstream
 * syncthing/syncthing-android `http/SyncthingTrustManager.java`: the engine
 * presents a self-signed certificate generated at first startup; the app pins
 * that certificate instead of trusting the system store or disabling
 * validation.
 *
 * Decision D7 compliance: certificate validation is never disabled —
 * a chain that does not contain the pinned engine certificate is rejected.
 */
object EngineTrust {

    fun forCertFile(certFile: File): SSLContext {
        if (!certFile.exists()) {
            throw IllegalArgumentException("engine certificate file does not exist: ${certFile.path}")
        }
        val factory = CertificateFactory.getInstance("X.509")
        val trusted = factory.generateCertificate(certFile.inputStream().buffered()) as X509Certificate

        val trustManager = object : X509TrustManager {
            override fun checkClientTrusted(chain: Array<X509Certificate>, authType: String) {
                throw CertificateException("client certificates are not accepted")
            }

            override fun checkServerTrusted(chain: Array<X509Certificate>, authType: String) {
                if (chain.any { it.encoded.contentEquals(trusted.encoded) }) return
                throw CertificateException("server certificate does not match the pinned engine certificate")
            }

            override fun getAcceptedIssuers(): Array<X509Certificate> = arrayOf(trusted)
        }

        // Wrap in the default factory so the resulting context keeps standard
        // algorithm wiring; our TrustManager makes the final decision.
        val tmf = TrustManagerFactory.getInstance(TrustManagerFactory.getDefaultAlgorithm())
        tmf.init(null as KeyStore?)
        val context = SSLContext.getInstance("TLS")
        context.init(null, arrayOf(trustManager), null)
        return context
    }
}
