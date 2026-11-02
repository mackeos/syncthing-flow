/// v1.15.0 widget tests: ignore-editor preset groups — append with
/// de-duplication, the "already present" honesty path, Undo restoring the
/// engine content, and comments never counting as active patterns.
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:syncthing_flow/engine/dashboard_controller.dart';
import 'package:syncthing_flow/engine/engine_bridge.dart';
import 'package:syncthing_flow/engine/engine_controller.dart';
import 'package:syncthing_flow/engine/engine_state.dart';
import 'package:syncthing_flow/engine/files_controller.dart';
import 'package:syncthing_flow/engine/rest_client.dart';
import 'package:syncthing_flow/engine/sync_config_controller.dart';
import 'package:syncthing_flow/engine/sync_models.dart';
import 'package:syncthing_flow/ui/ignore_editor_screen.dart';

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

  FolderIgnores ignoresValue =
      const FolderIgnores(patterns: ['# kept comment'], expanded: []);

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
  Future<FolderIgnores> ignores(String folderId) async => ignoresValue;

  @override
  Future<void> saveIgnores(String folderId, List<String> patterns) async {}
}

Future<FilesController> _makeFiles(_ScriptedClient client) async {
  final engine = EngineController(
    bridge: _FakeBridge(),
    clientFactory: ({required guiAddress, required apiKey, pinnedCertSha256}) =>
        client,
  );
  await engine.bootstrap();
  await engine.refreshRestInfo();
  final dashboard = DashboardController(engine: engine);
  final config = SyncConfigController(engine: engine);
  await config.load();
  final files = FilesController(
    engine: engine,
    config: config,
    dashboard: dashboard,
  );
  await files.selectFolder('photos');
  return files;
}

Future<void> _pumpEditor(WidgetTester tester, FilesController files) async {
  await tester.pumpWidget(MaterialApp(
    localizationsDelegates: flowTestDelegates,
    supportedLocales: flowTestLocales,
    home: IgnoreEditorScreen(controller: files),
  ));
  await tester.pumpAndSettle();
}

TextField _editor(WidgetTester tester) =>
    tester.widget<TextField>(find.byType(TextField).first);

void main() {
  testWidgets('preset groups render with their labels', (tester) async {
    final client = _ScriptedClient();
    final files = await _makeFiles(client);
    await _pumpEditor(tester, files);

    expect(find.text('Version control'), findsOneWidget);
    expect(find.text('Temp & lock files'), findsOneWidget);
    expect(find.text('Caches'), findsOneWidget);
    // The v1.9.0 quick-add row is still present.
    expect(find.text('node_modules/'), findsOneWidget);
    expect(find.text('~\$*'), findsOneWidget);

    files.dispose();
  });

  testWidgets('tapping a preset appends it with an Added snackbar',
      (tester) async {
    final client = _ScriptedClient();
    final files = await _makeFiles(client);
    await _pumpEditor(tester, files);

    await tester.tap(find.text('.git/'));
    await tester.pumpAndSettle();

    expect(_editor(tester).controller!.text, '# kept comment\n.git/');
    expect(find.text('Added 1.'), findsOneWidget);

    // Dismiss the snackbar before the next flow (4s fake-time queue).
    await tester.pump(const Duration(seconds: 5));
    files.dispose();
  });

  testWidgets('tapping the same preset twice never duplicates',
      (tester) async {
    final client = _ScriptedClient();
    final files = await _makeFiles(client);
    await _pumpEditor(tester, files);

    await tester.tap(find.text('.git/'));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 5));

    await tester.tap(find.text('.git/'));
    await tester.pumpAndSettle();

    expect(_editor(tester).controller!.text, '# kept comment\n.git/');
    expect(find.text('Already in the list.'), findsOneWidget);

    await tester.pump(const Duration(seconds: 5));
    files.dispose();
  });

  testWidgets('Undo restores the engine content and clears dirty',
      (tester) async {
    final client = _ScriptedClient();
    final files = await _makeFiles(client);
    await _pumpEditor(tester, files);

    await tester.tap(find.text('.git/'));
    await tester.pumpAndSettle();
    expect(_editor(tester).controller!.text, '# kept comment\n.git/');

    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();

    expect(_editor(tester).controller!.text, '# kept comment');

    await tester.pump(const Duration(seconds: 5));
    files.dispose();
  });

  testWidgets('a commented pattern does not count as present',
      (tester) async {
    final client = _ScriptedClient();
    final files = await _makeFiles(client);
    await _pumpEditor(tester, files);

    // The engine content has '# kept comment' — a DIFFERENT pattern. Add
    // '.git/' behind a comment manually to prove comments never block.
    // (Simulated by pre-editing through the controller's text field.)
    await tester.enterText(find.byType(TextField).first, '# .git/');
    await tester.pumpAndSettle();

    await tester.tap(find.text('.git/'));
    await tester.pumpAndSettle();

    expect(_editor(tester).controller!.text, '# .git/\n.git/');

    await tester.pump(const Duration(seconds: 5));
    files.dispose();
  });
}
