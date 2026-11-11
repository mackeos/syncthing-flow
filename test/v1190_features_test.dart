/// v1.19.0 feature tests — device-reported regression + gap-analysis items:
///
///  * THE ENGINE-FORGOTTEN BUG: backgrounding with the app lock enabled used
///    to unmount the navigator; the unlock remount re-bootstrapped against
///    an already-running engine and missed the REST handshake, so the app
///    showed a running engine as stopped with empty Devices/Folders. The
///    bootstrap state pull must drive the same handshake a stream
///    transition does (engine_controller fix).
///  * F1 (FEATURE-GAP-ANALYSIS.md §2): pause/resume rebuilt a bare
///    DeviceConfig and wiped caps/allowedNetworks/untrusted through the
///    always-complete PATCH body. copyWith is the only sanctioned pause
///    path and must carry every field.
///  * Gap-analysis §4 items 1-2: DeviceConfig round-trips the engine v2
///    allowedNetworks + untrusted fields.
library;

import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:syncthing_flow/engine/engine_bridge.dart';
import 'package:syncthing_flow/engine/engine_controller.dart';
import 'package:syncthing_flow/engine/engine_state.dart';
import 'package:syncthing_flow/engine/rest_client.dart';
import 'package:syncthing_flow/engine/sync_config_controller.dart';
import 'package:syncthing_flow/engine/sync_models.dart';

class _FakeBridge extends EngineBridge {
  _FakeBridge(this.state);

  final EngineSnapshot state;
  final stateCtrl = StreamController<EngineSnapshot>.broadcast();
  final logCtrl = StreamController<String>.broadcast();

  @override
  Future<BootstrapInfo> bootstrap() async => const BootstrapInfo(
        configExists: true,
        configDir: '/data/data/com.mackeos.syncflow/files',
        binaryPath: '/native/lib/libsyncthing.so',
        abi: 'arm64-v8a',
      );

  @override
  Future<bool> ensureConfig() async => true;

  @override
  Future<GuiConfigInfo> getConfigInfo() async =>
      const GuiConfigInfo(guiAddress: '127.0.0.1:8384', apiKey: 'test-key');

  @override
  Future<String?> getCertFingerprint() async => 'a' * 64;

  @override
  Future<EngineSnapshot> getEngineState() async => state;

  @override
  Stream<EngineSnapshot> get stateStream => stateCtrl.stream;

  @override
  Stream<String> get logStream => logCtrl.stream;
}

class _ScriptedClient extends SyncthingRestClient {
  _ScriptedClient()
      : super(
            guiAddress: '127.0.0.1:8384',
            apiKey: 'k',
            pinnedCertSha256: null);

  @override
  Future<bool> health() async => true;

  @override
  Future<EngineVersionInfo> version() async => const EngineVersionInfo(
        version: 'v2.1.7',
        codename: 'Hafnium Hornet',
        os: 'android',
        arch: 'arm64',
        longVersion: 'test',
      );

  @override
  Future<String> localDeviceId() async =>
      'H7SZUW3-EPKBLPI-KQRFGWP-XYZJKLW-4KAOQCO-33J2AHN-Y4LPZPA-CAIL7QB';

  @override
  Future<List<FolderConfig>> configFolders() async => const [];

  @override
  Future<List<DeviceConfig>> configDevices() async => const [];
}

EngineController _engine(_FakeBridge bridge) {
  return EngineController(
    bridge: bridge,
    clientFactory: ({required guiAddress, required apiKey,
        pinnedCertSha256}) =>
        _ScriptedClient(),
  );
}

void main() {
  group('v1.19.0 — already-running engine at bootstrap (the lock-unlock '
      'regression)', () {
    test('bootstrap pulls ACTIVE and completes the REST handshake — the '
        'dashboard/config gates open without any stream event', () async {
      final engine = _engine(
          _FakeBridge(const EngineSnapshot(status: EngineStatus.active)));
      addTearDown(engine.dispose);

      await engine.bootstrap();

      expect(engine.engineState.status, EngineStatus.active);
      expect(engine.restAuthState, RestAuthState.authenticated,
          reason: 'the state-channel pull must drive the same '
              'refreshRestInfo() handshake the stream path drives — '
              'without it the remounted controllers never load');
      expect(engine.version?.version, 'v2.1.7');
      expect(engine.localDeviceId, isNotEmpty);
      expect(engine.restClient, isNotNull);
    });

    test('an already-running engine also satisfies the config controller '
        'gates (folders load without a becameRunning event)', () async {
      final engine = _engine(
          _FakeBridge(const EngineSnapshot(status: EngineStatus.active)));
      addTearDown(engine.dispose);
      await engine.bootstrap();

      final config = SyncConfigController(engine: engine);
      addTearDown(config.dispose);
      await config.load();

      expect(config.loadError, isNull);
      expect(config.folders, isEmpty);
      expect(config.devices, isEmpty);
      expect(config.localDeviceId, isNotEmpty,
          reason: 'the controller reads the engine-authenticated identity');
    });

    test('bootstrap with a stopped engine stays honest — no handshake, '
        'auth state remains notChecked', () async {
      final engine = _engine(
          _FakeBridge(const EngineSnapshot(status: EngineStatus.disabled)));
      addTearDown(engine.dispose);

      await engine.bootstrap();

      expect(engine.engineState.status, EngineStatus.disabled);
      expect(engine.restAuthState, RestAuthState.notChecked,
          reason: 'no REST read may fire for a stopped engine');
    });
  });

  group('v1.19.0 — DeviceConfig.copyWith (pause paths, F1)', () {
    const caps = DeviceConfig(
      deviceId: 'H7SZUW3-EPKBLPI-KQRFGWP-XYZJKLW-4KAOQCO-33J2AHN-Y4LPZPA-CAIL7QB',
      name: 'phone',
      addresses: ['dynamic'],
      paused: false,
      compression: 'all',
      introducer: true,
      autoAcceptFolders: true,
      maxSendKbps: 2048,
      maxRecvKbps: 1024,
      allowedNetworks: ['192.168.0.0/16'],
      untrusted: true,
    );

    test('pause carries EVERY configured field through the PATCH body', () {
      final paused = caps.copyWith(paused: true);
      final body = paused.toPatchJson();

      expect(paused.paused, isTrue);
      expect(body['maxSendKbps'], 2048,
          reason: 'F1: the bare-constructor pause reset caps to 0');
      expect(body['maxRecvKbps'], 1024);
      expect(body['allowedNetworks'], ['192.168.0.0/16']);
      expect(body['untrusted'], isTrue);
      expect(body['compression'], 'all');
      expect(body['introducer'], isTrue);
      expect(body['autoAcceptFolders'], isTrue);
      expect(body['addresses'], ['dynamic']);
    });

    test('resume carries them back out', () {
      final resumed = caps.copyWith(paused: true).copyWith(paused: false);
      expect(resumed.paused, isFalse);
      expect(resumed.maxSendKbps, 2048);
      expect(resumed.maxRecvKbps, 1024);
      expect(resumed.allowedNetworks, ['192.168.0.0/16']);
      expect(resumed.untrusted, isTrue);
    });
  });

  group('v1.19.0 — DeviceConfig allowedNetworks + untrusted round-trips', () {
    test('fromJson reads the engine v2 fields (missing = defaults)', () {
      final plain = DeviceConfig.fromJson(const {
        'deviceID': 'H7SZUW3-EPKBLPI-KQRFGWP-XYZJKLW-4KAOQCO-33J2AHN-Y4LPZPA-CAIL7QB',
        'name': 'desktop',
        'addresses': ['dynamic'],
        'paused': false,
      });
      expect(plain.allowedNetworks, isEmpty);
      expect(plain.untrusted, isFalse);

      final full = DeviceConfig.fromJson(const {
        'deviceID': 'H7SZUW3-EPKBLPI-KQRFGWP-XYZJKLW-4KAOQCO-33J2AHN-Y4LPZPA-CAIL7QB',
        'name': 'desktop',
        'addresses': ['dynamic'],
        'paused': false,
        'allowedNetworks': ['192.168.0.0/16', '10.0.0.0/8'],
        'untrusted': true,
      });
      expect(full.allowedNetworks, ['192.168.0.0/16', '10.0.0.0/8']);
      expect(full.untrusted, isTrue);
    });

    test('create + patch bodies include the new fields', () {
      const device = DeviceConfig(
        deviceId: 'H7SZUW3-EPKBLPI-KQRFGWP-XYZJKLW-4KAOQCO-33J2AHN-Y4LPZPA-CAIL7QB',
        name: 'n',
        addresses: ['dynamic'],
        paused: false,
        allowedNetworks: ['192.168.0.0/16'],
        untrusted: true,
      );
      expect(device.toCreateJson()['allowedNetworks'], ['192.168.0.0/16']);
      expect(device.toCreateJson()['untrusted'], isTrue);
      expect(device.toPatchJson()['allowedNetworks'], ['192.168.0.0/16']);
      expect(device.toPatchJson()['untrusted'], isTrue);
    });

    test('defaults serialize to the engine defaults (empty list / false)',
        () {
      const device = DeviceConfig(
        deviceId: 'H7SZUW3-EPKBLPI-KQRFGWP-XYZJKLW-4KAOQCO-33J2AHN-Y4LPZPA-CAIL7QB',
        name: 'n',
        addresses: ['dynamic'],
        paused: false,
      );
      expect(device.toCreateJson()['allowedNetworks'], isEmpty);
      expect(device.toCreateJson()['untrusted'], isFalse);
    });
  });
}
