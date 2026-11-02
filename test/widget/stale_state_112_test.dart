/// v1.11.2 regression tests: permission-like native state must converge on
/// its own — no tab flips, no replayed dialogs.
///
/// Regression on v1.11.1+20 (fresh install):
///   1. The battery-optimization card kept its pre-grant value after the
///      system dialog was answered; only switching to another tab and back
///      updated it. Root cause: the post-request re-read ran exactly once,
///      two seconds after the request returned — i.e. before the user had
///      even answered the dialog, and before the OS had committed the
///      exemption. Fixed with the bounded [recheckUntil] poll.
///   2. The Folders screen replayed the Add-folder storage dialog once
///      after a successful grant: the grant state was read exactly once at
///      mount, the re-check after the settings round-trip ran while the
///      user was still away, and the decision point never re-read. Fixed
///      with a fresh check at the decision point + a resume observer.
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../flow_l10n_test_support.dart';
import 'package:syncthing_flow/engine/dashboard_controller.dart';
import 'package:syncthing_flow/engine/engine_bridge.dart';
import 'package:syncthing_flow/engine/engine_controller.dart';
import 'package:syncthing_flow/engine/files_controller.dart';
import 'package:syncthing_flow/engine/sync_config_controller.dart';
import 'package:syncthing_flow/l10n/app_localizations_en.dart';
import 'package:syncthing_flow/l10n/app_localizations_fa.dart';
import 'package:syncthing_flow/storage/storage_bridge.dart';
import 'package:syncthing_flow/ui/folders_screen.dart';
import 'package:syncthing_flow/ui/settings_screen.dart';
import 'package:syncthing_flow/ui/theme.dart';

/// Bridge double: battery state flips to exempted on the SECOND read after
/// a request — simulating the OS committing the grant a beat after the
/// dialog is answered (the exact race the single re-read used to lose).
class _BatteryBridge extends EngineBridge {
  int reads = 0;
  bool requested = false;
  int postRequestReads = 0;

  @override
  Future<BatteryOptimizationState> getBatteryOptimizationState() async {
    reads++;
    if (requested) postRequestReads++;
    return BatteryOptimizationState(
      ignoring: requested && postRequestReads >= 2,
      sdkInt: 34,
    );
  }

  @override
  Future<BatteryExemptionRequest> requestBatteryOptimizationExemption() async {
    requested = true;
    return const BatteryExemptionRequest(opened: true, fallback: false);
  }
}

/// Storage double: the grant flips when the test says so, as if the user
/// had just granted All-Files-Access in the system settings page.
class _FlippableStorage extends StorageBridge {
  _FlippableStorage(this.granted);
  bool granted;

  int reads = 0;

  @override
  Future<bool> hasStorageAccess() async {
    reads++;
    return granted;
  }
}

const String _kDialogTitle = 'Storage access needed';
const String _kExempted = 'Exempted — Android will not aggressively stop synchronization';

Future<void> _pumpFolders(
  WidgetTester tester,
  EngineController engine,
  StorageBridge storage,
) async {
  final config = SyncConfigController(engine: engine);
  final dashboard = DashboardController(engine: engine);
  final files = FilesController(
    engine: engine,
    config: config,
    dashboard: dashboard,
  );
  await tester.pumpWidget(
    MaterialApp(
      localizationsDelegates: flowTestDelegates,
      supportedLocales: flowTestLocales,
      home: FoldersScreen(
        config: config,
        storage: storage,
        filesController: files,
        engineActive: true,
        restReady: true,
      ),
    ),
  );
  await tester.pump(const Duration(milliseconds: 50));
}

void main() {
  testWidgets(
    'folders: grant lands between mount and Add tap — dialog is NOT replayed, sheet opens',
    (tester) async {
      final engine = EngineController(bridge: EngineBridge());
      addTearDown(engine.dispose);
      final storage = _FlippableStorage(false);

      await _pumpFolders(tester, engine, storage);

      // The user grants All-Files-Access in the system settings page and
      // comes back. v1.11.1+20 replayed the dialog once more here because
      // the screen kept its mount-time "denied" answer; v1.11.2 re-checks
      // fresh at the decision point.
      storage.granted = true;

      await tester.tap(find.byType(FloatingActionButton));
      await tester.pump(const Duration(milliseconds: 50));
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text(_kDialogTitle), findsNothing);
      expect(find.byType(BottomSheet), findsOneWidget);
    },
  );

  testWidgets(
    'folders: still-denied at Add tap keeps the permission dialog (no shortcut)',
    (tester) async {
      final engine = EngineController(bridge: EngineBridge());
      addTearDown(engine.dispose);
      final storage = _FlippableStorage(false);

      await _pumpFolders(tester, engine, storage);

      await tester.tap(find.byType(FloatingActionButton));
      await tester.pump(const Duration(milliseconds: 50));
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text(_kDialogTitle), findsOneWidget);
      expect(find.byType(BottomSheet), findsNothing);
    },
  );

  testWidgets(
    'folders: app resume re-reads storage state (IndexedStack screen never unmounts)',
    (tester) async {
      final engine = EngineController(bridge: EngineBridge());
      addTearDown(engine.dispose);
      final storage = _FlippableStorage(false);

      await _pumpFolders(tester, engine, storage);
      final readsAtMount = storage.reads;

      storage.granted = true;
      // Leave the app (system settings) and come back.
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      await tester.pump(const Duration(milliseconds: 50));
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump(const Duration(milliseconds: 50));

      expect(storage.reads, greaterThan(readsAtMount));

      // With the state healed, Add goes straight to the sheet.
      await tester.tap(find.byType(FloatingActionButton));
      await tester.pump(const Duration(milliseconds: 50));
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text(_kDialogTitle), findsNothing);
      expect(find.byType(BottomSheet), findsOneWidget);
    },
  );

  testWidgets(
    'settings: battery exemption converges via poll when the OS commits late',
    (tester) async {
      final bridge = _BatteryBridge();
      final engine = EngineController(bridge: bridge);
      addTearDown(engine.dispose);

      final appearance = AppearanceController(_MemoryStore());
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: flowTestDelegates,
          supportedLocales: flowTestLocales,
          theme: buildTheme(appearance.lightPalette),
          home: SettingsScreen(controller: engine, appearance: appearance),
        ),
      );
      await tester.pump(const Duration(milliseconds: 50));
      final readsAtMount = bridge.reads;

      await tester.scrollUntilVisible(
        find.text('Request exemption'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      final button = find.ancestor(
        of: find.text('Request exemption'),
        matching: find.byType(FilledButton),
      );
      await tester.tap(button);

      // The OS commits the exemption on the second post-request read;
      // the poll must reach it without any tab flip (v1.11.2 fix).
      await tester.pump(const Duration(milliseconds: 100)); // probe #1
      expect(bridge.reads, greaterThan(readsAtMount));
      await tester.pump(const Duration(seconds: 1)); // probe #2: healed
      await tester.pump(const Duration(milliseconds: 100));

      expect(bridge.postRequestReads, greaterThanOrEqualTo(2));
      await tester.scrollUntilVisible(
        find.textContaining('Exempted'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.textContaining(_kExempted), findsOneWidget);
    },
  );

  testWidgets(
    'cheap change: the Background section title no longer carries the M5 tag',
    (tester) async {
      expect(AppLocalizationsEn().settingsBackgroundTitle, 'Background');
      expect(AppLocalizationsFa().settingsBackgroundTitle, 'پس\u200cزمینه');
      final base = AppLocalizationsEn();
      expect(base.settingsBackgroundTitle.contains('(M'), isFalse);
    },
  );
}

/// In-memory AppearanceStore double (same shape as the per-file store the
/// settings_refresh_test uses; private classes cannot be shared).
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
