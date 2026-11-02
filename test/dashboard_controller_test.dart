/// DashboardController tests: polling aggregation, rate computation from
/// byte-total deltas (engine v2.1.6 ships no rate fields — verified), and
/// honest per-section error handling. Mocks live in tests only.
library;

import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:syncthing_flow/engine/dashboard_controller.dart';
import 'package:syncthing_flow/engine/engine_bridge.dart';
import 'package:syncthing_flow/engine/engine_controller.dart';
import 'package:syncthing_flow/engine/engine_state.dart';
import 'package:syncthing_flow/engine/rest_client.dart';
import 'package:syncthing_flow/engine/sync_models.dart';

class _FakeBridge extends EngineBridge {
  final _state = StreamController<EngineSnapshot>.broadcast();
  final _logs = StreamController<String>.broadcast();

  void emitState(EngineSnapshot snapshot) => _state.add(snapshot);

  @override
  Future<BootstrapInfo> bootstrap() async => const BootstrapInfo(
        configExists: true,
        configDir: '/data/user/0/org.syncthing.modern/files',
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
  Future<EngineSnapshot> getEngineState() async =>
      const EngineSnapshot(status: EngineStatus.active);

  @override
  Stream<EngineSnapshot> get stateStream => _state.stream;

  @override
  Stream<String> get logStream => _logs.stream;
}

/// Scriptable REST client: each endpoint returns queued values or throws.
class _ScriptedClient extends SyncthingRestClient {
  _ScriptedClient()
      : super(guiAddress: '127.0.0.1:8384', apiKey: 'k', pinnedCertSha256: null);

  List<ConnectionsSnapshot> connectionsValues = [];
  List<FolderStatus> folderStatusValues = [];
  List<List<EngineEvent>> eventValues = [];
  Object? connectionsError;
  Object? statusError;

  int connectionsCalls = 0;
  int folderStatusCalls = 0;
  int eventsCalls = 0;
  int systemStatusCalls = 0;
  int configFoldersCalls = 0;
  int configDevicesCalls = 0;

  @override
  Future<ConnectionsSnapshot> connections() async {
    connectionsCalls++;
    final error = connectionsError;
    if (error != null) throw error;
    if (connectionsValues.isEmpty) {
      throw const RestConnectionFailure('scripted client exhausted');
    }
    return connectionsValues.removeAt(0);
  }

  @override
  Future<FolderStatus> folderStatus(String folderId) async {
    folderStatusCalls++;
    if (folderStatusValues.isEmpty) {
      throw const RestConnectionFailure('scripted client exhausted');
    }
    return folderStatusValues.removeAt(0);
  }

  @override
  Future<List<EngineEvent>> events({int since = 0, int limit = 100, int timeoutSeconds = 2}) async {
    eventsCalls++;
    if (eventValues.isEmpty) return const [];
    return eventValues.removeAt(0);
  }

  @override
  Future<SystemStatus> systemStatus() async {
    systemStatusCalls++;
    final error = statusError;
    if (error != null) throw error;
    return const SystemStatus(myId: 'AAAAAAA-BBBBBBB-CCCCCCC-DDDDDDD-EEEEEEE-FFFFFFF-GGGGGGG-HHHHHHH', uptimeSeconds: 42);
  }

  @override
  Future<List<FolderConfig>> configFolders() async {
    configFoldersCalls++;
    return const [
      FolderConfig(
        id: 'vx',
        label: 'PairVerify',
        path: '/data1',
        type: 'sendreceive',
        paused: false,
        deviceIds: ['A', 'B'],
      ),
    ];
  }

  @override
  Future<List<DeviceConfig>> configDevices() async {
    configDevicesCalls++;
    return const [
      DeviceConfig(
        deviceId: 'AAAAAAA-BBBBBBB-CCCCCCC-DDDDDDD-EEEEEEE-FFFFFFF-GGGGGGG-HHHHHHH',
        name: 'self',
        addresses: ['dynamic'],
        paused: false,
      ),
      DeviceConfig(
        deviceId: 'BBBBBBB-CCCCCCC-DDDDDDD-EEEEEEE-FFFFFFF-GGGGGGG-HHHHHHH-AAAAAAA',
        name: 'peer',
        addresses: ['tcp://127.0.0.1:22001'],
        paused: false,
      ),
    ];
  }
}

void main() {
  Future<EngineController> buildEngine(_ScriptedClient client) async {
    final bridge = _FakeBridge();
    final controller = EngineController(
      bridge: bridge,
      clientFactory: ({required guiAddress, required apiKey, pinnedCertSha256}) {
        return client;
      },
    );
    await controller.bootstrap();
    return controller;
  }

  test('pollOnce aggregates folders, devices, status, and events', () async {
    final client = _ScriptedClient()
      ..connectionsValues = [
        ConnectionsSnapshot(
          connections: const {},
          totalInBytes: 100,
          totalOutBytes: 50,
        ),
      ]
      ..folderStatusValues = [
        const FolderStatus(
          state: 'idle',
          globalBytes: 39,
          localBytes: 39,
          needBytes: 0,
          globalFiles: 1,
          localFiles: 1,
          needFiles: 0,
          pullErrors: 0,
          errors: 0,
        ),
      ]
      ..eventValues = [
        [
          const EngineEvent(id: 1, type: 'DeviceConnected', time: 'x'),
        ],
      ];

    final engine = await buildEngine(client);
    final dashboard = DashboardController(engine: engine);
    await dashboard.pollOnce();

    final snapshot = dashboard.snapshot;
    expect(snapshot, isNotNull);
    expect(snapshot!.folderConfigs, hasLength(1));
    expect(snapshot.folderStatuses['vx']?.state, 'idle');
    expect(snapshot.deviceConfigs, hasLength(2));
    expect(snapshot.systemStatus?.uptimeSeconds, 42);
    expect(snapshot.recentEvents, hasLength(1));
    expect(snapshot.hasErrors, isFalse);
    // First sample: rates are null (no previous baseline) — no invented values.
    expect(snapshot.inRate, isNull);
    expect(snapshot.outRate, isNull);

    dashboard.dispose();
    engine.dispose();
  });

  test('rates are computed from byte-total deltas between polls', () async {
    final client = _ScriptedClient()
      ..connectionsValues = [
        ConnectionsSnapshot(
          connections: const {},
          totalInBytes: 1000,
          totalOutBytes: 500,
        ),
        ConnectionsSnapshot(
          connections: const {},
          totalInBytes: 4000,
          totalOutBytes: 2000,
        ),
      ]
      ..folderStatusValues = [
        const FolderStatus(
          state: 'idle',
          globalBytes: 0,
          localBytes: 0,
          needBytes: 0,
          globalFiles: 0,
          localFiles: 0,
          needFiles: 0,
          pullErrors: 0,
          errors: 0,
        ),
      ];

    final engine = await buildEngine(client);
    final dashboard = DashboardController(engine: engine);
    await dashboard.pollOnce();
    await Future<void>.delayed(const Duration(milliseconds: 100));
    await dashboard.pollOnce();

    final snapshot = dashboard.snapshot!;
    // ~3000 bytes in / ~1500 bytes out over ~0.1s; exact dt is scheduler
    // dependent — assert the direction and rough magnitude instead.
    expect(snapshot.inRate, greaterThan(1000));
    expect(snapshot.outRate, greaterThan(500));

    dashboard.dispose();
    engine.dispose();
  });

  test('a failing section keeps its last good data and surfaces the error',
      () async {
    final client = _ScriptedClient()
      ..connectionsValues = [
        ConnectionsSnapshot(
          connections: const {},
          totalInBytes: 100,
          totalOutBytes: 100,
        ),
      ]
      ..folderStatusValues = [
        const FolderStatus(
          state: 'idle',
          globalBytes: 39,
          localBytes: 39,
          needBytes: 0,
          globalFiles: 1,
          localFiles: 1,
          needFiles: 0,
          pullErrors: 0,
          errors: 0,
        ),
      ];

    final engine = await buildEngine(client);
    final dashboard = DashboardController(engine: engine);
    await dashboard.pollOnce();
    expect(dashboard.snapshot!.hasErrors, isFalse);

    // Next cycle: connections start failing.
    client.connectionsError = const RestTimeoutFailure();
    await dashboard.pollOnce();

    final snapshot = dashboard.snapshot!;
    expect(snapshot.connectionsError, isNotNull);
    expect(snapshot.hasErrors, isTrue);
    // Last good values retained — never blanked to fake success or zeroed.
    expect(snapshot.totalInBytes, 100);
    expect(snapshot.folderStatuses['vx']?.globalBytes, 39);

    dashboard.dispose();
    engine.dispose();
  });

  test('status read failure is isolated from the other sections', () async {
    final client = _ScriptedClient()
      ..connectionsValues = [
        ConnectionsSnapshot(
          connections: const {},
          totalInBytes: 0,
          totalOutBytes: 0,
        ),
      ]
      ..folderStatusValues = [
        const FolderStatus(
          state: 'idle',
          globalBytes: 0,
          localBytes: 0,
          needBytes: 0,
          globalFiles: 0,
          localFiles: 0,
          needFiles: 0,
          pullErrors: 0,
          errors: 0,
        ),
      ]
      ..statusError = const RestConnectionFailure('boom');

    final engine = await buildEngine(client);
    final dashboard = DashboardController(engine: engine);
    await dashboard.pollOnce();

    expect(dashboard.snapshot!.statusError, isNotNull);
    expect(dashboard.snapshot!.connectionsError, isNull);
    expect(dashboard.snapshot!.folderStatuses['vx'], isNotNull);

    dashboard.dispose();
    engine.dispose();
  });
}
