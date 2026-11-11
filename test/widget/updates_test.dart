/// v1.11.4 (D28) / v1.12.0 rework — the About update surfaces:
///  * the About rows carry a "Check for update" button (no big card);
///  * pressing it opens the changelog-style dialog, which checks on open
///    and renders what the feed said (up to date / newer / honest failure);
///  * the button's label changes once an update has been found — by a
///    manual check OR the weekly auto-check — and the found state persists
///    across restarts;
///  * the weekly auto-check defaults OFF and only fires when enabled AND
///    due, silently (no dialog);
///  * the toggle lives in the dialog and persists.
library;

import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:syncthing_flow/app_version.dart';

import '../flow_l10n_test_support.dart';
import 'package:syncthing_flow/engine/engine_bridge.dart';
import 'package:syncthing_flow/engine/engine_controller.dart';
import 'package:syncthing_flow/engine/engine_state.dart';
import 'package:syncthing_flow/engine/sync_config_controller.dart';
import 'package:syncthing_flow/engine/update_check.dart';
import 'package:syncthing_flow/storage/sync_prefs.dart';
import 'package:syncthing_flow/ui/settings_screen.dart';
import 'package:syncthing_flow/ui/theme.dart';

class _SettingsBridge extends EngineBridge {
  final StreamController<EngineSnapshot> _stateCtrl =
      StreamController<EngineSnapshot>.broadcast();
  final StreamController<String> _logCtrl =
      StreamController<String>.broadcast();

  @override
  Stream<EngineSnapshot> get stateStream => _stateCtrl.stream;

  @override
  Stream<String> get logStream => _logCtrl.stream;

  @override
  Future<bool> ensureConfig() async => true;

  @override
  Future<BootstrapInfo> bootstrap() async => const BootstrapInfo(
        configExists: true,
        configDir: '/data/user/0/com.mackeos.syncflow/files',
        binaryPath: '/data/app/libsyncthing.so',
        abi: 'arm64-v8a',
      );

  @override
  Future<GuiConfigInfo> getConfigInfo() async =>
      const GuiConfigInfo(guiAddress: 'https://127.0.0.1:8384', apiKey: 'k');

  @override
  Future<String> getCertFingerprint() async => 'AA:BB';

  @override
  Future<EngineSnapshot> getEngineState() async =>
      const EngineSnapshot(status: EngineStatus.disabled);

  @override
  Future<NotificationPermissionInfo> getNotificationPermissionState() async =>
      const NotificationPermissionInfo(asked: true, granted: true, sdkInt: 34);

  @override
  Future<BatteryOptimizationState> getBatteryOptimizationState() async =>
      const BatteryOptimizationState(ignoring: true, sdkInt: 34);

  @override
  Future<String> getWebGuiUrl() async => 'https://127.0.0.1:8384';
}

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

http.Response _json(Object? body, {int status = 200}) => http.Response(
      jsonEncode(body),
      status,
      headers: {'content-type': 'application/json'},
    );

class _FakeClient extends http.BaseClient {
  _FakeClient(this._handler);
  final Future<http.Response> Function(Uri url) _handler;
  final List<Uri> requests = <Uri>[];

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    requests.add(request.url);
    final response = await _handler(request.url);
    return http.StreamedResponse(
      Stream.value(response.bodyBytes),
      response.statusCode,
      headers: response.headers,
    );
  }
}

Map<String, Object?> _newerRelease() => {
      // The fake feed must stay ONE STEP AHEAD of kAppVersion — it rides
      // the release train (bumped from v1.18.0 when 1.18.0 ships).
      'tag_name': 'v1.20.0',
      'name': 'Syncthing Flow v1.20.0',
      'published_at': '2026-10-31T00:00:00Z',
      'body': '## Notes\n- Web GUI in-app',
      'assets': [
        {
          'name': 'syncthing-flow-v1.20.032-universal-release.apk',
          'browser_download_url': 'https://example.com/apk',
          'digest': 'sha256:cafebabe',
        },
      ],
    };

const MethodChannel _kStorageChannel =
    MethodChannel('com.mackeos.syncflow/storage');

Future<void> _pump(
  WidgetTester tester,
  EngineController engine, {
  UpdateChecker? checker,
}) async {
  final appearance = AppearanceController(_MemoryStore());
  await tester.pumpWidget(
    MaterialApp(
      localizationsDelegates: flowTestDelegates,
      supportedLocales: flowTestLocales,
      theme: buildTheme(appearance.lightPalette),
      home: SettingsScreen(
        controller: engine,
        appearance: appearance,
        config: SyncConfigController(engine: engine),
        syncPrefs: SyncPrefsController(_MemoryStore()),
        updateChecker: checker,
      ),
    ),
  );
  await tester.pump(const Duration(milliseconds: 50));
}

Future<void> _scrollToUpdateButton(
  WidgetTester tester, {
  String anchor = 'Check for update',
}) async {
  await tester.scrollUntilVisible(
    find.text(anchor),
    200,
    scrollable: find.byType(Scrollable).first,
  );
  await tester.pump(const Duration(milliseconds: 50));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_kStorageChannel, null);
  });

  setUp(() {
    // The settings screen probes storage state on init.
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_kStorageChannel, (call) async {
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
    });
  });

  testWidgets('defaults: a button, not a card; nothing contacts the feed',
      (tester) async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final engine = EngineController(bridge: _SettingsBridge());
    addTearDown(engine.dispose);
    final client = _FakeClient((_) async => _json(_newerRelease()));
    await _pump(tester, engine, checker: UpdateChecker(client: client));
    await _scrollToUpdateButton(tester);

    expect(find.text('Check for update'), findsOneWidget);
    expect(find.text('Changelog'), findsOneWidget);
    expect(find.text('Updates'), findsNothing,
        reason: 'the big Updates card is retired in v1.12.0');
    expect(client.requests, isEmpty,
        reason: 'auto-check is OFF by default — nothing contacts the feed');
  });

  testWidgets(
      'manual check: pressing the button opens the dialog and checks on open',
      (tester) async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final engine = EngineController(bridge: _SettingsBridge());
    addTearDown(engine.dispose);
    final client = _FakeClient((_) async => _json(_newerRelease()));
    await _pump(tester, engine, checker: UpdateChecker(client: client));
    await _scrollToUpdateButton(tester);

    await tester.tap(find.text('Check for update'));
    await tester.pumpAndSettle();

    expect(find.text('Update available'), findsOneWidget);
    expect(find.text('v1.20.0'), findsOneWidget);
    expect(find.text('Syncthing Flow v1.20.0'), findsOneWidget);
    expect(find.text('Released 2026-10-31'), findsOneWidget);
    expect(find.text('cafebabe'), findsOneWidget);
    expect(find.textContaining('Web GUI in-app'), findsOneWidget);
    expect(find.text('Download APK'), findsOneWidget);
    // The weekly toggle lives in the dialog now.
    expect(find.text('Check for updates weekly'), findsOneWidget);

    await tester.tap(find.byTooltip('Close'));
    await tester.pumpAndSettle();
    // The About button reflects the found update.
    expect(find.text('v1.20.0 available'), findsOneWidget);
    // And the outcome persisted for the next start.
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getInt('updates.lastCheckMs'), isNotNull);
    expect(prefs.getString('updates.lastResultJson'), isNotNull);
  });

  testWidgets('manual check: up-to-date says so', (tester) async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final engine = EngineController(bridge: _SettingsBridge());
    addTearDown(engine.dispose);
    final client = _FakeClient(
      (_) async => _json({'tag_name': 'v1.11.4+23', 'name': 'x', 'assets': []}),
    );
    await _pump(tester, engine, checker: UpdateChecker(client: client));
    await _scrollToUpdateButton(tester);

    await tester.tap(find.text('Check for update'));
    await tester.pumpAndSettle();

    // Read from the constants: the current version moves every release.
    expect(
        find.textContaining('latest version ($kAppVersion)'),
        findsOneWidget);
  });

  testWidgets('manual check: a feed failure is reported, never faked',
      (tester) async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final engine = EngineController(bridge: _SettingsBridge());
    addTearDown(engine.dispose);
    final client = _FakeClient((_) async => _json({}, status: 404));
    await _pump(tester, engine, checker: UpdateChecker(client: client));
    await _scrollToUpdateButton(tester);

    await tester.tap(find.text('Check for update'));
    await tester.pumpAndSettle();

    expect(find.textContaining('did not go through'), findsOneWidget);
    expect(find.textContaining('404'), findsOneWidget);
    await tester.tap(find.byTooltip('Close'));
    await tester.pumpAndSettle();
    // A failed check does not fabricate a found state.
    expect(find.text('Check for update'), findsOneWidget);
  });

  testWidgets('auto-check fires silently and changes the button',
      (tester) async {
    final longAgo = DateTime.now()
        .subtract(const Duration(days: 8))
        .millisecondsSinceEpoch;
    SharedPreferences.setMockInitialValues(<String, Object>{
      'updates.autoCheckWeekly': true,
      'updates.lastCheckMs': longAgo,
    });
    final engine = EngineController(bridge: _SettingsBridge());
    addTearDown(engine.dispose);
    final client = _FakeClient((_) async => _json(_newerRelease()));
    await _pump(tester, engine, checker: UpdateChecker(client: client));
    await tester.pump(const Duration(milliseconds: 100));
    await _scrollToUpdateButton(tester, anchor: 'Changelog');

    expect(client.requests, isNotEmpty,
        reason: 'enabled + overdue → the silent check ran');
    expect(find.text('v1.20.0 available'), findsOneWidget,
        reason: 'the button reflects the auto-found update');
    expect(find.text('Update available'), findsNothing,
        reason: 'the auto-check never pops a dialog');
  });

  testWidgets('auto-check stays silent when not due', (tester) async {
    final yesterday = DateTime.now()
        .subtract(const Duration(days: 1))
        .millisecondsSinceEpoch;
    SharedPreferences.setMockInitialValues(<String, Object>{
      'updates.autoCheckWeekly': true,
      'updates.lastCheckMs': yesterday,
    });
    final engine = EngineController(bridge: _SettingsBridge());
    addTearDown(engine.dispose);
    final client = _FakeClient((_) async => _json(_newerRelease()));
    await _pump(tester, engine, checker: UpdateChecker(client: client));
    await tester.pump(const Duration(milliseconds: 100));
    await _scrollToUpdateButton(tester);

    expect(client.requests, isEmpty,
        reason: 'checked 1 day ago — the week is not over');
    expect(find.text('Check for update'), findsOneWidget);
  });

  testWidgets('a persisted found state changes the button without a check',
      (tester) async {
    final state = PersistedUpdateState(
      result: const UpdateCheckResult(
        feed: UpdateFeedInfo(version: '1.20.0'),
        isNewer: true,
        elapsedMs: 0,
      ),
      checkedAt: DateTime.now(),
    );
    SharedPreferences.setMockInitialValues(<String, Object>{
      'updates.lastResultJson': encodeUpdateState(state),
    });
    final engine = EngineController(bridge: _SettingsBridge());
    addTearDown(engine.dispose);
    final client = _FakeClient((_) async => _json(_newerRelease()));
    await _pump(tester, engine, checker: UpdateChecker(client: client));
    await _scrollToUpdateButton(tester, anchor: 'Changelog');

    expect(find.text('v1.20.0 available'), findsOneWidget);
    expect(client.requests, isEmpty,
        reason: 'restored state needs no network');
  });

  testWidgets('the weekly toggle persists from the dialog', (tester) async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final engine = EngineController(bridge: _SettingsBridge());
    addTearDown(engine.dispose);
    final client = _FakeClient((_) async => _json(_newerRelease()));
    await _pump(tester, engine, checker: UpdateChecker(client: client));
    await _scrollToUpdateButton(tester);

    await tester.tap(find.text('Check for update'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Check for updates weekly'));
    await tester.pumpAndSettle();

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getBool('updates.autoCheckWeekly'), isTrue);
  });
}
