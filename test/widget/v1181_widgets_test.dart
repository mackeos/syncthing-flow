/// v1.18.1 widget tests — regressions found on v1.18.0+31:
///
///  * "Require screen unlock is just not there" — the row existed on
///    SettingsScreen but the Home shell never handed the controller down
///    (the last wiring hop). The regression test pumps the REAL shell.
///  * The GUI-access error card ("Connection refused") stuck "once in a
///    while" — the bounded self-heal ladder must converge while the engine
///    is starting/active, and must NOT retry when the engine is off.
///  * The Libraries licenses page must open with the SAME header as the
///    Core page (full credit line) — the stock SDK page hardcoded
///    "Powered by Flutter" and cannot be changed.
library;

import 'dart:async';

import 'package:flutter/foundation.dart'
    show LicenseEntry, LicenseParagraph, LicenseRegistry;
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
import 'package:syncthing_flow/security/app_lock.dart';
import 'package:syncthing_flow/storage/sync_prefs.dart';
import 'package:syncthing_flow/ui/home_shell.dart';
import 'package:syncthing_flow/ui/licenses_screen.dart';
import 'package:syncthing_flow/ui/settings_screen.dart';
import 'package:syncthing_flow/ui/theme.dart';

import '../flow_l10n_test_support.dart';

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

class _FakeAuthenticator implements AppLockAuthenticator {
  const _FakeAuthenticator();

  @override
  Future<bool> canAuthenticate() async => true;

  @override
  Future<bool> authenticate(String localizedReason) async => true;
}

class _FakeBridge extends EngineBridge {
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

/// configGui fails [failuresLeft] times, then serves a loaded GUI state.
class _FlakyGuiClient extends _ScriptedClient {
  _FlakyGuiClient(this.failuresLeft);

  int failuresLeft;
  int calls = 0;

  @override
  Future<GuiAccessConfig> configGui() async {
    calls++;
    if (calls <= failuresLeft) {
      throw Exception('Cannot reach engine: Connection refused');
    }
    return const GuiAccessConfig(user: 'gui-user', passwordHash: 'h');
  }
}

EngineController _engine(SyncthingRestClient client) {
  return EngineController(
    bridge: _FakeBridge(),
    clientFactory: ({required guiAddress, required apiKey,
        pinnedCertSha256}) =>
        client,
  );
}

/// Tall surface so the lazy Settings/Licenses lists build every section
/// (below-the-fold sections are otherwise never constructed and the
/// finders would miss them — the same reason existing tests scroll).
Future<void> _tallSurface(WidgetTester tester) async {
  await tester.binding.setSurfaceSize(const Size(800, 6000));
  addTearDown(() => tester.binding.setSurfaceSize(null));
}

class _FakeLicenseEntry extends LicenseEntry {
  _FakeLicenseEntry(this.packages, this.paragraphs);

  @override
  final List<String> packages;
  @override
  final List<LicenseParagraph> paragraphs;
}

void main() {
  testWidgets('shell wiring: the REAL HomeShell hands the app-lock '
      'controller to Settings (regression: the row never '
      'rendered on device)', (tester) async {
    final engine = _engine(_ScriptedClient());
    addTearDown(engine.dispose);
    await engine.bootstrap();
    final dashboard = DashboardController(engine: engine);
    addTearDown(dashboard.dispose);
    final config = SyncConfigController(engine: engine);
    addTearDown(config.dispose);
    final files = FilesController(
        engine: engine, config: config, dashboard: dashboard);
    addTearDown(files.dispose);
    final appearance = AppearanceController(_MemoryStore());
    addTearDown(appearance.dispose);
    final prefs = SyncPrefsController(_MemoryStore());
    addTearDown(prefs.dispose);
    final lock = AppLockController(
        store: _MemoryStore(), authenticator: _FakeAuthenticator());
    addTearDown(lock.dispose);

    await _tallSurface(tester);
    await tester.pumpWidget(MaterialApp(
      localizationsDelegates: flowTestDelegates,
      supportedLocales: flowTestLocales,
      theme: buildTheme(appearance.lightPalette),
      home: HomeShell(
        appearance: appearance,
        syncPrefs: prefs,
        engine: engine,
        dashboard: dashboard,
        config: config,
        files: files,
        appLock: lock,
      ),
    ));
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pump(const Duration(milliseconds: 50));

    // Settings is the fourth tab of the shell's IndexedStack. No
    // pumpAndSettle anywhere here: the Status tab keeps a one-second
    // uptime ticker mounted (IndexedStack), and the tab flip runs the
    // settle-path status probes whose recheck ladder we burn with
    // bounded pumps instead.
    await tester.tap(find.text('Settings'));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 3));
    await tester.pump(const Duration(seconds: 6));
    await tester.pump(const Duration(milliseconds: 50));

    expect(find.text('Require screen unlock'), findsOneWidget,
        reason: 'the v1.18.0 wiring gap is closed: the shell passes the '
            'controller down and the row renders on the real shell');
  });

  testWidgets('GUI access: transient refusal self-heals while the engine '
      'is active (no manual Retry)', (tester) async {
    final bridge = _FakeBridge();
    final client = _FlakyGuiClient(2);
    final engine = EngineController(
      bridge: bridge,
      clientFactory: ({required guiAddress, required apiKey,
          pinnedCertSha256}) =>
          client,
    );
    addTearDown(engine.dispose);
    await engine.bootstrap();
    await engine.refreshRestInfo();
    final config = SyncConfigController(engine: engine);
    addTearDown(config.dispose);
    final appearance = AppearanceController(_MemoryStore());
    addTearDown(appearance.dispose);
    final prefs = SyncPrefsController(_MemoryStore());
    addTearDown(prefs.dispose);

    await _tallSurface(tester);
    await tester.pumpWidget(MaterialApp(
      localizationsDelegates: flowTestDelegates,
      supportedLocales: flowTestLocales,
      home: SettingsScreen(
        controller: engine,
        appearance: appearance,
        config: config,
        syncPrefs: prefs,
      ),
    ));
    await tester.pump(const Duration(milliseconds: 50));

    // The device path that exposes the bug: the engine flips to STARTING
    // (its Web-GUI listener comes up a beat later) and the Settings
    // screen re-reads through the becameRunning heal. STARTING, not
    // ACTIVE, deliberately: an active+authenticated engine arms
    // SyncConfigController's 5 s poll timer, which a widget test cannot
    // dispose — and STARTING is exactly where the real race lives.
    bridge.stateCtrl
        .add(const EngineSnapshot(status: EngineStatus.starting));
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.textContaining('Connection refused'), findsOneWidget,
        reason: 'the honest error card shows first');

    // The bounded ladder: 1 s, then 3 s — the third attempt (the first
    // retry is call 2, the second retry is call 3) succeeds. Burn the
    // FULL ladder window (1+3+6 s) with explicit pumps so no timer can
    // outlive the test regardless of microtask ordering.
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pump(const Duration(seconds: 3));
    await tester.pump(const Duration(seconds: 6));
    await tester.pump(const Duration(milliseconds: 50));

    expect(find.textContaining('Connection refused'), findsNothing);
    expect(find.text('gui-user'), findsOneWidget,
        reason: 'the username field prefills from the healed read');
    expect(client.calls, 3);
  });

  testWidgets('GUI access: a stopped engine does NOT background-retry '
      '(the error card stays honest and static)', (tester) async {
    final bridge = _FakeBridge();
    final client = _FlakyGuiClient(99);
    final engine = EngineController(
      bridge: bridge,
      clientFactory: ({required guiAddress, required apiKey,
          pinnedCertSha256}) =>
          client,
    );
    addTearDown(engine.dispose);
    await engine.bootstrap();
    await engine.refreshRestInfo();
    final config = SyncConfigController(engine: engine);
    addTearDown(config.dispose);
    final appearance = AppearanceController(_MemoryStore());
    addTearDown(appearance.dispose);
    final prefs = SyncPrefsController(_MemoryStore());
    addTearDown(prefs.dispose);

    await _tallSurface(tester);
    await tester.pumpWidget(MaterialApp(
      localizationsDelegates: flowTestDelegates,
      supportedLocales: flowTestLocales,
      home: SettingsScreen(
        controller: engine,
        appearance: appearance,
        config: config,
        syncPrefs: prefs,
      ),
    ));
    await tester.pump(const Duration(milliseconds: 50));

    // The engine was seen starting (one read fires through the heal),
    // the ladder exhausts itself, then the engine STOPS: a manual Retry
    // must perform exactly ONE read — no background ladder while the
    // engine is disabled.
    bridge.stateCtrl
        .add(const EngineSnapshot(status: EngineStatus.starting));
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.textContaining('Connection refused'), findsOneWidget);
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 3));
    await tester.pump(const Duration(seconds: 6));
    await tester.pump(const Duration(milliseconds: 50));
    expect(client.calls, 4, reason: 'one read + the three ladder steps');

    bridge.stateCtrl
        .add(const EngineSnapshot(status: EngineStatus.disabled));
    await tester.pump(const Duration(milliseconds: 50));
    await tester.tap(find.text('Retry'));
    await tester.pump(const Duration(milliseconds: 50));
    expect(client.calls, 5);

    // Advance past where a ladder WOULD run: nothing retries while off.
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 3));
    await tester.pump(const Duration(seconds: 6));
    await tester.pump(const Duration(milliseconds: 50));

    expect(client.calls, 5,
        reason: 'engine off is terminal — the manual retry ran once, no '
            'background ladder');
    expect(find.textContaining('Connection refused'), findsOneWidget);
  });

  testWidgets('Libraries page: header parallel to Core (full credit '
      'line, not the SDK "Powered by Flutter"), registry-backed list',
      (tester) async {
    LicenseRegistry.addLicense(() => Stream<LicenseEntry>.fromIterable([
          _FakeLicenseEntry(['pkg_alpha', 'pkg_beta'], [
            const LicenseParagraph('Apache-style first paragraph.', 0),
            const LicenseParagraph('Indented second paragraph.', 1),
          ]),
        ]));
    await _tallSurface(tester);
    await tester.pumpWidget(MaterialApp(
      localizationsDelegates: flowTestDelegates,
      supportedLocales: flowTestLocales,
      home: const LicensesScreen(textOverrides: {
        kSyncthingLicenseAsset: 'ENGINE LICENSE TEXT',
        kFlutterLicenseAsset: 'FLUTTER LICENSE TEXT',
        kGoLicenseAsset: 'GO LICENSE TEXT',
      }),
    ));
    await tester.pumpAndSettle();

    await tester.tap(find.text('View all library licenses'));
    await tester.pumpAndSettle();

    // The Libraries AppBar carries the tier title; the page opens with the
    // SAME header block as the Core page: app name, version, full credit.
    expect(find.text('Libraries'), findsWidgets);
    expect(find.text('Syncthing Flow'), findsWidgets);
    expect(
        find.textContaining('Powered by Syncthing · Built with Flutter',
            skipOffstage: false),
        findsNWidgets(2),
        reason: 'Core page (below in the stack, offstage once covered) + '
            'Libraries page both carry the full credit line');
    // The registry entry renders as a package card.
    expect(find.text('pkg_alpha, pkg_beta'), findsOneWidget);
    // The stock "Powered by Flutter" is not a standalone line here: the
    // only powered-by text is the full credit line.
    expect(find.text('Powered by Flutter'), findsNothing);
  });
}
