/// Parser tests for the M2 sync models, executed against REAL engine
/// responses captured during the live two-engine verification run of the
/// pinned v2.1.6 engine (see docs/REST-VERIFICATION.md, M2 section). The
/// fixtures are the contract: if the engine changes shape, these tests fail
/// before the dashboard can mis-render.
///
/// Fixtures (real data, captured on the build host):
///   m2-system-status.json       GET /rest/system/status
///   m2-connections-paired.json  GET /rest/system/connections (paired+synced)
///   m2-db-status-synced.json    GET /rest/db/status?folder=vx (after sync)
///   m2-config-folders.json      GET /rest/config/folders
///   m2-config-devices.json      GET /rest/config/devices
///   m2-events-paired.json       GET /rest/events (full pairing session)
library;

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:syncthing_flow/engine/sync_models.dart';

Object? _fixture(String name) {
  final file = File('test/fixtures/$name');
  return json.decode(file.readAsStringSync());
}

void main() {
  group('SystemStatus (real /rest/system/status)', () {
    test('parses myID and uptime', () {
      final json = _fixture('m2-system-status.json') as Map<String, Object?>;
      final status = SystemStatus.fromJson(json);
      expect(status.myId, matches(RegExp(r'^([A-Z0-9]{7}-){7}[A-Z0-9]{7}$')));
      expect(status.uptimeSeconds, greaterThanOrEqualTo(0));
    });
  });

  group('ConnectionsSnapshot (real paired /rest/system/connections)', () {
    test('parses the connected peer with verified v2.1.6 shape', () {
      final json =
          _fixture('m2-connections-paired.json') as Map<String, Object?>;
      final conns = ConnectionsSnapshot.fromJson(json);

      // The pairing run connected exactly one remote device.
      expect(conns.connections, hasLength(1));
      final entry = conns.connections.values.single;

      expect(entry.connected, isTrue);
      expect(entry.clientVersion, startsWith('v2.'));
      expect(entry.address, isNotNull);
      // v2.1.6 removed the v1 rate fields — the app computes rates itself.
      expect(entry.inBytesTotal, greaterThanOrEqualTo(0));
      expect(entry.outBytesTotal, greaterThanOrEqualTo(0));

      expect(conns.totalInBytes, greaterThanOrEqualTo(0));
      expect(conns.totalOutBytes, greaterThanOrEqualTo(0));
      expect(conns.totalAt, isNotNull);
    });

    test('parses the empty shape (fresh engine, no devices)', () {
      final json = _fixture('m2-connections.json') as Map<String, Object?>;
      final conns = ConnectionsSnapshot.fromJson(json);
      expect(conns.connections, isEmpty);
      expect(conns.totalInBytes, 0);
      expect(conns.totalOutBytes, 0);
    });
  });

  group('FolderStatus (real /rest/db/status after a real sync)', () {
    test('reflects the synced 39-byte fixture file', () {
      final json =
          _fixture('m2-db-status-synced.json') as Map<String, Object?>;
      final status = FolderStatus.fromJson(json);

      expect(status.state, 'idle');
      expect(status.globalBytes, 39); // the hello.txt written by the run
      expect(status.localBytes, 39);
      expect(status.needBytes, 0);
      expect(status.pullErrors, 0);
      expect(status.errors, 0);
      expect(status.stateChanged, isNotNull);
      expect(status.invalid, anyOf(isNull, isEmpty));
    });

    test('tolerates missing optional fields (no fake values)', () {
      final status = FolderStatus.fromJson(const {});
      expect(status.state, 'unknown');
      expect(status.globalBytes, 0);
      expect(status.invalid, isNull);
      expect(status.error, isNull);
    });
  });

  group('FolderConfig / DeviceConfig (real modern config API)', () {
    test('parses the folder created over PUT /rest/config/folders', () {
      final list = _fixture('m2-config-folders.json') as List<Object?>;
      final folders = list
          .whereType<Map>()
          .map((m) => FolderConfig.fromJson(m.cast<String, Object?>()))
          .toList();

      expect(folders, hasLength(1));
      final folder = folders.single;
      expect(folder.id, 'vx');
      expect(folder.label, 'Verification');
      expect(folder.type, 'sendreceive');
      expect(folder.paused, isFalse);
      expect(folder.path, endsWith('/data'));
      // The config fixture was captured in the single-engine run: shared
      // with the engine's own device ID only.
      expect(folder.deviceIds, hasLength(1));
      expect(
        folder.deviceIds.single,
        matches(RegExp(r'^([A-Z0-9]{7}-){7}[A-Z0-9]{7}$')),
      );
    });

    test('parses device configs with valid IDs', () {
      final list = _fixture('m2-config-devices.json') as List<Object?>;
      final devices = list
          .whereType<Map>()
          .map((m) => DeviceConfig.fromJson(m.cast<String, Object?>()))
          .toList();

      expect(devices, hasLength(1));
      expect(
        devices.single.deviceId,
        matches(RegExp(r'^([A-Z0-9]{7}-){7}[A-Z0-9]{7}$')),
      );
      expect(devices.single.name, isNotEmpty);
      expect(devices.single.addresses, isNotEmpty);
    });
  });

  group('EngineEvent (real /rest/events from the pairing session)', () {
    test('contains the verified event kinds in order', () {
      final list = _fixture('m2-events-paired.json') as List<Object?>;
      final events = list
          .whereType<Map>()
          .map((m) => EngineEvent.fromJson(m.cast<String, Object?>()))
          .toList();

      expect(events, isNotEmpty);
      final types = events.map((e) => e.type).toSet();
      // Observed live during connect + sync of the fixture file:
      expect(types, containsAll(<String>[
        'DeviceConnected',
        'StateChanged',
        'FolderSummary',
        'LocalIndexUpdated',
        'RemoteIndexUpdated',
      ]));

      // Monotonic ids; the last id is what the dashboard uses as `since`.
      for (var i = 1; i < events.length; i++) {
        expect(events[i].id, greaterThan(events[i - 1].id));
      }
      expect(events.last.time, isNotEmpty);

      final stateChange = events.firstWhere((e) => e.type == 'StateChanged');
      expect((stateChange.data as Map)['folder'], 'vx');
    });
  });
}
