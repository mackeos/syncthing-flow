/// v1.17.0 model tests: the live-verified v2.1.7 config contracts for the
/// new fields — fsWatcherDelayS (flat float seconds), minDiskFree
/// ({value, unit} object), and per-device maxSendKbps/maxRecvKbps (flat
/// ints, 0 = unlimited) — plus the wire shapes the UI rides into the
/// create/PATCH calls. Contract source: scripts/rest_verify_v1170_config.sh
/// against the real pinned binary (transcript logs/verify-v1170-config.log).
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:syncthing_flow/engine/sync_models.dart';

void main() {
  group('FolderConfig v1.17.0 fields (live v2.1.7 contract)', () {
    test('absent fields keep the verified engine defaults', () {
      final folder = FolderConfig.fromJson({
        'id': 'f',
        'label': '',
        'path': '/tmp/f',
        'type': 'sendreceive',
        'paused': false,
      });
      expect(folder.fsWatcherDelayS, 10.0);
      expect(folder.minDiskFreeValue, 1.0);
      expect(folder.minDiskFreeUnit, '%');
    });

    test('flat float delay parses int and fractional wire values', () {
      // The engine default marshals as an INTEGER 10.
      final intish = FolderConfig.fromJson({
        'id': 'f',
        'fsWatcherDelayS': 10,
        'minDiskFree': {'value': 1, 'unit': '%'},
      });
      expect(intish.fsWatcherDelayS, 10.0);
      // Fractional values round-trip (verified live with 7.5).
      final frac = FolderConfig.fromJson({
        'id': 'f',
        'fsWatcherDelayS': 7.5,
        'minDiskFree': {'value': 5, 'unit': '%'},
      });
      expect(frac.fsWatcherDelayS, 7.5);
      expect(frac.minDiskFreeValue, 5.0);
    });

    test('minDiskFree object parses value+unit; GiB unit survives', () {
      final folder = FolderConfig.fromJson({
        'id': 'f',
        'minDiskFree': {'value': 2, 'unit': 'GiB'},
      });
      expect(folder.minDiskFreeValue, 2.0);
      expect(folder.minDiskFreeUnit, 'GiB');
      // Malformed object falls back to the default rather than throwing
      // (the engine owns the schema; the app must never crash on it).
      final broken = FolderConfig.fromJson({
        'id': 'f',
        'minDiskFree': 'garbage',
      });
      expect(broken.minDiskFreeValue, 1.0);
      expect(broken.minDiskFreeUnit, '%');
    });

    test('display text helpers render whole numbers without decimals', () {
      const whole = FolderConfig(
        id: 'f',
        label: '',
        path: '/tmp/f',
        type: 'sendreceive',
        paused: false,
        deviceIds: [],
      ); // 10.0 / 1.0
      expect(whole.fsWatcherDelaySText, '10');
      expect(whole.minDiskFreeValueText, '1');
      const frac = FolderConfig(
        id: 'f',
        label: '',
        path: '/tmp/f',
        type: 'sendreceive',
        paused: false,
        deviceIds: [],
        fsWatcherDelayS: 7.5,
        minDiskFreeValue: 2.5,
      );
      expect(frac.fsWatcherDelaySText, '7.5');
      expect(frac.minDiskFreeValueText, '2.5');
    });

    test('create and PATCH payloads carry the three fields', () {
      const folder = FolderConfig(
        id: 'f',
        label: 'L',
        path: '/tmp/f',
        type: 'sendreceive',
        paused: false,
        deviceIds: [],
        fsWatcherDelayS: 7.5,
        minDiskFreeValue: 2.0,
        minDiskFreeUnit: 'GiB',
      );
      for (final body in [folder.toCreateJson(), folder.toPatchJson()]) {
        expect(body['fsWatcherDelayS'], 7.5);
        expect(body['minDiskFree'], {'value': 2.0, 'unit': 'GiB'});
      }
    });

    test('copyWith covers the new fields', () {
      const folder = FolderConfig(
        id: 'f',
        label: '',
        path: '/tmp/f',
        type: 'sendreceive',
        paused: false,
        deviceIds: [],
      );
      final edited = folder.copyWith(
        fsWatcherDelayS: 3.5,
        minDiskFreeValue: 4.0,
        minDiskFreeUnit: 'MiB',
      );
      expect(edited.fsWatcherDelayS, 3.5);
      expect(edited.minDiskFreeValue, 4.0);
      expect(edited.minDiskFreeUnit, 'MiB');
      // Untouched fields keep the base values.
      expect(edited.order, 'random');
      expect(edited.maxConflicts, 10);
    });

    test('unit dropdown list is the UI-guarded set', () {
      // The engine silently accepts bogus units (live-verified HTTP 200),
      // so the UI constrains choices to this list.
      expect(FolderConfig.kMinDiskFreeUnits, ['%', 'KiB', 'MiB', 'GiB']);
    });
  });

  group('DeviceConfig v1.17.0 bandwidth caps (live v2.1.7 contract)', () {
    test('absent caps default to 0 = unlimited', () {
      final device = DeviceConfig.fromJson({
        'deviceID': 'D',
        'name': '',
        'addresses': ['dynamic'],
        'paused': false,
      });
      expect(device.maxSendKbps, 0);
      expect(device.maxRecvKbps, 0);
    });

    test('caps parse from the wire', () {
      final device = DeviceConfig.fromJson({
        'deviceID': 'D',
        'maxSendKbps': 1024,
        'maxRecvKbps': 2048,
      });
      expect(device.maxSendKbps, 1024);
      expect(device.maxRecvKbps, 2048);
    });

    test('create and PATCH payloads carry the caps', () {
      const device = DeviceConfig(
        deviceId: 'D',
        name: 'n',
        addresses: ['dynamic'],
        paused: false,
        maxSendKbps: 1024,
        maxRecvKbps: 2048,
      );
      for (final body in [device.toCreateJson(), device.toPatchJson()]) {
        expect(body['maxSendKbps'], 1024);
        expect(body['maxRecvKbps'], 2048);
      }
    });
  });
}
