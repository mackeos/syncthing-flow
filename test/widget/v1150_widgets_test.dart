/// v1.15.0 widget tests: the folder form's Advanced section (pull order,
/// ignore permissions, max conflicts) rides its values into the create
/// payload, and a fresh form mirrors the verified engine defaults.
///
/// Harness copied from v1140_widgets_test.dart (m5 pattern: one scripted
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

  FolderConfig? createdViaForm;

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

  @override
  Future<void> createFolder(FolderConfig folder) async =>
      createdViaForm = folder;

  @override
  Future<void> updateFolder(String id, Map<String, Object?> patch) async {}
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

void main() {
  testWidgets('fresh form shows the verified engine defaults',
      (tester) async {
    final client = _ScriptedClient();
    final (engine, config) = await _makeControllers(client);
    await tester.pumpWidget(MaterialApp(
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
              ),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    ));
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    await _scrollSheetUntilVisible(tester, find.text('Advanced'));
    expect(find.text('Advanced'), findsOneWidget);
    // v1.16.0 (A1): the section is collapsed under the tile now — expand
    // before asserting on its fields.
    await tester.tap(find.text('Advanced'));
    await tester.pumpAndSettle();
    // Pull order dropdown preselects Random (default).
    expect(find.text('Random (default)'), findsOneWidget);
    // Max conflicts field prefills the engine default 10 (NOT 0).
    await _scrollSheetUntilVisible(
        tester, find.widgetWithText(TextField, 'Max conflict copies'));
    final field = tester.widget<TextField>(
        find.widgetWithText(TextField, 'Max conflict copies'));
    expect(field.controller!.text, '10');
    // Ignore permissions defaults to off.
    expect(find.text('Ignore permissions'), findsOneWidget);

    engine.dispose();
    config.dispose();
  });

  testWidgets('advanced options ride into createFolder', (tester) async {
    final client = _ScriptedClient();
    final (engine, config) = await _makeControllers(client);

    await tester.pumpWidget(MaterialApp(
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
              ),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    ));
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    // v1.16.0 (A1): expand the Advanced tile before interacting with its
    // fields.
    await _scrollSheetUntilVisible(tester, find.text('Advanced'));
    await tester.tap(find.text('Advanced'));
    await tester.pumpAndSettle();

    // _submit refuses an empty location first — fill the path field.
    await _scrollSheetUntilVisible(
        tester, find.widgetWithText(TextField, 'Location on this device'));
    await tester.enterText(
        find.widgetWithText(TextField, 'Location on this device'),
        '/data/new');
    await tester.pumpAndSettle();

    // Pull order: open the dropdown, pick Newest first.
    await _scrollSheetUntilVisible(tester, find.text('Random (default)'));
    await tester.tap(find.text('Random (default)').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Newest first').last);
    await tester.pumpAndSettle();

    // Ignore permissions on.
    await _scrollSheetUntilVisible(tester, find.text('Ignore permissions'));
    await tester.tap(find.text('Ignore permissions'));
    await tester.pumpAndSettle();

    // Max conflicts: 0 disables conflict copies.
    await _scrollSheetUntilVisible(
        tester, find.widgetWithText(TextField, 'Max conflict copies'));
    await tester.enterText(
        find.widgetWithText(TextField, 'Max conflict copies'), '0');
    await tester.pumpAndSettle();

    await _scrollSheetUntilVisible(
        tester, find.widgetWithText(FilledButton, 'Create folder'));
    await tester.tap(find.widgetWithText(FilledButton, 'Create folder'));
    await tester.pumpAndSettle();

    expect(client.createdViaForm, isNotNull);
    expect(client.createdViaForm!.order, 'newestFirst');
    expect(client.createdViaForm!.ignorePerms, isTrue);
    expect(client.createdViaForm!.maxConflicts, 0);

    engine.dispose();
    config.dispose();
  });

  testWidgets('invalid max conflicts blocks submit with inline error',
      (tester) async {
    final client = _ScriptedClient();
    final (engine, config) = await _makeControllers(client);

    await tester.pumpWidget(MaterialApp(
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
              ),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    ));
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    // v1.16.0 (A1): expand the Advanced tile first — the max-conflicts
    // field lives inside it now.
    await _scrollSheetUntilVisible(tester, find.text('Advanced'));
    await tester.tap(find.text('Advanced'));
    await tester.pumpAndSettle();

    await _scrollSheetUntilVisible(
        tester, find.widgetWithText(TextField, 'Location on this device'));
    await tester.enterText(
        find.widgetWithText(TextField, 'Location on this device'),
        '/data/new');
    await tester.pumpAndSettle();

    await _scrollSheetUntilVisible(
        tester, find.widgetWithText(TextField, 'Max conflict copies'));
    await tester.enterText(
        find.widgetWithText(TextField, 'Max conflict copies'), '-2');
    await tester.pumpAndSettle();

    await _scrollSheetUntilVisible(
        tester, find.widgetWithText(FilledButton, 'Create folder'));
    await tester.tap(find.widgetWithText(FilledButton, 'Create folder'));
    await tester.pumpAndSettle();

    // Submit was blocked: nothing reached the client, the inline error shows.
    expect(client.createdViaForm, isNull);
    expect(find.text('Enter a whole number of -1 or more'), findsOneWidget);

    engine.dispose();
    config.dispose();
  });
}
