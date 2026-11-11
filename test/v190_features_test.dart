/// v1.9.0 feature tests: share-back prefill, sync prefs, engine options
/// model + REST verbs, ignore presets, changelog dialog, and the living-
/// mark palette regression (the living mark was supposed to follow the
/// theme palette but never changed).
library;

import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'flow_l10n_test_support.dart';
import 'package:syncthing_flow/app_version.dart';
import 'package:syncthing_flow/engine/dashboard_controller.dart';
import 'package:syncthing_flow/engine/engine_bridge.dart';
import 'package:syncthing_flow/engine/engine_controller.dart';
import 'package:syncthing_flow/engine/engine_state.dart';
import 'package:syncthing_flow/engine/files_controller.dart';
import 'package:syncthing_flow/engine/rest_client.dart';
import 'package:syncthing_flow/engine/sync_config_controller.dart';
import 'package:syncthing_flow/engine/sync_models.dart';
import 'package:syncthing_flow/storage/sync_prefs.dart';
import 'package:syncthing_flow/ui/changelog_dialog.dart';
import 'package:syncthing_flow/ui/devices_screen.dart';
import 'package:syncthing_flow/ui/ignore_editor_screen.dart';
import 'package:syncthing_flow/ui/folders_screen.dart';
import 'package:syncthing_flow/ui/home_shell.dart';
import 'package:syncthing_flow/ui/ring_mark.dart';
import 'package:syncthing_flow/ui/settings_screen.dart';
import 'package:syncthing_flow/ui/theme.dart';

// --------------------------------------------------------------------------
// fakes
// --------------------------------------------------------------------------

class _MemoryStore implements AppearanceStore {
  final Map<String, Object?> values = {};
  @override
  int? readInt(String key) => values[key] as int?;
  @override
  String? readString(String key) => values[key] as String?;
  @override
  Future<void> writeInt(String key, int value) async => values[key] = value;
  @override
  Future<void> writeString(String key, String value) async =>
      values[key] = value;
}

class _FakeBridge extends EngineBridge {
  _FakeBridge();
  final stateCtrl = StreamController<EngineSnapshot>.broadcast();
  final logCtrl = StreamController<String>.broadcast();

  @override
  Future<BootstrapInfo> bootstrap() async =>
      const BootstrapInfo(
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
  Future<String?> getCertFingerprint() async =>
      'b41a21504ce333dafff2e50db554d90db4703a1926655e5e7df445638ab539d1';

  @override
  Future<EngineSnapshot> getEngineState() async =>
      const EngineSnapshot(status: EngineStatus.active);

  @override
  Stream<EngineSnapshot> get stateStream => stateCtrl.stream;

  @override
  Stream<String> get logStream => logCtrl.stream;

  @override
  Future<NotificationPermissionInfo> getNotificationPermissionState() async =>
      const NotificationPermissionInfo(asked: false, granted: true, sdkInt: 33);

  @override
  Future<BatteryOptimizationState> getBatteryOptimizationState() async =>
      const BatteryOptimizationState(ignoring: true, sdkInt: 33);

  @override
  Future<String> getWebGuiUrl() async => 'https://127.0.0.1:8384';
}

/// Same bridge with a STARTING state pull: the already-running handshake
/// (v1.19.0) only fires for ACTIVE, so UI-only tests that must not arm the
/// controllers' poll timers use this (v1.18.1 convention).
class _StartingBridge extends _FakeBridge {
  @override
  Future<EngineSnapshot> getEngineState() async =>
      const EngineSnapshot(status: EngineStatus.starting);
}

http.Response _ok(Object? body) =>
    http.Response(json.encode(body), 200, headers: {
      'content-type': 'application/json',
    });

/// Mock REST surface covering the endpoints the app reads while the shell
/// is up (dashboard + config CRUD + options + pending).
SyncthingRestClientFactory fakeRest({
  Map<String, http.Response Function(http.Request)>? extra,
  List<Map<String, Object?>>? captured,
  Map<String, Object?>? optionsStore,
}) {
  return ({
    required String guiAddress,
    required String apiKey,
    required String? pinnedCertSha256,
  }) {
    return SyncthingRestClient(
      guiAddress: guiAddress,
      apiKey: apiKey,
      pinnedCertSha256: pinnedCertSha256,
      client: MockClient((req) async {
        captured?.add({
          'method': req.method,
          'path': req.url.path,
          if (req.body.isNotEmpty) 'body': json.decode(req.body),
        });
        final path = req.url.path;
        if (path == '/rest/noauth/health') {
          return _ok({'status': 'OK'});
        }
        if (path == '/rest/system/version') {
          return _ok({
            'version': 'v2.1.6',
            'codename': 'Hafnium Hornet',
            'os': 'android',
            'arch': 'arm64',
            'longVersion': 'x',
          });
        }
        if (path == '/rest/system/status') {
          return _ok({
            'myID': 'AAAAAAA-BBBBBBB-CCCCCCC-DDDDDDD-EEEEEEE-FFFFFFF-GGGGGGG',
          });
        }
        if (path == '/rest/config/options') {
          if (optionsStore != null) {
            if (req.method == 'PATCH') {
              optionsStore.addAll(json.decode(req.body) as Map<String, Object?>);
              return http.Response('', 200);
            }
            if (req.method == 'PUT') {
              optionsStore
                ..clear()
                ..addAll(json.decode(req.body) as Map<String, Object?>);
              return http.Response('', 200);
            }
            return _ok(optionsStore);
          }
          return _ok(_optionsFixture);
        }
        if (path.startsWith('/rest/config/devices/')) {
          return http.Response('', 200);
        }
        if (path.startsWith('/rest/config/folders/')) {
          return http.Response('', 200);
        }
        if (path == '/rest/config/folders') return _ok([]);
        if (path == '/rest/config/devices') {
          return _ok([
            {
              'deviceID':
                  'AAAAAAA-BBBBBBB-CCCCCCC-DDDDDDD-EEEEEEE-FFFFFFF-GGGGGGG',
              'name': 'This phone',
              'addresses': ['dynamic'],
              'paused': false,
              'compression': 'metadata',
              'introducer': false,
              'autoAcceptFolders': false,
            },
          ]);
        }
        if (path == '/rest/cluster/pending/devices') return _ok({});
        if (path == '/rest/cluster/pending/folders') return _ok({});
        if (path == '/rest/config/restart-required') {
          return _ok({'requiresRestart': false});
        }
        if (path == '/rest/system/connections') {
          return _ok({'connections': {}, 'total': {}});
        }
        if (path == '/rest/db/status') {
          return _ok({
            'globalBytes': 0,
            'localBytes': 0,
            'needBytes': 0,
            'globalItems': 0,
            'localItems': 0,
            'needItems': 0,
            'needDeletes': 0,
            'state': 'idle',
            'pullErrors': 0,
          });
        }
        if (path == '/rest/events') return _ok([]);
        final over = extra?[path];
        if (over != null) return over(req);
        return http.Response('{}', 404);
      }),
    );
  };
}

/// Boots the engine against the fake bridge/REST surface and waits until
/// the REST client is authenticated (the state the UI gates on).
Future<EngineController> makeEngine({
  List<Map<String, Object?>>? captured,
  Map<String, Object?>? optionsStore,
}) async {
  final engine = EngineController(
    bridge: _FakeBridge(),
    clientFactory: fakeRest(captured: captured, optionsStore: optionsStore),
  );
  await engine.bootstrap();
  // The first REST refresh is scheduled asynchronously after bootstrap;
  // drive it deterministically so myID/authentication are settled.
  await engine.refreshRestInfo();
  return engine;
}

const Map<String, Object?> _optionsFixture = {
  'listenAddresses': ['default'],
  'globalAnnounceEnabled': true,
  'localAnnounceEnabled': true,
  'relaysEnabled': true,
  'natEnabled': false,
  'limitBandwidthInLan': false,
  'maxSendKbps': 0,
  'maxRecvKbps': 0,
  'reconnectionIntervalS': 60,
  'somethingTheAppDoesNotKnow': 'must-survive',
};

// --------------------------------------------------------------------------
// share-back prefill (official behavior)
// --------------------------------------------------------------------------

void main() {
  test('initialFolderShareSelection: offer + autoShareBack pre-checks the offerer', () {
    final selection = initialFolderShareSelection(
      existing: null,
      offer: const PendingFolderOffer(
        folderId: 'photos',
        offeredByDeviceId: 'DEVICE-ONE',
        time: '',
      ),
      selfDeviceId: 'SELF',
      autoShareBack: true,
    );
    expect(selection, {'DEVICE-ONE'});
  });

  test('initialFolderShareSelection: autoShareBack off keeps the offerer unchecked', () {
    final selection = initialFolderShareSelection(
      existing: null,
      offer: const PendingFolderOffer(
        folderId: 'photos',
        offeredByDeviceId: 'DEVICE-ONE',
        time: '',
      ),
      selfDeviceId: 'SELF',
      autoShareBack: false,
    );
    expect(selection, isEmpty);
  });

  test('initialFolderShareSelection: edits prefill from existing (minus self), offer ignored', () {
    final selection = initialFolderShareSelection(
      existing: FolderConfig.fromJson({
        'id': 'photos',
        'label': 'Photos',
        'path': '/x',
        'type': 'sendreceive',
        'devices': [
          {'deviceID': 'DEVICE-ONE'},
          {'deviceID': 'SELF'},
        ],
      }),
      offer: const PendingFolderOffer(
        folderId: 'photos',
        offeredByDeviceId: 'DEVICE-TWO',
        time: '',
      ),
      selfDeviceId: 'SELF',
      autoShareBack: true,
    );
    expect(selection, {'DEVICE-ONE'});
  });

  test('initialFolderShareSelection: self never pre-checked even if offerer is self', () {
    final selection = initialFolderShareSelection(
      existing: null,
      offer: const PendingFolderOffer(
        folderId: 'photos',
        offeredByDeviceId: 'SELF',
        time: '',
      ),
      selfDeviceId: 'SELF',
      autoShareBack: true,
    );
    expect(selection, isEmpty);
  });

  // --------------------------------------------------------------------------
  // sync prefs
  // --------------------------------------------------------------------------

  test('SyncPrefsController: share-back defaults ON, toggle persists', () async {
    final store = _MemoryStore();
    final prefs = SyncPrefsController(store);
    expect(prefs.autoShareBack, isTrue);
    var notified = 0;
    prefs.addListener(() => notified++);
    await prefs.setAutoShareBack(false);
    expect(prefs.autoShareBack, isFalse);
    expect(notified, 1);
    expect(store.values['sync.autoShareBack'], 0);
    // A fresh controller reads the persisted value.
    expect(SyncPrefsController(store).autoShareBack, isFalse);
  });

  // --------------------------------------------------------------------------
  // options model
  // --------------------------------------------------------------------------

  test('OptionsConfig: typed getters read the engine fixture', () {
    final o = OptionsConfig(_optionsFixture);
    expect(o.globalAnnounceEnabled, isTrue);
    expect(o.natEnabled, isFalse);
    expect(o.maxSendKbps, 0);
    expect(o.reconnectionIntervalS, 60);
    expect(o.listenAddressesRaw, 'default');
    expect(o.raw['somethingTheAppDoesNotKnow'], 'must-survive');
  });

  test('OptionsConfig.patchAgainst: emits ONLY changed keys', () {
    final base = OptionsConfig(_optionsFixture);
    final editedRaw = Map.of(_optionsFixture)
      ..['natEnabled'] = true
      ..['maxSendKbps'] = 1024
      ..['listenAddresses'] = ['tcp://0.0.0.0:22000', 'dynamic'];
    final patch = OptionsConfig(editedRaw).patchAgainst(base);
    expect(patch.keys.toSet(), {'natEnabled', 'maxSendKbps', 'listenAddresses'});
    expect(patch['maxSendKbps'], 1024);
    expect(patch['natEnabled'], isTrue);
  });

  test('OptionsConfig.patchAgainst: no changes -> empty patch; list order is noise', () {
    final base = OptionsConfig(_optionsFixture);
    expect(OptionsConfig(Map.of(_optionsFixture)).patchAgainst(base), isEmpty);
    final reordered = Map.of(_optionsFixture)
      ..['listenAddresses'] = ['default'];
    // Same single-element list: no fabricated write.
    expect(OptionsConfig(reordered).patchAgainst(base), isEmpty);
  });

  // --------------------------------------------------------------------------
  // options REST verbs
  // --------------------------------------------------------------------------

  test('REST: configOptions GET, updateOptions PATCH, replaceOptions PUT', () async {
    final captured = <Map<String, Object?>>[];
    final client = fakeRest(captured: captured)(
      guiAddress: '127.0.0.1:8384',
      apiKey: 'k',
      pinnedCertSha256: null,
    );
    final options = await client.configOptions();
    expect(options['maxSendKbps'], 0);
    await client.updateOptions({'natEnabled': true});
    await client.replaceOptions({'listenAddresses': ['default']});
    expect(captured[0]['path'], '/rest/config/options');
    expect(captured[0]['method'], 'GET');
    expect(captured[1]['method'], 'PATCH');
    expect(captured[1]['body'], {'natEnabled': true});
    expect(captured[2]['method'], 'PUT');
    expect(captured[2]['body'], {'listenAddresses': ['default']});
  });

  test('REST: self-device rename PATCHes only the name', () async {
    final captured = <Map<String, Object?>>[];
    final engine = await makeEngine(captured: captured);
    addTearDown(engine.dispose);
    final controller = SyncConfigController(engine: engine);
    addTearDown(controller.dispose);
    await controller.load();
    final result = await controller.renameSelfDevice('Pocket hub');
    expect(result.isOk, isTrue, reason: 'rename failed: ${result.error}');
    final patchCall = captured
        .where((c) => c['path'] == '/rest/config/devices/AAAAAAA-BBBBBBB-CCCCCCC-DDDDDDD-EEEEEEE-FFFFFFF-GGGGGGG')
        .single;
    expect(patchCall['method'], 'PATCH');
    expect(patchCall['body'], {'name': 'Pocket hub'});
  });

  test('REST: saveOptions writes the diff and re-reads restart flag', () async {
    final captured = <Map<String, Object?>>[];
    final optionsStore = Map.of(_optionsFixture);
    final engine = await makeEngine(captured: captured, optionsStore: optionsStore);
    addTearDown(engine.dispose);
    final controller = SyncConfigController(engine: engine);
    addTearDown(controller.dispose);
    await controller.loadOptions();
    final base = controller.options!;
    final editedRaw = Map.of(base.raw)..['localAnnounceEnabled'] = false;
    final result = await controller.saveOptions(OptionsConfig(editedRaw));
    expect(result.isOk, isTrue, reason: 'saveOptions failed: ${result.error}');
    final patch = captured
        .where((c) => c['method'] == 'PATCH' && c['path'] == '/rest/config/options')
        .single;
    expect(patch['body'], {'localAnnounceEnabled': false});
    expect(controller.options!.localAnnounceEnabled, isFalse);
  });

  // --------------------------------------------------------------------------
  // ignore presets
  // --------------------------------------------------------------------------

  test('ignore presets carry the everyday patterns', () {
    expect(kIgnorePresets, containsAll(<String>[
      'node_modules/',
      '.DS_Store',
      'Thumbs.db',
      'build/',
    ]));
  });

  // --------------------------------------------------------------------------
  // changelog dialog renderer
  // --------------------------------------------------------------------------

  testWidgets('changelog parser renders release headers and bullets', (tester) async {
    late List<Widget> blocks;
    await tester.pumpWidget(
      MaterialApp(
      // v1.10.0 (WS2): screens read AppLocalizations — install the
      // same delegate set the production app uses.
      localizationsDelegates: flowTestDelegates,
      supportedLocales: flowTestLocales,
      
        home: Builder(
          builder: (context) {
            blocks = parseChangelogMarkdown(
              '# Title skipped\n\n## v1.9.0+17 — 2026-10-20\n\n'
              '### Fixed\n- Something broke and is now fixed\n\nPlain note\n',
              context,
            );
            return const SizedBox.shrink();
          },
        ),
      ),
    );
    // # title skipped, ## header, ### sub, bullet, plain paragraph.
    expect(blocks.length, 4);
  });

  testWidgets('changelog dialog loads the bundled full history', (tester) async {
    await tester.pumpWidget(MaterialApp(
      // v1.10.0 (WS2): screens read AppLocalizations — install the
      // same delegate set the production app uses.
      localizationsDelegates: flowTestDelegates,
      supportedLocales: flowTestLocales,
      home: Scaffold(body: Builder(
      builder: (context) => Center(
        child: FilledButton(
          onPressed: () => showChangelogDialog(context),
          child: const Text('open'),
        ),
      ),
    ))));
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    // Newest release is at the top of the lazy ListView (read from the
    // constants so the test tracks the release train; date-agnostic —
    // the heading's date is the release day, not a test constant).
    expect(
        find.textContaining('v$kAppVersion+$kAppBuild — '), findsOneWidget);
    // The asset contains every release from the first delivery — scroll the
    // lazy list to the bottom before asserting. maxIteration must grow with
    // the release train: 50 drags × 400px stopped reaching v1.0.0 once the
    // v1.16.0 entry landed (the old default was riding the edge).
    await tester.scrollUntilVisible(
      find.text('v1.0.0+1 — 2026-10-11'),
      400,
      scrollable: find.byType(Scrollable).first,
      maxScrolls: 200,
    );
    expect(find.text('v1.0.0+1 — 2026-10-11'), findsOneWidget);
  });

  // --------------------------------------------------------------------------
  // REGRESSION: the living mark follows the active palette
  // --------------------------------------------------------------------------

  testWidgets('living mark ink follows the selected palette', (tester) async {
    final store = _MemoryStore();
    final appearance = AppearanceController(store)
      ..setMode(ThemeModePref.dark)
      ..setDarkPalette('abyss');

    // STARTING, not ACTIVE, deliberately (the v1.18.1 convention): an
    // active+authenticated engine arms the dashboard/config poll timers at
    // construction, and fake-async timers cannot be canceled from
    // addTearDown — the zone has already closed by then. This test pins the
    // living-mark palette ink, not the engine lifecycle.
    final engine = EngineController(
      bridge: _StartingBridge(),
      clientFactory: ({
        required guiAddress,
        required apiKey,
        required pinnedCertSha256,
      }) =>
          SyncthingRestClient(
            guiAddress: guiAddress,
            apiKey: apiKey,
            pinnedCertSha256: pinnedCertSha256,
            client: MockClient((req) async {
              final p = req.url.path;
              if (p == '/rest/noauth/health') {
                return _ok({'status': 'OK'});
              }
              if (p == '/rest/system/version') {
                return _ok({'version': 'v2.1.6', 'codename': 'x', 'os': 'android', 'arch': 'arm64', 'longVersion': 'x'});
              }
              if (p == '/rest/system/status') {
                return _ok({'myID': 'SELF-DEVICE-ID'});
              }
              if (p == '/rest/system/connections') {
                return _ok({'connections': {}, 'total': {}});
              }
              if (p == '/rest/events') return _ok([]);
              if (p == '/rest/db/status') {
                return _ok({'globalBytes': 0, 'localBytes': 0, 'needBytes': 0, 'state': 'idle', 'pullErrors': 0, 'globalItems': 0, 'localItems': 0, 'needItems': 0, 'needDeletes': 0});
              }
              return http.Response('{}', 404);
            }),
          ),
    );
    await engine.bootstrap();
    for (var i = 0; i < 50 && engine.restClient == null; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 2));
    }
    final dashboard = DashboardController(engine: engine);
    final config = SyncConfigController(engine: engine);
    final files = FilesController(engine: engine, config: config, dashboard: dashboard);
    addTearDown(files.dispose);
    addTearDown(config.dispose);
    addTearDown(dashboard.dispose);
    addTearDown(engine.dispose);

    final prefsStore = _MemoryStore();
    await tester.pumpWidget(
      // ListenableBuilder around MaterialApp mirrors the real SyncthingFlowApp
      // wiring: theme/palette changes must propagate into the tree so the
      // living mark re-renders with the new ink (the production bug this test
      // pins was the palette not reaching the mark at all).
      ListenableBuilder(
        listenable: appearance,
        builder: (context, _) {
          return MaterialApp(
      // v1.10.0 (WS2): screens read AppLocalizations — install the
      // same delegate set the production app uses.
      localizationsDelegates: flowTestDelegates,
      supportedLocales: flowTestLocales,
      
            theme: buildTheme(appearance.lightPalette),
            darkTheme: buildTheme(appearance.darkPalette),
            themeMode: appearance.materialThemeMode,
            home: HomeShell(
              appearance: appearance,
              syncPrefs: SyncPrefsController(prefsStore),
              engine: engine,
              dashboard: dashboard,
              config: config,
              files: files,
            ),
          );
        },
      ),
    );
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pump(const Duration(milliseconds: 50));

    final mark = tester.widget<RingMark>(find.byType(RingMark));
    // Abyss dark selected → the mark must NOT render the Flow fallback ink.
    expect(identical(mark.palette, RingPalette.flowDark), isFalse);
    expect(
      mark.palette.rail,
      RingPalette.abyssDark.rail,
      reason: 'the ring rail must use the Abyss dark track color',
    );

    // Switch to Poppy light: the ink follows without touching the engine.
    // MaterialApp settles theme changes through AnimatedTheme (200ms lerp),
    // so the pumps must advance the clock past the animation — zero-duration
    // pumps leave Theme.of at the pre-change data (this is exactly why the
    // bug was invisible in fast manual checks but real on device).
    await appearance.setMode(ThemeModePref.light);
    await appearance.setLightPalette('poppy');
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pump(const Duration(milliseconds: 350));
    final markLight = tester.widget<RingMark>(find.byType(RingMark));
    expect(markLight.palette.rail, RingPalette.poppyLight.rail);
  });

  testWidgets('About footer renders identity, changelog button and links',
      (tester) async {
    final engine = EngineController(
      bridge: _FakeBridge(),
      clientFactory: fakeRest(),
    );
    addTearDown(engine.dispose);
    final appearance = AppearanceController(_MemoryStore());
    final config = SyncConfigController(engine: engine);
    addTearDown(config.dispose);

    await tester.pumpWidget(MaterialApp(
      // v1.10.0 (WS2): screens read AppLocalizations — install the
      // same delegate set the production app uses.
      localizationsDelegates: flowTestDelegates,
      supportedLocales: flowTestLocales,
      
      home: SettingsScreen(
        controller: engine,
        appearance: appearance,
        config: config,
        syncPrefs: SyncPrefsController(_MemoryStore()),
      ),
    ));
    await tester.pump(const Duration(milliseconds: 50));
    // The About footer sits at the bottom of a lazy ListView.
    await tester.scrollUntilVisible(
      find.text('Changelog'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pump(const Duration(milliseconds: 50));

    expect(find.text(kAppName), findsOneWidget);
    // Read from the constants: the version moves every release.
    expect(find.text(kAppVersionLabel), findsOneWidget);
    expect(find.text('Changelog'), findsOneWidget);
    expect(find.text('GitHub'), findsOneWidget);
    expect(find.text('mackeos.com'), findsOneWidget);
    expect(find.byType(CustomPaint), findsWidgets);
  });

  testWidgets('device form exposes auto-accept folders', (tester) async {
    final engine = EngineController(
      bridge: _FakeBridge(),
      clientFactory: fakeRest(),
    );
    addTearDown(engine.dispose);
    final config = SyncConfigController(engine: engine);
    addTearDown(config.dispose);
    await config.load();

    await tester.pumpWidget(MaterialApp(
      // v1.10.0 (WS2): screens read AppLocalizations — install the
      // same delegate set the production app uses.
      localizationsDelegates: flowTestDelegates,
      supportedLocales: flowTestLocales,
      
      home: Scaffold(
        body: Builder(
          builder: (context) => Center(
            child: FilledButton(
              onPressed: () => showDeviceForm(
                context,
                config: config,
                existing: DeviceConfig(
                  deviceId:
                      'BBBBBBB-CCCCCCC-DDDDDDD-EEEEEEE-FFFFFFF-GGGGGGG-HHHHHHH',
                  name: 'Laptop',
                  addresses: const ['dynamic'],
                  paused: false,
                  autoAcceptFolders: true,
                ),
              ),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    ));
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    expect(find.text('Always accept folders'), findsOneWidget);
    final toggle = tester.widget<SwitchListTile>(
      find.ancestor(
        of: find.text('Always accept folders'),
        matching: find.byType(SwitchListTile),
      ),
    );
    expect(toggle.value, isTrue);
  });
}
