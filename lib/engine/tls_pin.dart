/// TLS certificate pinning for the engine's localhost REST endpoint.
///
/// The engine presents a self-signed certificate generated at first startup
/// (`https-cert.pem` in the engine home). Trust model (matches upstream
/// syncthing/syncthing-android `http/SyncthingTrustManager.java` and
/// decision D7): the exact certificate is pinned by SHA-256 of its DER bytes;
/// anything else is rejected. Certificate validation is never disabled.
library;

import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';

class TlsPin {
  /// SHA-256 of the certificate DER, lowercase hex.
  static String fingerprintOfDer(List<int> der) {
    return sha256.convert(der).toString();
  }

  /// Extracts the DER body from a PEM document and hashes it.
  static String fingerprintOfPem(String pem) {
    return sha256.convert(pemDerBytes(pem)).toString();
  }

  static Uint8List pemDerBytes(String pem) {
    final base64Body = pem
        .split('\n')
        .map((l) => l.trim())
        .where((l) => l.isNotEmpty && !l.startsWith('-----'))
        .join();
    return base64.decode(base64Body);
  }

  /// Fail-closed: a missing pin never trusts a certificate.
  static bool matches(X509Certificate certificate, String? expectedSha256Hex) {
    final expected = normalizeHex(expectedSha256Hex);
    if (expected == null) return false;
    return fingerprintOfDer(certificate.der) == expected;
  }

  static String? normalizeHex(String? value) {
    if (value == null) return null;
    final cleaned = value.replaceAll(':', '').trim().toLowerCase();
    if (cleaned.length != 64 || !RegExp(r'^[0-9a-f]+$').hasMatch(cleaned)) {
      return null;
    }
    return cleaned;
  }
}
