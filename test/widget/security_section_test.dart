/// v1.13.0 widget tests — the Settings › Security section (GUI credentials)
/// and the connection-details sheet's full-width Web GUI button.
///
/// Harness mirrors the v1.11.3 widget suite: bridge doubles with plain
/// broadcast streams (real EventChannel round-trips never complete in the
/// fake-async zone) + a MockClient-backed REST client injected through the
/// EngineController's client factory.
library;

import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../flow_l10n_test_support.dart';
import 'package:syncthing_flow/engine/engine_bridge.dart';
import 'package:syncthing_flow/engine/engine_controller.dart';
import 'package:syncthing_flow/engine/engine_state.dart';
import 'package:syncthing_flow/engine/rest_client.dart';
import 'package:syncthing_flow/storage/sync_prefs.dart';
import 'package:syncthing_flow/ui/app_icon.dart';
import 'package:syncthing_flow/ui/settings_screen.dart';
import 'package:syncthing_flow/ui/status_screen.dart';
import 'package:syncthing_flow/ui/theme.dart';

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

const MethodChannel _kStorageChannel =
    MethodChannel('com.mackeos.syncflow/storage');

void _mockStorageChannel(WidgetTester tester) {
  tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
    _kStorageChannel,
    (call) async {
      switch (call.method) {
        case 'hasStorageAccess':
          return {'granted': true};
        case 'appStorageDir':
          return {'path': '/data/user/0/com.mackeos.syncflow/files'};
        case 'requestStorageAccess':
          return {'granted': true};
        default:
          return null;
      }
    },
  );
}

/// Bridge double with an existing configuration (the REST client gets built
/// from the factory below).
class _SecBridge extends EngineBridge {
  final stateCtrl = StreamController<EngineSnapshot>.broadcast();
  final logCtrl = StreamController<String>.broadcast();

  @override
  Future<BootstrapInfo> bootstrap() async => const BootstrapInfo(
        configExists: true,
        configDir: '/data/user/0/com.mackeos.syncflow/files',
        binaryPath: '/native/lib/libsyncthing.so',
        abi: 'arm64-v8a',
      );

  @override
  Future<bool> ensureConfig() async => true;

  @override
  Future<GuiConfigInfo> getConfigInfo() async =>
      const GuiConfigInfo(guiAddress: '127.0.0.1:8384', apiKey: 'test-key');

  @override
  Future<String> getCertFingerprint() async => 'AA:BB';

  @override
  Future<EngineSnapshot> getEngineState() async =>
      EngineSnapshot(status: EngineStatus.init);

  @override
  Stream<EngineSnapshot> get stateStream => stateCtrl.stream;

  @override
  Stream<String> get logStream => logCtrl.stream;

  @override
  Future<NotificationPermissionInfo> getNotificationPermissionState() async =>
      const NotificationPermissionInfo(asked: true, granted: true, sdkInt: 34);

  @override
  Future<BatteryOptimizationState> getBatteryOptimizationState() async =>
      const BatteryOptimizationState(ignoring: true, sdkInt: 34);

  @override
  Future<String> getWebGuiUrl() async => 'https://127.0.0.1:8384/';
}

/// Captures PATCH bodies and mirrors the engine's config state, so GETs
/// reflect exactly what the app has written (the real engine does the same,
/// verified).
class _GuiCapture {
  final List<Map<String, Object?>> patches = [];
  String user = '';
  String password = '';

  static const String _simulatedHash =
      r'$2a$10$BLdHVRawpiPAUvEPBS3y6O/IwMbuNZNMyUBpL50cMKgX9HRir7jte';

  String get _guiJson => jsonEncode({
        'enabled': true,
        'address': '127.0.0.1:8384',
        'user': user,
        'password': password.isEmpty ? '' : _simulatedHash,
        'authMode': 'static',
        'useTLS': false,
        'apiKey': 'k',
        'theme': 'default',
        'sendBasicAuthPrompt': false,
        'sessionCookieDurationS': 604800,
      });

  SyncthingRestClientFactory factory() => ({
        required String guiAddress,
        required String apiKey,
        required String? pinnedCertSha256,
      }) {
        return SyncthingRestClient(
          guiAddress: guiAddress,
          apiKey: apiKey,
          pinnedCertSha256: pinnedCertSha256,
          client: MockClient((req) async {
            if (req.url.path == '/rest/noauth/health') {
              return http.Response('{"status":"OK"}', 200);
            }
            if (req.url.path == '/rest/system/version') {
              return http.Response(
                '{"version":"v2.1.7","codename":"c","os":"android",'
                '"arch":"arm64","longVersion":"x"}',
                200,
              );
            }
            if (req.url.path == '/rest/system/status') {
              return http.Response(
                '{"myID":"AAAAAAA-BBBBBBB-CCCCCCC-DDDDDDD-EEEEEEE-FFFFFFF-GGGGGGG-HHHHHHH"}',
                200,
              );
            }
            if (req.url.path == '/rest/config/gui') {
              if (req.method == 'PATCH') {
                final body =
                    (jsonDecode(req.body) as Map).cast<String, Object?>();
                patches.add(body);
                if (body['user'] is String) user = body['user'] as String;
                if (body['password'] is String) {
                  password = body['password'] as String;
                }
                return http.Response('', 200);
              }
              return http.Response(_guiJson, 200);
            }
            return http.Response('{}', 404);
          }),
        );
      };
}

Future<EngineController> _makeController(WidgetTester tester,
    _SecBridge bridge, SyncthingRestClientFactory factory) async {
  final controller = EngineController(bridge: bridge, clientFactory: factory);
  final bootstrap = controller.bootstrap();
  await tester.pump();
  await bootstrap;
  await tester.pump();
  return controller;
}

Future<void> _pumpSettings(WidgetTester tester, EngineController engine) async {
  // Tall surface: the whole lazy list is built and hittable, so tests
  // interact directly instead of fighting viewport edges.
  tester.view.physicalSize = const Size(800, 3000);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  final appearance = AppearanceController(_MemoryStore());
  await tester.pumpWidget(
    MaterialApp(
      localizationsDelegates: flowTestDelegates,
      supportedLocales: flowTestLocales,
      theme: buildTheme(appearance.lightPalette),
      home: SettingsScreen(
        controller: engine,
        appearance: appearance,
        syncPrefs: SyncPrefsController(_MemoryStore()),
        isCurrentTab: true,
      ),
    ),
  );
  await tester.pump(const Duration(milliseconds: 50));
}

Future<void> _scrollTo(WidgetTester tester, Finder finder) async {
  // The settings list is a LAZY ListView: off-screen sections are not
  // built, so a plain finder cannot resolve. Drag the list until the
  // finder builds, then finish with ensureVisible for a hittable position
  // (drag-until-visible alone parks the target under the app bar).
  for (var attempt = 0; attempt < 15; attempt++) {
    try {
      await tester.ensureVisible(finder);
      await tester.pump(const Duration(milliseconds: 100));
      return;
    } on StateError {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }
  fail('scroll target never appeared: $finder');
}

/// The Security controls sit deep in the lazy settings list — every
/// interaction target must be individually scrolled into view.
Future<void> _scrollEach(WidgetTester tester, List<Finder> targets) async {
  for (final t in targets) {
    try {
      await _scrollTo(tester, t);
    } catch (_) {
      // Already visible (scrollUntilVisible throws when it cannot find it).
    }
    await tester.pump(const Duration(milliseconds: 50));
  }
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  testWidgets('Security section renders the off state with the form',
      (tester) async {
    _mockStorageChannel(tester);
    final capture = _GuiCapture();
    final engine = await _makeController(
        tester, _SecBridge(), capture.factory());
    await _pumpSettings(tester, engine);

    final status = find.text('GUI protection is off');
    await _scrollTo(tester, status);
    expect(status, findsOneWidget);
    expect(find.text('Username'), findsOneWidget);
    expect(find.text('Save credentials'), findsOneWidget);
    // Nothing to remove while protection is off.
    expect(find.text('Remove'), findsNothing);
    engine.dispose();
  });

  testWidgets('Save sends the typed credentials and confirms',
      (tester) async {
    _mockStorageChannel(tester);
    final capture = _GuiCapture();
    final engine = await _makeController(
        tester, _SecBridge(), capture.factory());
    await _pumpSettings(tester, engine);
    await _scrollEach(tester, [
      find.text('Username'),
      find.text('Save credentials'),
    ]);

    await tester.enterText(find.widgetWithText(TextField, 'Username'), 'gui-user');
    await tester.enterText(
        find.widgetWithText(TextField, 'Password'), 'pw-123');
    await tester.enterText(
        find.widgetWithText(TextField, 'Confirm password'), 'pw-123');
    await tester.pump();
    await _scrollTo(tester, find.text('Save credentials'));
    await tester.tap(find.text('Save credentials'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(capture.patches, [
      {'user': 'gui-user', 'password': 'pw-123'},
    ]);
    expect(find.text('GUI credentials saved'), findsOneWidget);
    expect(find.text('GUI protection is on — user gui-user'), findsOneWidget);
    engine.dispose();
  });

  testWidgets('Mismatched confirmation blocks the save with a visible reason',
      (tester) async {
    _mockStorageChannel(tester);
    final capture = _GuiCapture();
    final engine = await _makeController(
        tester, _SecBridge(), capture.factory());
    await _pumpSettings(tester, engine);
    await _scrollEach(tester, [
      find.text('Username'),
      find.text('Save credentials'),
    ]);

    await tester.enterText(find.widgetWithText(TextField, 'Username'), 'gui-user');
    await tester.enterText(
        find.widgetWithText(TextField, 'Password'), 'pw-123');
    await tester.enterText(
        find.widgetWithText(TextField, 'Confirm password'), 'nope');
    await tester.pump();
    await _scrollTo(tester, find.text('Save credentials'));
    await tester.tap(find.text('Save credentials'), warnIfMissed: false);
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.text('Passwords do not match'), findsOneWidget);
    expect(capture.patches, isEmpty);
    engine.dispose();
  });

  testWidgets('With protection on, saving a blank password keeps the '
      'stored hash (no password key on the wire)', (tester) async {
    _mockStorageChannel(tester);
    final capture = _GuiCapture();
    // The double starts "on": patch a user first, then rebuild a fresh
    final engine = await _makeController(
        tester, _SecBridge(), capture.factory());
    await _pumpSettings(tester, engine);
    await _scrollEach(tester, [
      find.text('Username'),
      find.text('Save credentials'),
    ]);
    await tester.enterText(
        find.widgetWithText(TextField, 'Username'), 'gui-user');
    await tester.enterText(
        find.widgetWithText(TextField, 'Password'), 'pw-123');
    await tester.enterText(
        find.widgetWithText(TextField, 'Confirm password'), 'pw-123');
    await tester.tap(find.text('Save credentials'), warnIfMissed: false);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('GUI protection is on — user gui-user'), findsOneWidget);

    // Now change ONLY the username: blank password must omit the key.
    await tester.enterText(find.widgetWithText(TextField, 'Username'), 'renamed');
    await tester.pump();
    await _scrollTo(tester, find.text('Save credentials'));
    await tester.tap(find.text('Save credentials'), warnIfMissed: false);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(capture.patches.last, {'user': 'renamed'});
    expect(find.text('GUI protection is on — user renamed'), findsOneWidget);
    engine.dispose();
  });

  testWidgets('Remove asks first, then clears both credentials',
      (tester) async {
    _mockStorageChannel(tester);
    final capture = _GuiCapture();
    final engine = await _makeController(
        tester, _SecBridge(), capture.factory());
    await _pumpSettings(tester, engine);
    await _scrollEach(tester, [
      find.text('Username'),
      find.text('Save credentials'),
    ]);

    // Enable protection first.
    await tester.enterText(find.widgetWithText(TextField, 'Username'), 'gui-user');
    await tester.enterText(
        find.widgetWithText(TextField, 'Password'), 'pw-123');
    await tester.enterText(
        find.widgetWithText(TextField, 'Confirm password'), 'pw-123');
    await tester.tap(find.text('Save credentials'), warnIfMissed: false);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    // Remove → confirm dialog → confirm.
    await _scrollTo(tester, find.text('Remove'));
    await tester.tap(find.widgetWithText(OutlinedButton, 'Remove'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('Remove GUI protection?'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Remove'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(capture.patches.last, {'user': '', 'password': ''});
    // The first save's snackbar holds the queue for its 4s fake-time
    // lifetime — let it retire before expecting the remove confirmation.
    await tester.pump(const Duration(seconds: 4));
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.text('GUI protection removed'), findsOneWidget);
    expect(find.text('GUI protection is off'), findsOneWidget);
    engine.dispose();
  });

  testWidgets('Connection-details sheet ends with the full-width '
      'in-app Web GUI button', (tester) async {
    _mockStorageChannel(tester);
    final capture = _GuiCapture();
    final bridge = _SecBridge();
    final engine = await _makeController(tester, bridge, capture.factory());
    bridge.stateCtrl.add(const EngineSnapshot(status: EngineStatus.active));
    await tester.pump(const Duration(milliseconds: 100));
    final appearance = AppearanceController(_MemoryStore());
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: flowTestDelegates,
        supportedLocales: flowTestLocales,
        theme: buildTheme(appearance.lightPalette),
        home: StatusScreen(controller: engine, animateRing: false),
      ),
    );
    await tester.pump(const Duration(milliseconds: 50));

    // Open the connection details sheet (the app-bar info action).
    // AppIcons are HugeIcons glyph data, not IconData — match by glyph.
    await tester.tap(find.byWidgetPredicate(
      (w) => w is AppIcon && identical(w.glyph, AppIcons.info),
    ));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    final button = find.widgetWithText(FilledButton, 'Open Web GUI');
    expect(button, findsOneWidget);
    // Full width: the button spans the sheet minus the 16px paddings.
    // Full width = the whole sheet content row (Material 3 caps the sheet
    // at 640 logical px on the 800-wide test surface; minus the 16px
    // paddings the button spans ~608 — clearly one full row, not half).
    final width = tester.getSize(button).width;
    expect(width, greaterThan(560));
    engine.dispose();
  });
}
