/// Tests for deviceIdFromScan — the QR-scanned payload extraction (M4, D15
/// closure). The candidate device ID is a REAL engine-generated ID captured
/// during the M4 verification runs (A engine of rest_verify_m4.sh); the
/// invalid cases mirror the engine's own validation semantics ported in
/// lib/engine/device_id.dart.
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:syncthing_flow/engine/device_id.dart';

void main() {
  const realId = 'H7SZUW3-EPKBLPI-KQRFGWP-XYZJKLW-4KAOQCO-33J2AHN-Y4LPZPA-CAIL7QB';

  group('deviceIdFromScan (verified payload shapes)', () {
    test('raw dashed device ID (what this app and the Web GUI encode)',
        () async {
      final result = deviceIdFromScan(realId);
      expect(result.isValid, isTrue);
      expect(result.canonical, realId);
    });

    test('Web GUI share URL carrying ?id=…', () async {
      final result = deviceIdFromScan('https://192.168.1.10:8384/?id=$realId');
      expect(result.isValid, isTrue);
      expect(result.canonical, realId);
    });

    test('lowercase QR payload normalises like manual entry does', () async {
      final result = deviceIdFromScan(realId.toLowerCase());
      expect(result.isValid, isTrue);
      expect(result.canonical, realId);
    });

    test('typo digits (0/1/8) are corrected per the engine normalisation',
        () async {
      // The engine maps 0->O, 1->I, 8->B before validation; a QR rendered in
      // a font that leaked digits must still validate (same path as typing).
      final mangled = realId
          .replaceAll('O', '0')
          .replaceAll('I', '1')
          .replaceAll('B', '8');
      final result = deviceIdFromScan(mangled);
      expect(result.isValid, isTrue);
      expect(result.canonical, realId);
    });

    test('a corrupted checksum is rejected with the honest reason', () async {
      // Single-character corruption of a data position (H->J in the first
      // group) breaks that group's Luhn-mod-32 check digit.
      final broken = realId.replaceFirst('H7SZUW3', 'J7SZUW3');
      final result = deviceIdFromScan(broken);
      expect(result.isValid, isFalse);
      expect(result.error, contains('Checksum invalid'));
    });

    test('a QR without any device ID is rejected explicitly — never guessed',
        () async {
      for (final payload in [
        'https://example.com/some-page',
        'hello world',
        'MEBKM:TITLE:Google;URL:https://google.com;;',
        '',
      ]) {
        final result = deviceIdFromScan(payload);
        expect(result.isValid, isFalse, reason: 'payload: "$payload"');
        expect(result.error, contains('No valid device ID found'));
      }
    });
  });
}
