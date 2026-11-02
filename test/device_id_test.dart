/// Device ID validation tests. The positive cases are REAL device IDs
/// produced by the pinned engine v2.1.6 during the M3 host-engine
/// verification runs (generate + two-engine E2E); the negative cases mirror
/// the engine's own rejection behavior (`/rest/svc/deviceid` returned
/// `incorrect length` for every hand-mangled ID — captured in
/// logs/rest-verify-results.txt).
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:syncthing_flow/engine/device_id.dart';

void main() {
  group('validateDeviceId — real engine-generated IDs', () {
    const ids = [
      'JF5R67S-SW4GW7Y-NZNMN3A-HSBBOOK-JVHPH7B-66BEIXY-PKNISDK-SXZFEQS',
      'AEDMDFP-XCEKJ3R-GZDCXZX-EBECPU2-X5XAXMP-4X2QGDV-OOQGOSU-R6ZZDQQ',
      'OLVUU3C-DS3MULC-A3VFNTF-YFNP5WB-BSQOO7V-D7ZBXMY-CSGQS3O-6BYU4A7',
      'WT5IBZN-YCMPTQE-NRO4L6O-22DXFMR-X3RQ5E6-KJDRPBK-KQ5JFSM-DP4UYA5',
      'RS5DWVA-3U2JAB4-NYROWL5-WCLCHTE-NAL5C62-2RKOSSV-U4UVU4Q-IFCZIQF',
      '2IIYSQO-EBPNFD3-ZPK75ZA-YSEBHGQ-HLPAXLY-DPV6Y6C-5O6WERK-BTQARAS',
    ];
    for (final id in ids) {
      test('accepts $id', () {
        final result = validateDeviceId(id);
        expect(result.isValid, isTrue, reason: result.error);
        expect(result.canonical, id);
      });
    }
  });

  group('validateDeviceId — normalisation (engine UnmarshalText semantics)', () {
    test('lowercase input is uppercased', () {
      final r = validateDeviceId(
        'olvuu3c-ds3mulc-a3vfntf-yfnp5wb-bsqoo7v-d7zbxmy-csgqs3o-6byu4a7',
      );
      expect(r.isValid, isTrue);
      expect(r.canonical,
          'OLVUU3C-DS3MULC-A3VFNTF-YFNP5WB-BSQOO7V-D7ZBXMY-CSGQS3O-6BYU4A7');
    });

    test('typo digits 0/1/8 are corrected to O/I/B like the engine', () {
      final r = validateDeviceId(
        'OLVUU3C-DS3MULC-A3VFNTF-YFNP5WB-BSQOO7V-D7ZBXMY-CSGQS3O-6BYU4A7'
            .replaceAll('O', '0'),
      );
      expect(r.isValid, isTrue, reason: r.error);
      expect(r.canonical,
          'OLVUU3C-DS3MULC-A3VFNTF-YFNP5WB-BSQOO7V-D7ZBXMY-CSGQS3O-6BYU4A7');
    });

    test('spaces and "=" padding are stripped', () {
      final r = validateDeviceId(
        ' OLVUU3C DS3MULC A3VFNTF YFNP5WB BSQOO7V D7ZBXMY CSGQS3O 6BYU4A7=',
      );
      expect(r.isValid, isTrue, reason: r.error);
    });
  });

  group('validateDeviceId — rejections', () {
    test('rejects empty input', () {
      expect(validateDeviceId('').isValid, isFalse);
    });

    test('rejects wrong length (engine: incorrect length)', () {
      expect(validateDeviceId('NOTAVALID').error, contains('incorrect length'));
    });

    test('rejects a corrupted check digit', () {
      // Undashed 56-char form; index 13 is group 1's Luhn check char. Any
      // different character there must fail validation (verified: no
      // substitute in the whole alphabet still validates).
      const undashed =
          'OLVUU3CDS3MULCA3VFNTFYFNP5WBBSQOO7VD7ZBXMYCSGQS3O6BYU4A7';
      final substitute = undashed[13] == 'C' ? 'D' : 'C';
      final broken = undashed.substring(0, 13) +
          substitute +
          undashed.substring(14);
      expect(validateDeviceId(broken).isValid, isFalse);
    });

    test('rejects characters outside the alphabet after cleaning', () {
      // '9' is not in the base32 alphabet and is not a typo-corrected digit.
      final r = validateDeviceId(
        'OLVUU3C-DS3MULC-A3VFNTF-YFNP5WB-BSQOO7V-D7ZBXMY-CSGQS3O-9BYU4A7',
      );
      expect(r.isValid, isFalse);
    });
  });

  group('luhn32 check char (engine algorithm parity)', () {
    test('the legacy 52-char form gains the same check digits the engine adds', () {
      // Strip the four check chars (indices 13, 27, 41, 55) from a real
      // engine ID — the legacy pre-v0.9.0 form. validateDeviceId must re-add
      // exactly the original check digits.
      const full56 =
          'OLVUU3CDS3MULCA3VFNTFYFNP5WBBSQOO7VD7ZBXMYCSGQS3O6BYU4A7';
      final legacy52 = full56.substring(0, 13) +
          full56.substring(14, 27) +
          full56.substring(28, 41) +
          full56.substring(42, 55);
      expect(legacy52.length, 52);
      final padded = validateDeviceId(legacy52);
      expect(padded.isValid, isTrue, reason: padded.error);
      expect(
        padded.canonical,
        'OLVUU3C-DS3MULC-A3VFNTF-YFNP5WB-BSQOO7V-D7ZBXMY-CSGQS3O-6BYU4A7',
      );
    });
  });

  group('suggestFolderId', () {
    test('derives a clean id from a label', () {
      expect(suggestFolderId('My Photos 2026!'), 'my-photos-2026');
    });

    test('collapses separators and trims dashes', () {
      expect(suggestFolderId('  --Weird__Name--  '), 'weird-name');
    });

    test('caps at 63 characters', () {
      expect(suggestFolderId('a' * 100).length, 63);
    });

    test('empty/non-alphanumeric label yields empty suggestion', () {
      expect(suggestFolderId('   '), '');
      expect(suggestFolderId('???'), '');
    });
  });
}
