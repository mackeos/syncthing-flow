/// v1.18.0 widget tests: the app lock gate and its Settings row.
///
/// The gate must cover the navigator while locked, open only on a
/// successful credential check, stay up on failure, and explain itself on
/// a device without a screen lock. The Settings row must refuse to arm
/// when the credential check fails (the toggle only sticks on success).
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:syncthing_flow/engine/engine_bridge.dart';
import 'package:syncthing_flow/engine/engine_controller.dart';
import 'package:syncthing_flow/engine/engine_state.dart';
import 'package:syncthing_flow/engine/rest_client.dart';
import 'package:syncthing_flow/engine/sync_models.dart';
import 'package:syncthing_flow/engine/sync_config_controller.dart';
import 'package:syncthing_flow/main.dart';
import 'package:syncthing_flow/security/app_lock.dart';
import 'package:syncthing_flow/storage/sync_prefs.dart';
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
  _FakeAuthenticator({this.canOk = true, this.authOk = true});

  bool canOk;
  bool authOk;
  int authCalls = 0;

  @override
  Future<bool> canAuthenticate() async => canOk;

  @override
  Future<bool> authenticate(String localizedReason) async {
    authCalls++;
    return authOk;
  }
}

// Minimal engine harness so the Settings row test runs against the real
// SettingsScreen (same pattern as v1170_widgets_test.dart).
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

void main() {
  testWidgets('gate: enabled + locked covers the child until a successful '
      'credential check', (tester) async {
    final store = _MemoryStore()..values[AppLockController.kStoreKey] = 1;
    final auth = _FakeAuthenticator(authOk: true);
    final lock = AppLockController(store: store, authenticator: auth);
    expect(lock.locked, isTrue, reason: 'cold start with the toggle on');

    await tester.pumpWidget(MaterialApp(
      localizationsDelegates: flowTestDelegates,
      supportedLocales: flowTestLocales,
      home: AppLockGate(
        controller: lock,
        child: const Text('SECRET CONTENT'),
      ),
    ));
    await tester.pumpAndSettle();

    expect(find.text('SECRET CONTENT'), findsOneWidget,
        reason: 'v1.19.0: the child stays MOUNTED under the overlay — '
            'the old swap disposed it here');
    expect(find.byWidgetPredicate(
        (w) => w is ModalBarrier && w.dismissible == false), findsNWidgets(2),
        reason: 'the gate barrier sits above the child (the second '
            'non-dismissible barrier is the home route\'s own)');
    expect(find.text('Unlock'), findsOneWidget);
    expect(find.text('Locked'), findsOneWidget);

    await tester.tap(find.text('Unlock'));
    await tester.pumpAndSettle();

    expect(find.text('SECRET CONTENT'), findsOneWidget);
    expect(find.text('Locked'), findsNothing);
    expect(auth.authCalls, 1);
  });

  testWidgets('gate: a failed credential check keeps the lock screen up',
      (tester) async {
    final store = _MemoryStore()..values[AppLockController.kStoreKey] = 1;
    final auth = _FakeAuthenticator(authOk: false);
    final lock = AppLockController(store: store, authenticator: auth);

    await tester.pumpWidget(MaterialApp(
      localizationsDelegates: flowTestDelegates,
      supportedLocales: flowTestLocales,
      home: AppLockGate(
        controller: lock,
        child: const Text('SECRET CONTENT'),
      ),
    ));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Unlock'));
    await tester.pumpAndSettle();

    expect(find.text('SECRET CONTENT'), findsOneWidget,
        reason: 'the child stays mounted under the overlay (v1.19.0) — '
            'covered by the gate barrier');
    expect(find.text('Unlock'), findsOneWidget);
    expect(find.text('Locked'), findsOneWidget,
        reason: 'a failed check keeps the gate up');
  });

  testWidgets('gate: disabled controller never renders the lock screen',
      (tester) async {
    final lock =
        AppLockController(store: _MemoryStore(), authenticator: _FakeAuthenticator());
    expect(lock.enabled, isFalse);

    await tester.pumpWidget(MaterialApp(
      localizationsDelegates: flowTestDelegates,
      supportedLocales: flowTestLocales,
      home: AppLockGate(
        controller: lock,
        child: const Text('SECRET CONTENT'),
      ),
    ));
    await tester.pumpAndSettle();

    expect(find.text('SECRET CONTENT'), findsOneWidget);
    expect(find.text('Unlock'), findsNothing);
  });

  testWidgets('gate: a device without a screen lock shows the honest hint '
      'instead of an unlock button', (tester) async {
    final store = _MemoryStore()..values[AppLockController.kStoreKey] = 1;
    final auth = _FakeAuthenticator(canOk: false);
    final lock = AppLockController(store: store, authenticator: auth);

    await tester.pumpWidget(MaterialApp(
      localizationsDelegates: flowTestDelegates,
      supportedLocales: flowTestLocales,
      home: AppLockGate(
        controller: lock,
        child: const Text('SECRET CONTENT'),
      ),
    ));
    await tester.pumpAndSettle();

    expect(find.text('Unlock'), findsNothing);
    expect(find.textContaining('No device screen lock found'),
        findsOneWidget);
  });

  testWidgets('settings row: the toggle only sticks when the arming '
      'credential check succeeds', (tester) async {
    final engine = EngineController(
      bridge: _FakeBridge(),
      clientFactory: ({required guiAddress, required apiKey,
          pinnedCertSha256}) =>
          _ScriptedClient(),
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
    final auth = _FakeAuthenticator(authOk: false);
    final lock = AppLockController(store: _MemoryStore(), authenticator: auth);
    addTearDown(lock.dispose);

    await tester.pumpWidget(MaterialApp(
      localizationsDelegates: flowTestDelegates,
      supportedLocales: flowTestLocales,
      home: SettingsScreen(
        controller: engine,
        appearance: appearance,
        config: config,
        syncPrefs: prefs,
        appLock: lock,
      ),
    ));
    await tester.pump(const Duration(milliseconds: 50));

    await tester.scrollUntilVisible(
      find.text('Require screen unlock'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();

    // Arming runs a live credential check first — a failed check keeps
    // the toggle off.
    await tester.tap(find.text('Require screen unlock'));
    await tester.pumpAndSettle();
    expect(lock.enabled, isFalse);
    expect(auth.authCalls, 1);
  });
}
