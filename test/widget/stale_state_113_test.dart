/// v1.11.3 regression tests: bootstrap-derived state must converge on its
/// own — the Backup & Restore export gate, the post-onboarding snapshot,
/// and the post-import REST client.
///
/// Regression on v1.11.2+21: the Backup & Restore export button stayed
/// disabled with "Nothing to export yet" for the whole session even though
/// the engine was running. Root cause: the gate read
/// `controller.bootstrapInfo.configExists` — a snapshot captured ONCE at
/// cold start, before onboarding generated the configuration. The same
/// class bit the import flow: after an import replaced config.xml (possibly
/// with a different GUI address / API key / certificate), the REST client
/// kept the OLD credentials until a full app restart.
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'dart:async';

import '../flow_l10n_test_support.dart';
import 'package:syncthing_flow/engine/engine_bridge.dart';
import 'package:syncthing_flow/engine/engine_controller.dart';
import 'package:syncthing_flow/engine/engine_state.dart';
import 'package:syncthing_flow/engine/sync_config_controller.dart';
import 'package:syncthing_flow/storage/sync_prefs.dart';
import 'package:syncthing_flow/ui/settings_screen.dart';
import 'package:syncthing_flow/ui/theme.dart';

/// Bridge double: `configExists` is mutable so a test can play the
/// "configuration appears later" timeline; import flips the GUI credentials
/// exactly like a restored config.xml would. Streams are plain broadcast
/// controllers — the real EventChannel round-trips never complete inside
/// the fake-async widget zone (and a re-bootstrap cancels the previous
/// subscription, which awaits that channel).
class _BackupFlowBridge extends EngineBridge {
  _BackupFlowBridge({this.configExists = false});

  final StreamController<EngineSnapshot> _stateCtrl =
      StreamController<EngineSnapshot>.broadcast();
  final StreamController<String> _logCtrl =
      StreamController<String>.broadcast();

  @override
  Stream<EngineSnapshot> get stateStream => _stateCtrl.stream;

  @override
  Stream<String> get logStream => _logCtrl.stream;

  bool configExists;
  String guiAddress = 'https://127.0.0.1:8384';
  String apiKey = 'cold-start-key';
  String certFingerprint = 'AA:BB';
  int bootstrapReads = 0;
  int configInfoReads = 0;
  int imports = 0;
  int ensureConfigCalls = 0;

  /// generate: creates the configuration like the real bridge does.
  @override
  Future<bool> ensureConfig() async {
    ensureConfigCalls++;
    configExists = true;
    return true;
  }

  @override
  Future<BootstrapInfo> bootstrap() async {
    bootstrapReads++;
    return BootstrapInfo(
      configExists: configExists,
      configDir: '/data/user/0/com.mackeos.syncflow/files',
      binaryPath: '/data/app/libsyncthing.so',
      abi: 'arm64-v8a',
    );
  }

  @override
  Future<GuiConfigInfo> getConfigInfo() async {
    configInfoReads++;
    return GuiConfigInfo(guiAddress: guiAddress, apiKey: apiKey);
  }

  @override
  Future<String> getCertFingerprint() async => certFingerprint;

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
  Future<String> getWebGuiUrl() async {
    if (!configExists) {
      throw PlatformExceptionWithCode(
        'noConfig',
        'config.xml does not exist yet',
      );
    }
    return guiAddress;
  }

  @override
  Future<ConfigBackupContents> inspectConfigBackup(String uri) async =>
      const ConfigBackupContents(
        hasConfigXml: true,
        hasCertPem: true,
        hasKeyPem: true,
        deviceCount: 2,
        folderCount: 1,
      );

  @override
  Future<ConfigImportResult> importConfigBackup(String uri) async {
    imports++;
    // The restored identity: new credentials, config certainly present.
    configExists = true;
    guiAddress = 'https://127.0.0.1:9384';
    apiKey = 'restored-key';
    certFingerprint = 'CC:DD';
    return const ConfigImportResult(
      restored: ['config.xml', 'cert.pem', 'key.pem'],
      backupDir: 'pre-import-backup-20260101-000000',
    );
  }
}

/// In-memory stores (same shape as the per-file doubles in the other widget
/// tests; private classes cannot be shared).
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

/// Answers the storage channel so the settings screen's storage probes and
/// the backup file picker work in the widget-test environment.
void _mockStorageChannel(WidgetTester tester, {String? pickedBackupUri}) {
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
        case 'openBackupFile':
          return pickedBackupUri == null
              ? {'cancelled': true}
              : {'uri': pickedBackupUri};
        default:
          return null;
      }
    },
  );
}

const String _kNothingToExport = 'Nothing to export yet';
const String _kExportButton = 'Export configuration';
const String _kImportButton = 'Import a backup';
const String _kImportConfirm = 'Import and replace';
const String _kUnderstood = 'Understood';

/// The Backup & Restore row sits below the fold in the default test
/// viewport and the settings list is a lazy ListView.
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
  test(
    'refreshBootstrapInfo converges the stale cold-start snapshot',
    () async {
      final bridge = _BackupFlowBridge();
      final engine = EngineController(bridge: bridge);
      addTearDown(engine.dispose);

      await engine.bootstrap();
      expect(engine.bootstrapInfo!.configExists, isFalse);

      var notifications = 0;
      engine.addListener(() => notifications++);

      // Onboarding generated the configuration behind our back.
      bridge.configExists = true;
      await engine.refreshBootstrapInfo();

      expect(engine.bootstrapInfo!.configExists, isTrue);
      expect(notifications, 1, reason: 'notify exactly once on a real change');

      // A second probe with no change must stay silent (no spurious
      // rebuilds of every listener).
      await engine.refreshBootstrapInfo();
      expect(notifications, 1);
    },
  );

  test(
    'completeOnboarding refreshes the bootstrap snapshot immediately',
    () async {
      final bridge = _BackupFlowBridge();
      final engine = EngineController(bridge: bridge);
      addTearDown(engine.dispose);

      await engine.bootstrap();
      expect(engine.onboardingRequired, isTrue);
      expect(engine.bootstrapInfo!.configExists, isFalse);

      // The user accepts onboarding; the generate happens inside
      // completeOnboarding (the fake flips configExists like the real
      // bridge's file probe would afterwards).
      bridge.configExists = true;
      final ok = await engine.completeOnboarding();

      expect(ok, isTrue);
      expect(engine.bootstrapInfo!.configExists, isTrue,
          reason: 'the export gate must not stay disabled until the next '
              'resume or tab flip');
    },
  );

  test(
    're-running bootstrap after an import rebuilds the REST client '
    'from the new configuration',
    () async {
      final bridge = _BackupFlowBridge(configExists: true);
      final engine = EngineController(bridge: bridge);
      addTearDown(engine.dispose);

      await engine.bootstrap();
      final coldClient = engine.restClient;
      expect(coldClient, isNotNull);
      expect(engine.guiConfig!.apiKey, 'cold-start-key');

      // The import replaced config.xml (the fake flips the credentials the
      // same way a restored config would); _runImport re-runs bootstrap
      // after the confirmation dialog.
      bridge.guiAddress = 'https://127.0.0.1:9384';
      bridge.apiKey = 'restored-key';
      await engine.bootstrap();

      expect(engine.guiConfig!.apiKey, 'restored-key');
      expect(engine.guiConfig!.guiAddress, 'https://127.0.0.1:9384');
      expect(identical(engine.restClient, coldClient), isFalse,
          reason: 'the REST client must be rebuilt from the NEW config');
    },
  );

  testWidgets(
    'settings: export gate heals on tab flip after the config appeared',
    (tester) async {
      final bridge = _BackupFlowBridge();
      final engine = EngineController(bridge: bridge);
      addTearDown(engine.dispose);
      _mockStorageChannel(tester);

      // Cold start with no configuration: the row shows the note and the
      // export button is disabled.
      await _pumpScreen(tester, engine, isCurrentTab: false);
      await _scrollTo(tester, find.text(_kExportButton));
      expect(find.textContaining(_kNothingToExport), findsOneWidget);
      final coldButton = tester.widget<OutlinedButton>(
        find.widgetWithText(OutlinedButton, _kExportButton),
      );
      expect(coldButton.onPressed, isNull);

      // Onboarding ran, the config now exists, and the user flips back to
      // the settings tab — the row must re-probe and enable the button.
      bridge.configExists = true;
      await _pumpScreen(tester, engine, isCurrentTab: true);
      await tester.pump(const Duration(milliseconds: 100));
      await _scrollTo(tester, find.text(_kExportButton));

      expect(find.textContaining(_kNothingToExport), findsNothing);
      final healedButton = tester.widget<OutlinedButton>(
        find.widgetWithText(OutlinedButton, _kExportButton),
      );
      expect(healedButton.onPressed, isNotNull);
    },
  );

  testWidgets(
    'settings: a successful import rebuilds the REST client in-session',
    (tester) async {
      final bridge = _BackupFlowBridge(configExists: true);
      final engine = EngineController(bridge: bridge);
      addTearDown(engine.dispose);
      await engine.bootstrap();
      expect(engine.guiConfig!.apiKey, 'cold-start-key');
      _mockStorageChannel(
        tester,
        pickedBackupUri: 'content://fake/syncthing-backup.zip',
      );

      await _pumpScreen(tester, engine, isCurrentTab: true);
      await _scrollTo(tester, find.text(_kImportButton));

      await tester.tap(find.text(_kImportButton));
      await tester.pump(const Duration(milliseconds: 100));
      // Confirmation dialog.
      await tester.tap(find.text(_kImportConfirm));
      await tester.pump(const Duration(milliseconds: 100));
      // Imported dialog.
      await tester.tap(find.text(_kUnderstood));
      // The post-dialog bootstrap chain parks in microtask continuations
      // that the fake-async pumps do not flush reliably (they only drained
      // during test teardown). runAsync drains them on the REAL event loop.
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 100)),
      );
      await tester.pump(const Duration(milliseconds: 100));

      expect(bridge.imports, 1);
      expect(bridge.configInfoReads, 2,
          reason: 'the post-import bootstrap tail must re-read credentials');
      expect(engine.guiConfig!.apiKey, 'restored-key',
          reason: 'the app must not keep authenticating with the OLD api '
              'key until the next app restart');
      expect(engine.guiConfig!.guiAddress, 'https://127.0.0.1:9384');
      expect(engine.restClient, isNotNull);
      expect(engine.bootstrapInfo!.configExists, isTrue);
    },
  );
}
