/// Regression tests for the v1.5.x self-device defect: the LOCAL device
/// appeared as a "known device" and as a permanently disconnected node in
/// the living mark. Self must be the hub — never a bead, never a removable
/// row. Mocks live in tests only.
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'flow_l10n_test_support.dart';
import 'package:syncthing_flow/engine/engine_bridge.dart';
import 'package:syncthing_flow/engine/engine_controller.dart';
import 'package:syncthing_flow/engine/dashboard_controller.dart';
import 'package:syncthing_flow/engine/engine_state.dart';
import 'package:syncthing_flow/engine/sync_config_controller.dart';
import 'package:syncthing_flow/engine/sync_models.dart';
import 'package:syncthing_flow/storage/storage_bridge.dart';
import 'package:syncthing_flow/ui/devices_screen.dart';
import 'package:syncthing_flow/ui/ring_binding.dart';
import 'package:syncthing_flow/ui/ring_model.dart';

class _FakeBridge extends EngineBridge {
  final stateCtrl = StreamController<EngineSnapshot>.broadcast();
  final logCtrl = StreamController<String>.broadcast();

  @override
  Future<BootstrapInfo> bootstrap() async => const BootstrapInfo(
        configExists: true,
        configDir: '/data/data/org.syncthing.modern/files',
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
  Stream<EngineSnapshot> get stateStream => stateCtrl.stream;

  @override
  Stream<String> get logStream => logCtrl.stream;
}

class _FakeStorage extends StorageBridge {
  @override
  Future<PickedFolder?> pickFolder() async => null;

  @override
  Future<bool> hasStorageAccess() async => false;

  @override
  Future<StorageAccessRequestResult> requestStorageAccess() async =>
      const StorageAccessRequestResult(granted: true);

  @override
  Future<String> appStorageDir() async => '/data';

  @override
  Future<bool> pathExists(String path) async => false;

  @override
  Future<void> shareText(String text) async {}
}

const _selfId = 'AAAAAAA-BBBBBBB-CCCCCCC-DDDDDDD-EEEEEEE-FFFFFFF-GGGGGGG-HHHHHHH';
const _remoteId = 'BBBBBBB-CCCCCCC-DDDDDDD-EEEEEEE-FFFFFFF-GGGGGGG-HHHHHHH-AAAAAAA';

void main() {
  test('living mark excludes the local device (self is the hub, not a bead)',
      () {
    final engine = EngineController(bridge: _FakeBridge());
    engine.engineState = const EngineSnapshot(status: EngineStatus.active);
    engine.localDeviceId = _selfId;

    final dashboard = DashboardController(engine: engine)
      ..snapshot = DashboardSnapshot(
        updatedAt: DateTime.now(),
        deviceConfigs: const [
          DeviceConfig(
            deviceId: _selfId,
            name: 'This phone',
            addresses: ['dynamic'],
            paused: false,
          ),
          DeviceConfig(
            deviceId: _remoteId,
            name: 'Laptop',
            addresses: ['dynamic'],
            paused: false,
          ),
        ],
        deviceConnections: const {
          _remoteId: DeviceConnection(
            connected: true,
            inBytesTotal: 0,
            outBytesTotal: 0,
          ),
        },
      );

    final model = RingModel();
    final binding = RingBinding(
      engine: engine,
      dashboard: dashboard,
      model: model,
    );

    expect(
      model.nodes.map((n) => n.id),
      [_remoteId],
      reason: 'the local device must never ride the rail; the v1.5.x bug '
          'showed self as a permanently disconnected bead',
    );
    expect(model.nodes.single.status, RingNodeStatus.idle);

    binding.dispose();
    dashboard.dispose();
    engine.dispose();
  });

  testWidgets('DevicesScreen never lists the local device under '
      '"Known devices"', (tester) async {
    final engine = EngineController(bridge: _FakeBridge());
    await engine.bootstrap();
    engine.localDeviceId = _selfId;

    final config = SyncConfigController(engine: engine)
      ..devices = const [
        DeviceConfig(
          deviceId: _selfId,
          name: 'This phone',
          addresses: ['dynamic'],
          paused: false,
        ),
        DeviceConfig(
          deviceId: _remoteId,
          name: 'Laptop',
          addresses: ['dynamic'],
          paused: false,
        ),
      ];

    await tester.pumpWidget(MaterialApp(
      // v1.10.0 (WS2): screens read AppLocalizations — install the
      // same delegate set the production app uses.
      localizationsDelegates: flowTestDelegates,
      supportedLocales: flowTestLocales,
      
      home: DevicesScreen(
        config: config,
        storage: _FakeStorage(),
        engineActive: true,
        restReady: true,
      ),
    ));
    await tester.pumpAndSettle();

    // The remote device is a removable known device…
    expect(find.text('Laptop'), findsOneWidget);
    expect(find.byTooltip('Remove device'), findsOneWidget);
    // …while self only exists as the "This device" card (no remove button).
    expect(find.text('This phone'), findsNothing);
    expect(find.text('Known devices'), findsOneWidget);
    expect(find.text('1'), findsOneWidget);

    config.dispose();
    engine.dispose();
  });
}
