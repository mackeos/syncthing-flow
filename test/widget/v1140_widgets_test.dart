/// v1.14.0 widget tests: the cold-start share screen (honest engine-down
/// banner + durable folder list), the folder form's versioning section,
/// and the conflict-resolution UI in the folder detail browser.
///
/// Harnesses follow test/widget/m5_folder_detail_test.dart: one scripted
/// REST client shared by the whole controller graph, injected through
/// EngineController.clientFactory.
library;

import 'dart:async';
import 'dart:convert';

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
import 'package:syncthing_flow/storage/share_inbound.dart';
import 'package:syncthing_flow/storage/storage_bridge.dart';
import 'package:syncthing_flow/storage/sync_prefs.dart';
import 'package:syncthing_flow/ui/app_icon.dart';
import 'package:syncthing_flow/ui/folder_detail_screen.dart';
import 'package:syncthing_flow/ui/folders_screen.dart';
import 'package:syncthing_flow/ui/share_inbound_screen.dart';
import 'package:syncthing_flow/ui/theme.dart';

import '../flow_l10n_test_support.dart';

// ---------------------------------------------------------------------------
// Fakes (same patterns as m5_folder_detail_test.dart)
// ---------------------------------------------------------------------------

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

  List<FolderConfig> foldersValue = const [
    FolderConfig(
      id: 'photos',
      label: 'Photos',
      path: '/data/photos',
      type: 'sendreceive',
      paused: false,
      deviceIds: [],
    ),
  ];
  FolderConfig? createdViaForm;
  List<BrowseEntry> browseValue = const [];
  final rescans = <String>[];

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
  Future<List<FolderConfig>> configFolders() async => foldersValue;

  @override
  Future<List<DeviceConfig>> configDevices() async => const [];

  @override
  Future<void> createFolder(FolderConfig folder) async =>
      createdViaForm = folder;

  @override
  Future<void> updateFolder(String id, Map<String, Object?> patch) async {}

  @override
  Future<List<BrowseEntry>> browse(
    String folderId, {
    String prefix = '',
    bool dirsOnly = false,
    int levels = 1,
  }) async =>
      browseValue;

  @override
  Future<void> rescan(String folderId, {String? subPath}) async =>
      rescans.add(folderId);
}

class _MemoryStore implements AppearanceStore {
  final _ints = <String, int>{};
  final _strings = <String, String>{};

  @override
  int? readInt(String key) => _ints[key];
  @override
  String? readString(String key) => _strings[key];
  @override
  Future<void> writeInt(String key, int value) async => _ints[key] = value;
  @override
  Future<void> writeString(String key, String value) async =>
      _strings[key] = value;
}

class _FakeShareInbound extends ShareInbound {
  @override
  Future<ShareInboundSnapshot> pull() async => const ShareInboundSnapshot(
        files: [
          ShareInboundFile(name: 'a.jpg', mime: 'image/jpeg', size: 3),
        ],
        text: null,
      );
}

class _RecordingStorage extends StorageBridge {
  final deleted = <String>[];
  final overwrites = <(String, String)>[];

  @override
  Future<bool> deleteFile(String path) async {
    deleted.add(path);
    return true;
  }

  @override
  Future<void> overwriteFile(String src, String dst) async {
    overwrites.add((src, dst));
  }
}

const _cachedFolder = FolderConfig(
  id: 'photos',
  label: 'Photos',
  path: '/data/photos',
  type: 'sendreceive',
  paused: false,
  deviceIds: [],
);

/// v1.13.0 widget-test lesson, reused: bottom-sheet content lives in a
/// SingleChildScrollView; drag it until [target] is inside the viewport
/// (the sheet has no app bar, so nothing eats taps once visible). Dragging
/// the scroll VIEW itself keeps working even after earlier anchors scroll
/// out of view.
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

/// Share-screen harness WITHOUT authentication (the cold-share state the
/// fix targets): bootstrap ran, the REST session never came up.
Future<(EngineController, SyncConfigController)> _pumpShareScreen(
  WidgetTester tester, {
  required SyncPrefsController prefs,
}) async {
  final engine = EngineController(bridge: _FakeBridge());
  await engine.bootstrap();
  final config = SyncConfigController(engine: engine);
  await tester.pumpWidget(MaterialApp(
    localizationsDelegates: flowTestDelegates,
    supportedLocales: flowTestLocales,
    home: ShareInboundScreen(
      engine: engine,
      config: config,
      syncPrefs: prefs,
      inbound: _FakeShareInbound(),
    ),
  ));
  await tester.pumpAndSettle();
  return (engine, config);
}

void main() {
  testWidgets(
      'share screen, engine down + durable cache: honest banner and cached list',
      (tester) async {
    final prefs = SyncPrefsController(_MemoryStore());
    await prefs.setLastKnownFoldersJson(
        jsonEncode([_cachedFolder.toCreateJson()]));

    final (engine, config) = await _pumpShareScreen(tester, prefs: prefs);

    // The engine-down banner is explicit, with a Start action.
    expect(find.text("The sync engine isn't running"), findsOneWidget);
    expect(find.text('Start engine'), findsOneWidget);
    expect(find.text('Showing your folders from the last run.'),
        findsOneWidget);
    // The cached destination is offered (regression: the old
    // screen said "no sync folders yet" here).
    expect(find.text('Photos (/data/photos)'), findsOneWidget);
    expect(find.text('No sync folders yet — add one first.'), findsNothing);

    engine.dispose();
    config.dispose();
  });

  testWidgets(
      'share screen, engine down + no cache: neutral wait-note, not a lie',
      (tester) async {
    final prefs = SyncPrefsController(_MemoryStore());
    final (engine, config) = await _pumpShareScreen(tester, prefs: prefs);

    expect(find.text("The sync engine isn't running"), findsOneWidget);
    expect(find.text('Start engine'), findsOneWidget);
    expect(
      find.text(
          'Your sync folders will appear here once the engine is running.'),
      findsOneWidget,
    );
    expect(find.text('No sync folders yet — add one first.'), findsNothing);

    engine.dispose();
    config.dispose();
  });

  testWidgets('folder form: versioning selection rides into createFolder',
      (tester) async {
    final client = _ScriptedClient();
    final engine = EngineController(
      bridge: _FakeBridge(),
      clientFactory: ({required guiAddress, required apiKey, pinnedCertSha256}) =>
          client,
    );
    await engine.bootstrap();
    await engine.refreshRestInfo(); // authenticated (m5 harness pattern)
    final config = SyncConfigController(engine: engine);
    await config.load();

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

    // _submit refuses an empty location before anything else — fill the
    // path field first (both it and the versioning section live below the
    // fold inside the sheet on the 600px test surface).
    await _scrollSheetUntilVisible(
        tester, find.widgetWithText(TextField, 'Location on this device'));
    await tester.enterText(
        find.widgetWithText(TextField, 'Location on this device'),
        '/data/new');
    await tester.pumpAndSettle();

    // Open the versioning dropdown and pick Simple.
    await _scrollSheetUntilVisible(tester, find.text('Off'));
    await tester.tap(find.text('Off').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Simple (keep N versions)').last);
    await tester.pumpAndSettle();
    await tester.enterText(
        find.widgetWithText(TextField, 'Versions to keep'), '4');
    await tester.pumpAndSettle();
    await _scrollSheetUntilVisible(
        tester, find.widgetWithText(FilledButton, 'Create folder'));
    await tester.tap(find.widgetWithText(FilledButton, 'Create folder'));
    await tester.pumpAndSettle();

    expect(client.createdViaForm, isNotNull);
    expect(client.createdViaForm!.versioning.isEnabled, isTrue);
    expect(client.createdViaForm!.versioning.type, 'simple');
    expect(client.createdViaForm!.versioning.paramValue, '4');

    engine.dispose();
    config.dispose();
  });

  testWidgets(
      'conflicts-only view: bulk delete action + per-copy resolution menu',
      (tester) async {
    final client = _ScriptedClient()
      ..browseValue = const [
        BrowseEntry(
          name: 'doc.txt',
          modTime: '2026-10-27T00:00:00Z',
          size: 10,
          type: 'FILE_INFO_TYPE_FILE',
        ),
        BrowseEntry(
          name: 'doc.sync-conflict-20261027-031500-KIW3IO5.txt',
          modTime: '2026-10-27T00:00:00Z',
          size: 12,
          type: 'FILE_INFO_TYPE_FILE',
        ),
      ];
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
    final storage = _RecordingStorage();
    final files = FilesController(
      engine: engine,
      config: config,
      dashboard: dashboard,
      storage: storage,
    );
    await files.selectFolder('photos');

    await tester.pumpWidget(MaterialApp(
      localizationsDelegates: flowTestDelegates,
      supportedLocales: flowTestLocales,
      home: FolderDetailScreen(
        folderId: 'photos',
        controller: files,
        config: config,
        storage: storage,
      ),
    ));
    await tester.pumpAndSettle();

    // Toggle the conflicts-only filter → bulk action + conflict tile.
    files.toggleConflictsOnly();
    await tester.pumpAndSettle();

    expect(find.text('Delete all 1 conflict copies'), findsOneWidget);
    // The conflict tile carries the actions menu. AppIcons are glyph data,
    // not IconData — match by glyph (m3/security test pattern). The tile
    // may sit below the fold in the screen's scrollable: make it visible.
    final menuFinder = find.byWidgetPredicate(
      (w) => w is AppIcon && identical(w.glyph, AppIcons.more),
    );
    await tester.ensureVisible(menuFinder);
    await tester.pumpAndSettle();
    await tester.tap(menuFinder);
    await tester.pumpAndSettle();
    expect(find.text('Restore over original'), findsOneWidget);
    expect(find.text('Delete copy'), findsOneWidget);

    // Choose delete → confirm dialog → the copy's real path hits the
    // bridge (original untouched) and a rescan follows.
    await tester.tap(find.text('Delete copy').last);
    await tester.pumpAndSettle();
    expect(find.text('Delete this conflict copy?'), findsOneWidget);
    await tester.tap(find.text('Delete copy').last);
    await tester.pumpAndSettle();
    expect(storage.deleted,
        ['/data/photos/doc.sync-conflict-20261027-031500-KIW3IO5.txt']);
    expect(client.rescans, contains('photos'));

    files.dispose();
    dashboard.dispose();
    config.dispose();
    engine.dispose();
  });

  testWidgets('restore-over-original derives the original path and calls the bridge',
      (tester) async {
    final client = _ScriptedClient()
      ..browseValue = const [
        BrowseEntry(
          name: 'doc.sync-conflict-20261027-031500-KIW3IO5.txt',
          modTime: '2026-10-27T00:00:00Z',
          size: 12,
          type: 'FILE_INFO_TYPE_FILE',
        ),
      ];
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
    final storage = _RecordingStorage();
    final files = FilesController(
      engine: engine,
      config: config,
      dashboard: dashboard,
      storage: storage,
    );
    await files.selectFolder('photos');

    // ignore: avoid_print
    print('DEBUG folders=${config.folders.length} '
        'auth=${engine.restAuthState} sel=${files.selectedFolderId} '
        'loadErr=${config.loadError}');
    final result = await files.restoreConflict(
      const BrowseEntry(
        name: 'doc.sync-conflict-20261027-031500-KIW3IO5.txt',
        modTime: '2026-10-27T00:00:00Z',
        size: 12,
        type: 'FILE_INFO_TYPE_FILE',
      ),
    );
    expect(result.isOk, isTrue, reason: result.error ?? 'no error');
    expect(storage.overwrites.single.$1,
        '/data/photos/doc.sync-conflict-20261027-031500-KIW3IO5.txt');
    expect(storage.overwrites.single.$2, '/data/photos/doc.txt');
    expect(client.rescans, contains('photos'));

    files.dispose();
    dashboard.dispose();
    config.dispose();
    engine.dispose();
  });
}
