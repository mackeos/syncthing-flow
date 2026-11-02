/// Widget tests for the M5 folder-detail screen (the Files TAB was removed
/// in the M5 UX restructure). Contract: the screen renders real controller state
/// only — empty/error states are explicit and honest (an empty listing is
/// "the engine reports no entries", never "folder is empty"), tapping a file
/// opens the per-file detail, and the destructive sync operations require
/// explicit confirmation. Mocks live in tests only.
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import '../flow_l10n_test_support.dart';
import 'package:syncthing_flow/engine/dashboard_controller.dart';
import 'package:syncthing_flow/engine/engine_bridge.dart';
import 'package:syncthing_flow/engine/engine_controller.dart';
import 'package:syncthing_flow/engine/engine_state.dart';
import 'package:syncthing_flow/engine/files_controller.dart';
import 'package:syncthing_flow/engine/rest_client.dart';
import 'package:syncthing_flow/engine/sync_config_controller.dart';
import 'package:syncthing_flow/ui/theme.dart';
import 'package:syncthing_flow/storage/sync_prefs.dart';
import 'package:syncthing_flow/engine/sync_models.dart';
import 'package:syncthing_flow/i18n/flow_localizations.dart';
import 'package:syncthing_flow/main.dart';
import 'package:syncthing_flow/storage/storage_bridge.dart';
import 'package:syncthing_flow/ui/folder_detail_screen.dart';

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

class _ScriptedClient extends SyncthingRestClient {
  _ScriptedClient()
      : super(guiAddress: '127.0.0.1:8384', apiKey: 'k', pinnedCertSha256: null);

  @override
  Future<bool> health() async => true;

  @override
  Future<EngineVersionInfo> version() async => const EngineVersionInfo(
        version: 'v2.1.6',
        codename: 'Hafnium Hornet',
        os: 'android',
        arch: 'arm64',
        longVersion: 'test',
      );

  @override
  Future<String> localDeviceId() async =>
      'H7SZUW3-EPKBLPI-KQRFGWP-XYZJKLW-4KAOQCO-33J2AHN-Y4LPZPA-CAIL7QB';

  List<BrowseEntry> browseValue = const [];
  @override
  Future<List<BrowseEntry>> browse(
    String folderId, {
    String prefix = '',
    bool dirsOnly = false,
    int levels = 1,
  }) async =>
      browseValue;

  FileDetail? fileInfoValue;
  @override
  Future<FileDetail> fileInfo(String folderId, String relPath) async =>
      fileInfoValue ??
      const FileDetail(
        global: FileVersionInfo(
          name: 'alpha.txt',
          deleted: false,
          ignored: false,
          invalid: false,
          size: 17,
          modified: '2026-10-13T07:20:46Z',
          modifiedBy: 'PEER',
          numBlocks: 1,
        ),
        local: FileVersionInfo(
          name: 'alpha.txt',
          deleted: false,
          ignored: false,
          invalid: false,
          size: 17,
          modified: '2026-10-13T07:20:46Z',
          modifiedBy: 'PEER',
          numBlocks: 1,
        ),
        availability: [],
      );

  List<FolderConfig>? foldersValue;

  @override
  Future<List<FolderConfig>> configFolders() async =>
      foldersValue ??
      const [
        FolderConfig(
          id: 'photos',
          label: 'Photos',
          path: '/data/photos',
          type: 'sendreceive',
          paused: false,
          deviceIds: [],
        ),
        FolderConfig(
          id: 'sendonly-photos',
          label: 'SendOnly',
          path: '/data/sendonly',
          type: 'sendonly',
          paused: false,
          deviceIds: [],
        ),
      ];

  @override
  Future<List<DeviceConfig>> configDevices() async => const [];
}

/// Test harness: owns the controller graph and disposes every background
/// timer holder inline at the end of each test body (the M3 pattern —
/// flutter_test fails on timers still pending after the body).
class _Harness {
  _Harness(this.engine, this.dashboard, this.config, this.files);

  final EngineController engine;
  final DashboardController dashboard;
  final SyncConfigController config;
  final FilesController files;

  void dispose() {
    files.dispose();
    dashboard.dispose();
    config.dispose();
    engine.dispose();
  }
}

Future<_Harness> _buildController(_ScriptedClient client) async {
  final bridge = _FakeBridge();
  final engine = EngineController(
    bridge: bridge,
    clientFactory: ({required guiAddress, required apiKey, pinnedCertSha256}) =>
        client,
  );
  await engine.bootstrap();
  // The fake bridge emits no state-stream events, so bootstrap() never
  // auto-triggers the REST probe; run it explicitly (same call the real
  // ACTIVE transition makes) so the session is authenticated.
  await engine.refreshRestInfo();
  final dashboard = DashboardController(engine: engine);
  final config = SyncConfigController(engine: engine);
  final files = FilesController(
    engine: engine,
    config: config,
    dashboard: dashboard,
  );
  return _Harness(engine, dashboard, config, files);
}

BrowseEntry _file(String name, int size, {bool conflict = false}) =>
    BrowseEntry(
      name: conflict ? '$name.sync-conflict-20260101-000000-x.txt' : name,
      modTime: '2026-10-13T07:20:46Z',
      size: size,
      type: 'FILE_INFO_TYPE_FILE',
    );

BrowseEntry _dir(String name) => BrowseEntry(
      name: name,
      modTime: '2026-10-13T07:20:46Z',
      size: 0,
      type: 'FILE_INFO_TYPE_DIRECTORY',
    );

/// In production _Home wraps pushed routes above the controller-driven tabs;
/// the tests mirror that with a ListenableBuilder over the files controller
/// (constructed INSIDE the builder so notifications rebuild like the app).
Widget wrap(Widget Function() build, Listenable? listenable) => MaterialApp(
      // v1.10.0 (WS2): screens read AppLocalizations — install the
      // same delegate set the production app uses.
      localizationsDelegates: flowTestDelegates,
      supportedLocales: flowTestLocales,
      
      home: Scaffold(
        body: listenable == null
            ? build()
            : ListenableBuilder(listenable: listenable, builder: (_, _) => build()),
      ),
    );

Future<void> _pumpScreen(
  WidgetTester tester,
  _Harness harness, {
  String folderId = 'photos',
  bool engineActive = true,
  bool restReady = true,
}) async {
  final files = harness.files;
  // Deterministic setup: fetch the scripted folder list and select the
  // folder BEFORE pumping (the screen's own post-frame select is a UI
  // convenience, not something a widget test can rely on timing-wise).
  await files.config.load();
  if (files.selectedFolderId == null && files.folders.isNotEmpty) {
    await files.selectFolder(folderId);
  }
  await tester.pumpWidget(wrap(
    () => FolderDetailScreen(
      folderId: folderId,
      controller: files,
      config: harness.config,
      storage: StorageBridge(),
      engineActive: engineActive,
      restReady: restReady,
    ),
    Listenable.merge([files, harness.config]),
  ));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('engine inactive: explicit state, no listing',
      (tester) async {
    final client = _ScriptedClient();
    final harness = await _buildController(client);
    await _pumpScreen(tester, harness, engineActive: false, restReady: false);

    expect(find.text('Engine not active'), findsOneWidget);
    expect(find.text('Rescan'), findsNothing);
    harness.dispose();
  });

  testWidgets('folder removed while the detail is open: explicit state',
      (tester) async {
    final client = _ScriptedClient()..foldersValue = const [];
    final harness = await _buildController(client);
    // Skip pre-select (no folders) and pump the detail for a missing id.
    await harness.files.config.load();
    await tester.pumpWidget(wrap(
      () => FolderDetailScreen(
        folderId: 'gone',
        controller: harness.files,
        config: harness.config,
        storage: StorageBridge(),
      ),
      Listenable.merge([harness.files, harness.config]),
    ));
    await tester.pumpAndSettle();

    expect(find.text('Folder removed'), findsOneWidget);
    harness.dispose();
  });

  testWidgets('listing renders entries with sizes; directories are '
      'navigable', (tester) async {
    final client = _ScriptedClient()
      ..browseValue = [_dir('docs'), _file('alpha.txt', 17)];
    final harness = await _buildController(client);
    await _pumpScreen(tester, harness);

    expect(find.text('docs'), findsOneWidget);
    expect(find.text('alpha.txt'), findsOneWidget);
    expect(find.textContaining('17 B'), findsOneWidget);

    await tester.tap(find.text('docs'));
    await tester.pumpAndSettle();
    expect(harness.files.path, ['docs'],
        reason: 'tapping a directory navigates the browser');
    harness.dispose();
  });

  testWidgets('breadcrumb: identical row height at folder root and inside a '
      'subfolder (v1.10.0 fix)', (tester) async {
    final client = _ScriptedClient()
      ..browseValue = [_dir('docs'), _file('alpha.txt', 17)];
    final harness = await _buildController(client);
    await _pumpScreen(tester, harness);

    double crumbHeight() => tester
        .renderObject<RenderBox>(find.byKey(const ValueKey('breadcrumb')))
        .size
        .height;

    expect(find.text('Root'), findsOneWidget);
    final rootHeight = crumbHeight();

    // Entering a subfolder prepends an ancestor pill in front of the current
    // segment. The root row used to be ~10dp shorter (bare text vs pill
    // geometry) so the whole listing below jumped on every navigation.
    await harness.files.navigateTo(['docs']);
    await tester.pumpAndSettle();
    expect(find.text('Root'), findsOneWidget,
        reason: 'Root becomes the tappable ancestor pill');
    expect(crumbHeight(), rootHeight,
        reason: 'the breadcrumb row must not grow when pills appear');

    // And back out: symmetric, no shift either way.
    await harness.files.navigateTo(const []);
    await tester.pumpAndSettle();
    expect(crumbHeight(), rootHeight);
    harness.dispose();
  });

  testWidgets('empty listing says the ENGINE reports no entries — with a '
      'refresh affordance — never "folder is empty"', (tester) async {
    final client = _ScriptedClient()..browseValue = const [];
    final harness = await _buildController(client);
    await _pumpScreen(tester, harness);

    expect(
      find.textContaining(
        'The engine reports no entries for this directory yet',
      ),
      findsOneWidget,
    );
    expect(find.text('Refresh'), findsOneWidget);
    expect(find.textContaining('folder is empty'), findsNothing);
    harness.dispose();
  });

  testWidgets('tapping a file opens the per-file detail (UX '
      'directive: no intermediate tab)', (tester) async {
    final client = _ScriptedClient()..browseValue = [_file('alpha.txt', 17)];
    final harness = await _buildController(client);
    await _pumpScreen(tester, harness);

    await tester.tap(find.text('alpha.txt'));
    await tester.pumpAndSettle();

    expect(find.text('Global version'), findsOneWidget);
    expect(find.text('Local version'), findsOneWidget);
    expect(find.text('Available from'), findsOneWidget);
    expect(
      find.textContaining('Local matches the global version'),
      findsOneWidget,
      reason: 'scripted global == local => in-sync state',
    );
    harness.dispose();
  });

  testWidgets('conflict copies show the banner and the conflicts filter',
      (tester) async {
    final client = _ScriptedClient()
      ..browseValue = [
        _file('alpha.txt', 17),
        _file('alpha', 9, conflict: true),
      ];
    final harness = await _buildController(client);
    await _pumpScreen(tester, harness);

    expect(find.textContaining('1 conflict cop'), findsOneWidget);

    await tester.tap(find.text('Only conflicts'));
    await tester.pumpAndSettle();
    expect(harness.files.conflictsOnly, isTrue);
    expect(find.text('alpha.txt'), findsNothing);
    expect(find.textContaining('.sync-conflict-'), findsOneWidget);
    harness.dispose();
  });

  testWidgets('send-only folder exposes the Override action with a '
      'destructive confirmation (nothing fires on cancel)', (tester) async {
    final client = _ScriptedClient()
      ..browseValue = [_file('alpha.txt', 17)];
    final harness = await _buildController(client);
    await _pumpScreen(tester, harness, folderId: 'sendonly-photos');
    await harness.files.selectFolder('sendonly-photos');
    await tester.pumpAndSettle();

    expect(find.text('Override'), findsOneWidget);
    await tester.tap(find.text('Override'));
    await tester.pumpAndSettle();

    expect(find.text('Override this folder?'), findsOneWidget);
    expect(
      find.textContaining('publishes THIS device'),
      findsOneWidget,
      reason: 'the dialog states exactly what an override does',
    );

    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(find.text('Override this folder?'), findsNothing);
    expect(
      harness.files.mutations['override:sendonly-photos'],
      isNull,
      reason: 'cancel must not fire the operation',
    );
    harness.dispose();
  });

  testWidgets('browse error surfaces the engine text verbatim with retry',
      (tester) async {
    final client = _BrokenBrowseClient();
    final harness = await _buildController(client);
    await _pumpScreen(tester, harness);

    expect(find.textContaining('no such folder'), findsOneWidget);
    expect(find.text('Retry'), findsOneWidget);
    harness.dispose();
  });

  testWidgets('app shell: four-tab transparent navbar (v1.7.0 UX)',
      (tester) async {
    // The real app shell with an unmocked platform channel: bootstrap fails
    // honestly into the error panel. v1.7.0: the bottom
    // navigation bar is BACK (Home / Folders / Devices / Settings) but has
    // NO background of its own — the flush screen color shows through it.
    // QR, recent activity, connection details and rescan-all live in the
    // Home app bar as sheets/actions.
    await tester.pumpWidget(SyncthingFlowApp(
      appearance: AppearanceController(_MemoryAppearanceStore()),
      syncPrefs: SyncPrefsController(_MemoryAppearanceStore()),
      language: LanguageController(_MemoryAppearanceStore()),
    ));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(milliseconds: 100));

    final bar = tester.widget<NavigationBar>(find.byType(NavigationBar));
    expect(bar.destinations.length, 4);
    expect(
      bar.destinations.cast<NavigationDestination>().map((d) => d.label),
      ['Home', 'Folders', 'Devices', 'Settings'],
    );
    final theme = Theme.of(tester.element(find.byType(NavigationBar)));
    expect(
      theme.navigationBarTheme.backgroundColor,
      Colors.transparent,
      reason: 'the navbar must have no background of its own '
          '(flush one-color screen, icons only)',
    );
    // The Home app bar keeps the sheet actions; Folders / Devices /
    // Settings navigation moved to the navbar destinations. (Navigation
    // destinations carry built-in tooltips with their labels — Material
    // semantics — so the "no Folders/Devices/Settings" guarantee is scoped
    // to the APP BAR, where those actions used to live.)
    expect(find.byTooltip('My device ID (QR)'), findsOneWidget);
    expect(find.byTooltip('Recent activity'), findsOneWidget);
    expect(find.byTooltip('Connection details'), findsOneWidget);
    expect(find.byTooltip('Rescan all folders'), findsOneWidget);
    final appBar = find.byType(AppBar);
    expect(find.descendant(of: appBar, matching: find.byTooltip('Folders')),
        findsNothing);
    expect(find.descendant(of: appBar, matching: find.byTooltip('Devices')),
        findsNothing);
    expect(find.descendant(of: appBar, matching: find.byTooltip('Settings')),
        findsNothing);
  });
}

class _BrokenBrowseClient extends _ScriptedClient {
  @override
  Future<List<BrowseEntry>> browse(
    String folderId, {
    String prefix = '',
    bool dirsOnly = false,
    int levels = 1,
  }) async {
    throw RestStatusFailure(500, 'no such folder');
  }
}

/// In-memory appearance store for shell tests (decision D23 seam).
class _MemoryAppearanceStore implements AppearanceStore {
  final Map<String, Object> data = {};

  @override
  int? readInt(String key) => data[key] as int?;

  @override
  String? readString(String key) => data[key] as String?;

  @override
  Future<void> writeInt(String key, int value) async => data[key] = value;

  @override
  Future<void> writeString(String key, String value) async => data[key] = value;
}
