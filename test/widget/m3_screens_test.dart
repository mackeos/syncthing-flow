/// Widget tests for the M3 management screens. Contract: the screens render
/// real controller state only — empty/error states are explicit, and
/// management actions are disabled while the engine is not active.
/// Mocks live in tests only.
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import '../flow_l10n_test_support.dart';
import 'package:syncthing_flow/engine/engine_bridge.dart';
import 'package:syncthing_flow/engine/engine_controller.dart';
import 'package:syncthing_flow/engine/dashboard_controller.dart';
import 'package:syncthing_flow/engine/engine_state.dart';
import 'package:syncthing_flow/engine/files_controller.dart';
import 'package:syncthing_flow/engine/sync_config_controller.dart';
import 'package:syncthing_flow/engine/sync_models.dart';
import 'package:syncthing_flow/storage/storage_bridge.dart';
import 'package:syncthing_flow/ui/devices_screen.dart';
import 'package:syncthing_flow/ui/folders_screen.dart';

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
  Future<String?> getCertFingerprint() async =>
      'b41a21504ce333dafff2e50db554d90db4703a1926655e5e7df445638ab539d1';

  @override
  Future<EngineSnapshot> getEngineState() async =>
      const EngineSnapshot(status: EngineStatus.active);

  @override
  Stream<EngineSnapshot> get stateStream => stateCtrl.stream;

  @override
  Stream<String> get logStream => logCtrl.stream;
}

/// Storage bridge double: pickFolder fails honestly, the rest report the
/// states the tests arrange.
class _FakeStorage extends StorageBridge {
  @override
  Future<PickedFolder?> pickFolder() async => null;

  @override
  Future<bool> hasStorageAccess() async => false;

  @override
  Future<StorageAccessRequestResult> requestStorageAccess() async =>
      const StorageAccessRequestResult(granted: true);

  @override
  Future<String> appStorageDir() async =>
      '/storage/emulated/0/Android/data/org.syncthing.modern/files';

  @override
  Future<bool> pathExists(String path) async => false;

  @override
  Future<void> shareText(String text) async {}
}

Future<EngineController> _readyEngine() async {
  final controller = EngineController(bridge: _FakeBridge());
  await controller.bootstrap();
  return controller;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('FoldersScreen shows the empty state and a disabled hint '
      'when the engine is not active', (tester) async {
    final engine = await _readyEngine();
    final dashboard = DashboardController(engine: engine);
    final config = SyncConfigController(engine: engine);
    final files = FilesController(
      engine: engine,
      config: config,
      dashboard: dashboard,
    );
    await tester.pumpWidget(
      MaterialApp(
      // v1.10.0 (WS2): screens read AppLocalizations — install the
      // same delegate set the production app uses.
      localizationsDelegates: flowTestDelegates,
      supportedLocales: flowTestLocales,
      
        home: FoldersScreen(
          config: config,
          storage: _FakeStorage(),
          filesController: files,
          engineActive: false,
          restReady: false,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('No folders yet'), findsOneWidget);
    // v1.9.0 empty-state copy: the engine-inactive detail line under the
    // watermark (the old "Start the engine to manage folders." was replaced).
    expect(find.text('The engine is not managing folders yet — start it first.'),
        findsOneWidget);
    files.dispose();
    dashboard.dispose();
    config.dispose();
  });

  testWidgets('FoldersScreen lists configured folders from the controller',
      (tester) async {
    final engine = await _readyEngine();
    final dashboard = DashboardController(engine: engine);
    final config = SyncConfigController(engine: engine);
    final files = FilesController(
      engine: engine,
      config: config,
      dashboard: dashboard,
    );
    config.folders = const [
      FolderConfig(
        id: 'photos',
        label: 'Photos',
        path: '/storage/emulated/0/Photos',
        type: 'sendonly',
        paused: false,
        deviceIds: ['self-id'],
      ),
    ];
    engine.localDeviceId = 'self-id';
    await tester.pumpWidget(
      MaterialApp(
      // v1.10.0 (WS2): screens read AppLocalizations — install the
      // same delegate set the production app uses.
      localizationsDelegates: flowTestDelegates,
      supportedLocales: flowTestLocales,
      
        home: FoldersScreen(
          config: config,
          storage: _FakeStorage(),
          filesController: files,
          engineActive: true,
          restReady: true,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Photos'), findsOneWidget);
    expect(find.text('/storage/emulated/0/Photos'), findsOneWidget);
    expect(find.textContaining('send only'), findsOneWidget);
    expect(find.textContaining('not shared'), findsOneWidget);
    // The explicit edit action lives on the card (M5: tap opens detail).
    expect(find.byTooltip('Edit folder'), findsOneWidget);
    files.dispose();
    dashboard.dispose();
    config.dispose();
  });

  testWidgets('DevicesScreen shows the local device card and empty list',
      (tester) async {
    final engine = await _readyEngine();
    final config = SyncConfigController(engine: engine);
    engine.localDeviceId =
        'OLVUU3C-DS3MULC-A3VFNTF-YFNP5WB-BSQOO7V-D7ZBXMY-CSGQS3O-6BYU4A7';
    await tester.pumpWidget(
      MaterialApp(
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
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('This device'), findsOneWidget);
    expect(
      find.text('OLVUU3C-DS3MULC-A3VFNTF-YFNP5WB-BSQOO7V-D7ZBXMY-CSGQS3O-6BYU4A7'),
      findsOneWidget,
    );
    expect(find.text('Copy'), findsOneWidget);
    expect(find.text('Show QR'), findsOneWidget);
    expect(find.textContaining('No other devices yet'), findsOneWidget);
    config.dispose();
  });

  testWidgets('DevicesScreen renders an incoming pairing request card',
      (tester) async {
    final engine = await _readyEngine();
    final config = SyncConfigController(engine: engine);
    config.pendingDevices = const [
      PendingDevice(
        deviceId:
            'AEDMDFP-XCEKJ3R-GZDCXZX-EBECPU2-X5XAXMP-4X2QGDV-OOQGOSU-R6ZZDQQ',
        time: '2026-10-13T03:08:12Z',
        name: 'Laptop',
        address: '192.168.1.5:22000',
      ),
    ];
    await tester.pumpWidget(
      MaterialApp(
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
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Incoming pairing requests'), findsOneWidget);
    expect(find.textContaining('Laptop'), findsOneWidget);
    expect(find.text('From 192.168.1.5:22000'), findsOneWidget);
    expect(find.text('Accept'), findsOneWidget);
    expect(find.text('Ignore'), findsOneWidget);
    config.dispose();
  });
}
