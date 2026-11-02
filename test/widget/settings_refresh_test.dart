/// v1.11.1 regression tests: settings status tiles must not freeze values
/// captured at app cold start.
///
/// Regression on v1.11.0+19 (fresh install): the home shell mounts every
/// tab inside an IndexedStack, so SettingsScreen's initState ran at app
/// launch — BEFORE first-run onboarding generated the engine config. The
/// Web GUI tile captured `noConfig` ("config.xml does not exist yet") and
/// never re-read, and the notification-permission tile showed "not
/// granted" even though the permission had been granted (its state was
/// also read exactly once). These tests pin the three heal paths:
///   1. the tab becoming visible again (didUpdateWidget isCurrentTab flip),
///   2. the engine transitioning into STARTING/ACTIVE (config exists by
///      definition from that moment on),
///   3. the manual Retry button rendered inside the error branch.
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../flow_l10n_test_support.dart';
import 'package:syncthing_flow/engine/engine_bridge.dart';
import 'package:syncthing_flow/engine/engine_controller.dart';
import 'package:syncthing_flow/engine/engine_state.dart';
import 'package:syncthing_flow/engine/sync_config_controller.dart';
import 'package:syncthing_flow/storage/sync_prefs.dart';
import 'package:syncthing_flow/ui/settings_screen.dart';
import 'package:syncthing_flow/ui/theme.dart';

/// In-memory AppearanceStore double (same shape as the per-file stores the
/// other widget tests define; private classes cannot be shared).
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

/// Bridge whose Web GUI read fails with the exact field-reported error
/// until the config becomes available; counts every read.
class _NoConfigBridge extends EngineBridge {
  bool configReady = false;
  int webGuiReads = 0;

  @override
  Future<String> getWebGuiUrl() async {
    webGuiReads++;
    if (!configReady) {
      throw PlatformExceptionWithCode(
        'noConfig',
        'config.xml does not exist yet',
      );
    }
    return 'https://127.0.0.1:8384';
  }
}

const String _kErrorText = 'config.xml does not exist yet';
const String _kHealedUrl = 'https://127.0.0.1:8384';

/// The Web GUI section sits below the fold in the default test viewport
/// and the settings list is a lazy ListView — drag until the finder is
/// actually built and visible.
Future<void> _scrollTo(WidgetTester tester, Finder finder) async {
  await tester.scrollUntilVisible(
    finder,
    200,
    scrollable: find.byType(Scrollable).first,
  );
  await tester.pump(const Duration(milliseconds: 50));
}

Future<void> _pumpScreen(
  WidgetTester tester,
  EngineController engine, {
  required bool isCurrentTab,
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
        isCurrentTab: isCurrentTab,
      ),
    ),
  );
  await tester.pump(const Duration(milliseconds: 50));
}

void main() {
  testWidgets(
    'tab becomes visible: stale noConfig Web GUI error heals (IndexedStack path)',
    (tester) async {
      final bridge = _NoConfigBridge();
      final engine = EngineController(bridge: bridge);
      addTearDown(engine.dispose);

      // Cold start: settings tab not yet visible; the read fails and the
      // captured error must render together with the Retry affordance.
      await _pumpScreen(tester, engine, isCurrentTab: false);
      expect(bridge.webGuiReads, 1);
      await _scrollTo(tester, find.textContaining(_kErrorText));
      expect(find.textContaining(_kErrorText), findsOneWidget);
      expect(find.text('Retry'), findsOneWidget);

      // The config appears (onboarding ran generate) and the user switches
      // back to the settings tab — the tile must re-read and recover.
      bridge.configReady = true;
      await _pumpScreen(tester, engine, isCurrentTab: true);
      await tester.pump(const Duration(milliseconds: 50));
      expect(bridge.webGuiReads, 2);
      await _scrollTo(tester, find.text(_kHealedUrl));
      expect(find.text(_kHealedUrl), findsOneWidget);
      expect(find.textContaining(_kErrorText), findsNothing);
    },
  );

  testWidgets(
    'engine becomes ACTIVE: stale noConfig Web GUI error heals without a tab flip',
    (tester) async {
      final bridge = _NoConfigBridge();
      final engine = EngineController(bridge: bridge);
      addTearDown(engine.dispose);

      await _pumpScreen(tester, engine, isCurrentTab: true);
      expect(bridge.webGuiReads, 1);
      await _scrollTo(tester, find.textContaining(_kErrorText));
      expect(find.textContaining(_kErrorText), findsOneWidget);

      // Onboarding completed, engine started: the controller published the
      // ACTIVE transition. The screen listens and must re-read exactly once.
      bridge.configReady = true;
      engine.engineState = const EngineSnapshot(status: EngineStatus.active);
      engine.notifyListeners();
      await tester.pump(const Duration(milliseconds: 50));
      expect(bridge.webGuiReads, 2);
      await _scrollTo(tester, find.text(_kHealedUrl));
      expect(find.text(_kHealedUrl), findsOneWidget);
    },
  );

  testWidgets(
    'controller noise (log lines / repeated notify) does not spam re-reads',
    (tester) async {
      final bridge = _NoConfigBridge();
      final engine = EngineController(bridge: bridge);
      addTearDown(engine.dispose);

      await _pumpScreen(tester, engine, isCurrentTab: true);
      expect(bridge.webGuiReads, 1);

      // Repeated notifications with an UNCHANGED status must not re-read.
      engine.engineState = const EngineSnapshot(status: EngineStatus.unknown);
      engine.notifyListeners();
      engine.notifyListeners();
      engine.notifyListeners();
      await tester.pump(const Duration(milliseconds: 50));
      expect(bridge.webGuiReads, 1);

      // A transition into ERROR must not re-read either (config cannot
      // have appeared because of a crash).
      engine.engineState = const EngineSnapshot(
        status: EngineStatus.error,
        detail: 'engine crashed with exit code 1',
      );
      engine.notifyListeners();
      await tester.pump(const Duration(milliseconds: 50));
      expect(bridge.webGuiReads, 1);
    },
  );

  testWidgets('Retry button inside the error branch re-reads the Web GUI URL',
      (tester) async {
    final bridge = _NoConfigBridge();
    final engine = EngineController(bridge: bridge);
    addTearDown(engine.dispose);

    await _pumpScreen(tester, engine, isCurrentTab: true);
    await _scrollTo(tester, find.text('Retry'));
    expect(find.textContaining(_kErrorText), findsOneWidget);

    bridge.configReady = true;
    await tester.tap(find.text('Retry'));
    await tester.pump(const Duration(milliseconds: 50));
    expect(bridge.webGuiReads, 2);
    await _scrollTo(tester, find.text(_kHealedUrl));
    expect(find.text(_kHealedUrl), findsOneWidget);
  });
}
