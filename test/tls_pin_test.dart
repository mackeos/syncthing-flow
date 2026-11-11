// TLS pinning unit tests. The fixture certificate (CN=syncthing-test) was
// generated for tests only; its DER SHA-256 was computed independently with
// an external tool and is asserted here — a mismatch would mean the pinning
// math (PEM -> DER -> SHA-256) is wrong.
//
// The positive X509Certificate pinning path (TlsPin.matches with a live
// dart:io certificate object) cannot be constructed in unit tests; that
// comparison logic is covered by the Kotlin JVM tests on the shared fixture.
library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:syncthing_flow/engine/tls_pin.dart';

const String expectedFingerprint =
    'b41a21504ce333dafff2e50db554d90db4703a1926655e5e7df445638ab539d1';

void main() {
  final pemFile = File('test/fixtures/fixture-cert.pem');

  test('fingerprintOfPem hashes the DER body of the PEM fixture', () {
    expect(pemFile.existsSync(), isTrue,
        reason: 'test fixture must ship with the repository');
    final pem = pemFile.readAsStringSync();
    expect(TlsPin.fingerprintOfPem(pem), expectedFingerprint);
  });

  test('fingerprint is stable, lowercase, 64 hex chars', () {
    final f1 = TlsPin.fingerprintOfPem(pemFile.readAsStringSync());
    final f2 = TlsPin.fingerprintOfPem(pemFile.readAsStringSync());
    expect(f1, f2);
    expect(f1.length, 64);
    expect(f1, matches(RegExp(r'^[0-9a-f]{64}$')));
  });

  test('normalizeHex accepts colons and mixed case', () {
    final coloned = TlsPin.normalizeHex(
        'B4:1A:21:50:4C:E3:33:DA:FF:F2:E5:0D:B4:90:DB:47'
        ':03:A1:92:66:55:E5:E7:DF:44:56:38:AB:53:9D:1A:BC');
    // 32 bytes = 64 hex chars; colons removed.
    expect(coloned, isNotNull);
    expect(coloned!.length, 64);
  });

  test('normalizeHex rejects junk, wrong length, null', () {
    expect(TlsPin.normalizeHex('nothex'), isNull);
    expect(TlsPin.normalizeHex('ab'), isNull);
    expect(TlsPin.normalizeHex(null), isNull);
    expect(TlsPin.normalizeHex('zz${'0' * 62}'), isNull);
  });

  test('pemDerBytes strips PEM armor and decodes DER', () {
    final pem = pemFile.readAsStringSync();
    final der = TlsPin.pemDerBytes(pem);
    expect(der.first, 0x30, reason: 'DER SEQUENCE tag expected for X.509');
    expect(der.length, greaterThan(500));
  });
}
