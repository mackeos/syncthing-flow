/// v1.16.0 widget tests: the collapsed Advanced tile (A1), the two-tier
/// licenses screen (A4), and the folder form sheet respecting the status
/// bar inset (A2).
///
/// Harness copied from v1150_widgets_test.dart (m5 pattern: one scripted
/// REST client injected through EngineController.clientFactory).
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:syncthing_flow/engine/engine_bridge.dart';
import 'package:syncthing_flow/engine/engine_controller.dart';
import 'package:syncthing_flow/engine/engine_state.dart';
import 'package:syncthing_flow/engine/rest_client.dart';
import 'package:syncthing_flow/engine/sync_config_controller.dart';
import 'package:syncthing_flow/engine/sync_models.dart';
import 'package:syncthing_flow/storage/storage_bridge.dart';
import 'package:syncthing_flow/ui/folders_screen.dart';
import 'package:syncthing_flow/ui/licenses_screen.dart';

import '../flow_l10n_test_support.dart';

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
      const EngineSnapshot(status: EngineStatus.disabled);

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

Future<void> _scrollSheetUntilVisible(
  WidgetTester tester,
  Finder target,
) async {
  for (var i = 0; i < 10; i++) {
    final rect = tester.getRect(target);
    if (rect.top >= 0 && rect.bottom <= 600) return;
    await tester.drag(find.byType(SingleChildScrollView).last,
        const Offset(0, -160));
    await tester.pumpAndSettle();
  }
}

Future<(EngineController, SyncConfigController)> _makeControllers(
    _ScriptedClient client) async {
  final engine = EngineController(
    bridge: _FakeBridge(),
    clientFactory: ({required guiAddress, required apiKey, pinnedCertSha256}) =>
        client,
  );
  await engine.bootstrap();
  await engine.refreshRestInfo(); // authenticated (m5 harness pattern)
  final config = SyncConfigController(engine: engine);
  await config.load();
  return (engine, config);
}

Widget _openFormHarness(
  EngineController engine,
  SyncConfigController config, {
  FolderConfig? existing,
}) {
  return MaterialApp(
    localizationsDelegates: flowTestDelegates,
    supportedLocales: flowTestLocales,
    home: Scaffold(
      body: Builder(
        builder: (context) => Center(
          child: FilledButton(
            onPressed: () => showFolderForm(
              context,
              config: config,
              storage: StorageBridge(),
              existing: existing,
            ),
            child: const Text('open'),
          ),
        ),
      ),
    ),
  );
}

void main() {
  testWidgets('A1: Advanced tile is collapsed on a fresh form', (tester) async {
    final client = _ScriptedClient();
    final (engine, config) = await _makeControllers(client);
    await tester.pumpWidget(_openFormHarness(engine, config));
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    await _scrollSheetUntilVisible(tester, find.text('Advanced'));
    // Collapsed: the pull-order dropdown is NOT painted yet.
    expect(find.text('Random (default)'), findsNothing);
    // v1.17.0: the summary line is ALWAYS painted (defaults
    // stay visible too), so the fresh form shows the default conflicts
    // value inside the collapsed tile's subtitle.
    expect(find.textContaining('Max conflicts (10)'), findsOneWidget);

    await tester.tap(find.text('Advanced'));
    await tester.pumpAndSettle();
    expect(find.text('Random (default)'), findsOneWidget);

    engine.dispose();
    config.dispose();
  });

  testWidgets('A1: dirty edit opens pre-expanded with a summary',
      (tester) async {
    final client = _ScriptedClient();
    final (engine, config) = await _makeControllers(client);
    const existing = FolderConfig(
      id: 'existing',
      label: 'Docs',
      path: '/data/docs',
      type: 'sendreceive',
      paused: false,
      deviceIds: <String>[],
      order: 'newestFirst',
      maxConflicts: 0,
    );
    await tester.pumpWidget(_openFormHarness(engine, config, existing: existing));
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    // Pre-expanded: the dropdown's selected value paints WITHOUT a tap.
    await _scrollSheetUntilVisible(tester, find.text('Newest first').last);
    expect(find.text('Newest first'), findsWidgets);
    // The collapsed-state summary lists the value (v1.17.0 wording:
    // "Max conflicts (0)" — the parenthetical format).
    expect(find.textContaining('Max conflicts (0)'), findsOneWidget);

    engine.dispose();
    config.dispose();
  });

  testWidgets('A4: licenses screen shows Core cards and Libraries tier',
      (tester) async {
    await tester.pumpWidget(MaterialApp(
      localizationsDelegates: flowTestDelegates,
      supportedLocales: flowTestLocales,
      home: const LicensesScreen(textOverrides: {
        kSyncthingLicenseAsset: 'MPL 2.0 full text here.',
        kFlutterLicenseAsset: 'Flutter BSD text here.',
        kGoLicenseAsset: 'Go BSD text here.',
      }),
    ));
    await tester.pumpAndSettle();

    expect(find.text('Core'), findsOneWidget);
    expect(find.text('Syncthing v2.1.7'), findsOneWidget);
    expect(find.text('MPL-2.0'), findsOneWidget);
    expect(find.text('Flutter'), findsOneWidget);
    expect(find.text('Go (go1.27.1)'), findsOneWidget);

    // v1.17.0 moved the stock license page's identity header onto this
    // page), so the Libraries tier now sits below the
    // 800x600 test fold — a short scroll brings it in; the sliver's
    // cache extent keeps the Core assertions above alive.
    await tester.scrollUntilVisible(find.text('Libraries'), 120,
        scrollable: find.byType(Scrollable).first);
    await tester.pumpAndSettle();

    expect(find.text('Libraries'), findsOneWidget);
    expect(find.text('View all library licenses'), findsOneWidget);

    // Expanding the engine card renders the full text from the override.
    await tester.tap(find.text('View license').first);
    await tester.pumpAndSettle();
    expect(find.text('MPL 2.0 full text here.'), findsOneWidget);
  });

  testWidgets('A2: folder form sheet stays below the status-bar inset',
      (tester) async {
    final client = _ScriptedClient();
    final (engine, config) = await _makeControllers(client);
    tester.view.devicePixelRatio = 1.0; // keep the inset in logical px
    tester.view.padding = FakeViewPadding(top: 40);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(_openFormHarness(engine, config));
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    // The form title must paint at or below the simulated 40px inset —
    // i.e. never under the status bar (regression from v1.15.0).
    expect(
      tester.getTopLeft(find.text('Add folder')).dy,
      greaterThanOrEqualTo(40),
    );

    engine.dispose();
    config.dispose();
  });
}
