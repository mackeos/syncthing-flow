/// v1.15.0 model tests: per-folder advanced options (order / ignorePerms /
/// maxConflicts) against the engine v2.1.7 contract verified 15/15 live —
/// scripts/verify_folder_advanced_v1150.sh.
///
/// The load-bearing regression here is the maxConflicts DEFAULT: the engine
/// default is 10, and 0 is a MEANINGFUL value (disables conflict copies) —
/// so an absent JSON field must read 10, never 0.
library;

import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:syncthing_flow/engine/engine_bridge.dart';
import 'package:syncthing_flow/engine/engine_controller.dart';
import 'package:syncthing_flow/engine/engine_state.dart';
import 'package:syncthing_flow/engine/rest_client.dart';
import 'package:syncthing_flow/engine/sync_config_controller.dart';
import 'package:syncthing_flow/engine/sync_models.dart';

/// Minimal bridge: unit-test scope (no streams exercised).
class _FakeBridge extends EngineBridge {
  final stateCtrl = StreamController<EngineSnapshot>.broadcast();
  final logCtrl = StreamController<String>.broadcast();

  @override
  Future<BootstrapInfo> bootstrap() async => const BootstrapInfo(
        configExists: true,
        configDir: '/data/x',
        binaryPath: '/native/lib/libsyncthing.so',
        abi: 'arm64-v8a',
      );

  @override
  Future<bool> ensureConfig() async => true;

  @override
  Future<GuiConfigInfo> getConfigInfo() async =>
      const GuiConfigInfo(guiAddress: '127.0.0.1:8384', apiKey: 'k');

  @override
  Future<String?> getCertFingerprint() async => 'a' * 64;

  @override
  Future<EngineSnapshot> getEngineState() async =>
      const EngineSnapshot(status: EngineStatus.disabled);

  @override
  Stream<EngineSnapshot> get stateStream => stateCtrl.stream;

  @override
  Stream<String> get logStream => logCtrl.stream;
}

class _BulkClient extends SyncthingRestClient {
  _BulkClient()
      : super(
            guiAddress: '127.0.0.1:8384',
            apiKey: 'k',
            pinnedCertSha256: null);

  List<FolderConfig> foldersValue = const [];
  final updatedIds = <String>[];
  final failedIds = <String>{};

  /// v1.15.0 test hook: when set, version() fails like an unreachable
  /// engine — refreshRestInfo ends unauthenticated and _client stays null.
  bool failAuth = false;

  @override
  Future<bool> health() async => true;

  @override
  Future<EngineVersionInfo> version() async {
    if (failAuth) throw const RestConnectionFailure('scripted failure');
    return const EngineVersionInfo(
      version: 'v2.1.7',
      codename: 'Hafnium Hornet',
      os: 'android',
      arch: 'arm64',
      longVersion: 'test',
    );
  }

  @override
  Future<String> localDeviceId() async =>
      'H7SZUW3-EPKBLPI-KQRFGWP-XYZJKLW-4KAOQCO-33J2AHN-Y4LPZPA-CAIL7QB';

  @override
  Future<List<FolderConfig>> configFolders() async => foldersValue;

  @override
  Future<List<DeviceConfig>> configDevices() async => const [];

  @override
  Future<bool> restartRequired() async => false;

  @override
  Future<void> updateFolder(String id, Map<String, Object?> patch) async {
    if (failedIds.contains(id)) {
      throw const RestConnectionFailure('scripted failure');
    }
    updatedIds.add(id);
  }
}

FolderConfig _folder(String id, {bool paused = false}) => FolderConfig(
      id: id,
      label: id,
      path: '/data/$id',
      type: 'sendreceive',
      paused: paused,
      deviceIds: const [],
    );

void main() {
  group('FolderConfig advanced options (v1.15.0)', () {
    test('fresh-engine defaults: order=random, ignorePerms=false, maxConflicts=10',
        () {
      final f = FolderConfig.fromJson(const {
        'id': 'x',
        'label': 'X',
        'path': '/data/x',
        'type': 'sendreceive',
        'paused': false,
      });
      expect(f.order, 'random');
      expect(f.ignorePerms, isFalse);
      expect(f.maxConflicts, 10);
    });

    test('absent maxConflicts must NOT read 0 (0 disables conflict copies!)',
        () {
      final f = FolderConfig.fromJson(const {
        'id': 'x',
        'maxConflicts': null,
      });
      expect(f.maxConflicts, 10,
          reason: 'an absent field means engine default 10 — mapping it to 0 '
              'would silently disable conflict copies');
    });

    test('explicit values round-trip through fromJson', () {
      final f = FolderConfig.fromJson(const {
        'id': 'x',
        'order': 'newestFirst',
        'ignorePerms': true,
        'maxConflicts': 0,
      });
      expect(f.order, 'newestFirst');
      expect(f.ignorePerms, isTrue);
      expect(f.maxConflicts, 0);
    });

    test('all six engine-verified order values parse', () {
      for (final v in const [
        'random',
        'alphabetic',
        'smallestFirst',
        'largestFirst',
        'oldestFirst',
        'newestFirst',
      ]) {
        expect(FolderConfig.fromJson({'order': v}).order, v);
      }
    });

    test('negative maxConflicts (unlimited) parses', () {
      expect(FolderConfig.fromJson(const {'maxConflicts': -1}).maxConflicts, -1);
    });

    test('toCreateJson carries the three advanced fields', () {
      final f = FolderConfig(
        id: 'x',
        label: 'X',
        path: '/data/x',
        type: 'sendreceive',
        paused: false,
        deviceIds: const [],
        order: 'largestFirst',
        ignorePerms: true,
        maxConflicts: 3,
      );
      final body = f.toCreateJson();
      expect(body['order'], 'largestFirst');
      expect(body['ignorePerms'], isTrue);
      expect(body['maxConflicts'], 3);
    });

    test('toPatchJson carries the three advanced fields', () {
      final f = FolderConfig(
        id: 'x',
        label: 'X',
        path: '/data/x',
        type: 'sendreceive',
        paused: false,
        deviceIds: const [],
        order: 'oldestFirst',
        ignorePerms: false,
        maxConflicts: 0,
      );
      final body = f.toPatchJson();
      expect(body['order'], 'oldestFirst');
      expect(body['ignorePerms'], isFalse);
      expect(body['maxConflicts'], 0);
    });

    test('create/patch bodies feed back through fromJson unchanged', () {
      const f = FolderConfig(
        id: 'x',
        label: 'X',
        path: '/data/x',
        type: 'sendreceive',
        paused: false,
        deviceIds: [],
        order: 'newestFirst',
        ignorePerms: true,
        maxConflicts: 0,
      );
      final back = FolderConfig.fromJson(f.toPatchJson());
      expect(back.order, f.order);
      expect(back.ignorePerms, f.ignorePerms);
      expect(back.maxConflicts, f.maxConflicts);
    });

    test('const defaults mirror a fresh engine folder', () {
      const f = FolderConfig(
        id: 'x',
        label: 'X',
        path: '/data/x',
        type: 'sendreceive',
        paused: false,
        deviceIds: [],
      );
      expect(f.order, 'random');
      expect(f.ignorePerms, isFalse);
      expect(f.maxConflicts, 10);
    });

    test('copyWith changes only the requested field', () {
      const f = FolderConfig(
        id: 'x',
        label: 'X',
        path: '/data/x',
        type: 'sendreceive',
        paused: false,
        deviceIds: [],
        order: 'newestFirst',
        maxConflicts: 0,
      );
      final p = f.copyWith(paused: true);
      expect(p.paused, isTrue);
      expect(p.id, f.id);
      expect(p.path, f.path);
      expect(p.order, 'newestFirst');
      expect(p.maxConflicts, 0);
    });
  });

  group('setAllFoldersPaused (v1.15.0 launcher shortcuts)', () {
    test('pauses only the unpaused folders and reports the full tally',
        () async {
      final client = _BulkClient()
        ..foldersValue = [
          _folder('a'),
          _folder('b', paused: true),
          _folder('c'),
        ];
      final engine = EngineController(
        bridge: _FakeBridge(),
        clientFactory:
            ({required guiAddress, required apiKey, pinnedCertSha256}) =>
                client,
      );
      await engine.bootstrap();
      await engine.refreshRestInfo();
      final config = SyncConfigController(engine: engine);
      await config.load();

      final result = await config.setAllFoldersPaused(true);
      expect(client.updatedIds, ['a', 'c'],
          reason: 'the already-paused folder needs no round-trip');
      expect(result.total, 3);
      expect(result.succeeded, 3);
      expect(result.isFullSuccess, isTrue);
      expect(result.error, isNull);

      engine.dispose();
      config.dispose();
    });

    test('resume is the mirror image', () async {
      final client = _BulkClient()
        ..foldersValue = [
          _folder('a', paused: true),
          _folder('b', paused: true),
        ];
      final engine = EngineController(
        bridge: _FakeBridge(),
        clientFactory:
            ({required guiAddress, required apiKey, pinnedCertSha256}) =>
                client,
      );
      await engine.bootstrap();
      await engine.refreshRestInfo();
      final config = SyncConfigController(engine: engine);
      await config.load();

      final result = await config.setAllFoldersPaused(false);
      expect(client.updatedIds, ['a', 'b']);
      expect(result.isFullSuccess, isTrue);

      engine.dispose();
      config.dispose();
    });

    test('a failing folder is reported honestly, others still pause',
        () async {
      final client = _BulkClient()
        ..foldersValue = [_folder('a'), _folder('b'), _folder('c')]
        ..failedIds.add('b');
      final engine = EngineController(
        bridge: _FakeBridge(),
        clientFactory:
            ({required guiAddress, required apiKey, pinnedCertSha256}) =>
                client,
      );
      await engine.bootstrap();
      await engine.refreshRestInfo();
      final config = SyncConfigController(engine: engine);
      await config.load();

      final result = await config.setAllFoldersPaused(true);
      expect(client.updatedIds, containsAll(['a', 'c']),
          reason: 'one failure must not short-circuit the rest');
      expect(result.total, 3);
      expect(result.succeeded, 2);
      expect(result.isFullSuccess, isFalse);
      expect(result.error, isNotNull);

      engine.dispose();
      config.dispose();
    });

    test('engine down: every folder fails with the honest reason', () async {
      final client = _BulkClient()
        ..foldersValue = [_folder('a'), _folder('b')]
        ..failAuth = true;
      final engine = EngineController(
        bridge: _FakeBridge(),
        clientFactory:
            ({required guiAddress, required apiKey, pinnedCertSha256}) =>
                client,
      );
      await engine.bootstrap();
      await engine.refreshRestInfo(); // version() fails -> never authenticated
      final config = SyncConfigController(engine: engine);
      // Realistic engine-down-mid-session state: the folder list is the
      // last engine-confirmed snapshot (load() can't refresh unauthenticated).
      config.folders = [_folder('a'), _folder('b')];

      final result = await config.setAllFoldersPaused(true);
      expect(client.updatedIds, isEmpty);
      expect(result.succeeded, 0);
      expect(result.total, 2);
      expect(result.isFullSuccess, isFalse);
      expect(result.error, isNotNull);

      engine.dispose();
      config.dispose();
    });
  });
}
