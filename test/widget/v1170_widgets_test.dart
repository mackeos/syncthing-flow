/// v1.17.0 widget tests: the always-on Advanced summary line,
/// the max-conflicts listener fix (the v1.16.0 regression),
/// the two new Advanced fields riding into createFolder, the per-device
/// bandwidth caps, the licenses Core header with its wrap rule, and the
/// About footer order (tagline → credit → version).
///
/// Post-build spacing pass (2026-10-30, riding v1.18.0+31): the Core
/// header must reproduce the stock license-page typography verbatim, the
/// About footer identity lines must carry an even 4 px rhythm, Advanced
/// explanation lines must wrap instead of clipping, and the two new
/// Advanced fields must breathe above their helper text.
///
/// Harness copied from v1150/v1160_widgets_test.dart (m5 pattern: one
/// scripted REST client injected through EngineController.clientFactory).
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:syncthing_flow/app_version.dart';
import 'package:syncthing_flow/engine/engine_bridge.dart';
import 'package:syncthing_flow/engine/engine_controller.dart';
import 'package:syncthing_flow/engine/engine_state.dart';
import 'package:syncthing_flow/engine/rest_client.dart';
import 'package:syncthing_flow/engine/sync_config_controller.dart';
import 'package:syncthing_flow/engine/sync_models.dart';
import 'package:syncthing_flow/storage/storage_bridge.dart';
import 'package:syncthing_flow/storage/sync_prefs.dart';
import 'package:syncthing_flow/ui/devices_screen.dart';
import 'package:syncthing_flow/ui/folders_screen.dart';
import 'package:syncthing_flow/ui/licenses_screen.dart';
import 'package:syncthing_flow/ui/settings_screen.dart';
import 'package:syncthing_flow/ui/theme.dart'
    show AppearanceController, AppearanceStore;

import '../flow_l10n_test_support.dart';

const String _kTestDeviceId =
    'H7SZUW3-EPKBLPI-KQRFGWP-XYZJKLW-4KAOQCO-33J2AHN-Y4LPZPA-CAIL7QB';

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

  FolderConfig? createdFolder;
  DeviceConfig? createdDevice;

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
  Future<String> localDeviceId() async => _kTestDeviceId;

  @override
  Future<List<FolderConfig>> configFolders() async => const [];

  @override
  Future<List<DeviceConfig>> configDevices() async => const [];

  @override
  Future<void> createFolder(FolderConfig folder) async =>
      createdFolder = folder;

  @override
  Future<void> createDevice(DeviceConfig device) async =>
      createdDevice = device;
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

Future<(EngineController, SyncConfigController)> _makeControllers(
    _ScriptedClient client) async {
  final engine = EngineController(
    bridge: _FakeBridge(),
    clientFactory: ({required guiAddress, required apiKey, pinnedCertSha256}) =>
        client,
  );
  await engine.bootstrap();
  await engine.refreshRestInfo();
  final config = SyncConfigController(engine: engine);
  await config.load();
  return (engine, config);
}

Widget _openFormHarness(
  EngineController engine,
  SyncConfigController config, {
  FolderConfig? existing,
}) {
  return MaterialApp(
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
              existing: existing,
            ),
            child: const Text('open'),
          ),
        ),
      ),
    ),
  );
}

Widget _openDeviceFormHarness(
  EngineController engine,
  SyncConfigController config,
) {
  return MaterialApp(
    localizationsDelegates: flowTestDelegates,
    supportedLocales: flowTestLocales,
    home: Scaffold(
      body: Builder(
        builder: (context) => Center(
          child: FilledButton(
            onPressed: () =>
                showDeviceForm(context, config: config),
            child: const Text('open'),
          ),
        ),
      ),
    ),
  );
}

void main() {
  testWidgets(
      'summary line lists every Advanced value on a fresh form (defaults '
      'visible)', (tester) async {
    final client = _ScriptedClient();
    final (engine, config) = await _makeControllers(client);
    await tester.pumpWidget(_openFormHarness(engine, config));
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    // No expansion needed: the collapsed tile's subtitle carries all five
    // values, defaults included.
    expect(find.textContaining('Pull order: Random'), findsOneWidget);
    expect(find.textContaining('Ignore permission (off)'), findsOneWidget);
    expect(find.textContaining('Max conflicts (10)'), findsOneWidget);
    expect(find.textContaining('Watch delay (10 s)'), findsOneWidget);
    expect(find.textContaining('Min free disk (1 %)'), findsOneWidget);

    engine.dispose();
    config.dispose();
  });

  testWidgets('typing in max conflicts refreshes the summary immediately',
      (tester) async {
    final client = _ScriptedClient();
    final (engine, config) = await _makeControllers(client);
    await tester.pumpWidget(_openFormHarness(engine, config));
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    // Expand the tile and type into the max-conflicts field — WITHOUT
    // touching pull order or ignore permissions. The v1.16.0 regression:
    // the summary only updated after ANOTHER setting changed.
    await _scrollSheetUntilVisible(tester, find.text('Advanced'));
    await tester.tap(find.text('Advanced'));
    await tester.pumpAndSettle();
    await _scrollSheetUntilVisible(
        tester, find.widgetWithText(TextField, 'Max conflict copies'));
    await tester.enterText(
        find.widgetWithText(TextField, 'Max conflict copies'), '7');
    await tester.pumpAndSettle();

    expect(find.textContaining('Max conflicts (7)'), findsOneWidget);

    engine.dispose();
    config.dispose();
  });

  testWidgets('watch delay and min free disk ride into createFolder',
      (tester) async {
    final client = _ScriptedClient();
    final (engine, config) = await _makeControllers(client);

    await tester.pumpWidget(_openFormHarness(engine, config));
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    await _scrollSheetUntilVisible(tester, find.text('Advanced'));
    await tester.tap(find.text('Advanced'));
    await tester.pumpAndSettle();

    // The fresh form already carries a random ID; fill only the location.
    await _scrollSheetUntilVisible(
        tester, find.widgetWithText(TextField, 'Location on this device'));
    await tester.enterText(
        find.widgetWithText(TextField, 'Location on this device'),
        '/data/new');
    await tester.pumpAndSettle();

    // Watch delay: fractional seconds (live-verified with 7.5).
    await _scrollSheetUntilVisible(
        tester, find.widgetWithText(TextField, 'Watch delay (seconds)'));
    await tester.enterText(
        find.widgetWithText(TextField, 'Watch delay (seconds)'), '7.5');
    await tester.pumpAndSettle();

    // Min free disk: value 2 with the GiB unit from the dropdown.
    await _scrollSheetUntilVisible(
        tester, find.widgetWithText(TextField, 'Min free disk'));
    await tester.enterText(
        find.widgetWithText(TextField, 'Min free disk'), '2');
    await tester.pumpAndSettle();
    await _scrollSheetUntilVisible(tester, find.text('Unit'));
    await tester.tap(find.text('%').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('GiB').last);
    await tester.pumpAndSettle();

    await _scrollSheetUntilVisible(
        tester, find.widgetWithText(FilledButton, 'Create folder'));
    await tester.tap(find.widgetWithText(FilledButton, 'Create folder'));
    await tester.pumpAndSettle();

    expect(client.createdFolder, isNotNull);
    expect(client.createdFolder!.fsWatcherDelayS, 7.5);
    expect(client.createdFolder!.minDiskFreeValue, 2.0);
    expect(client.createdFolder!.minDiskFreeUnit, 'GiB');

    engine.dispose();
    config.dispose();
  });

  testWidgets('device bandwidth caps default to 0 and ride into createDevice',
      (tester) async {
    final client = _ScriptedClient();
    final (engine, config) = await _makeControllers(client);

    await tester.pumpWidget(_openDeviceFormHarness(engine, config));
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    // Defaults are the honest "no cap" zeros.
    final recv = tester.widget<TextField>(find.widgetWithText(
        TextField, 'Max receive (KiB/s)'));
    final send = tester.widget<TextField>(find.widgetWithText(
        TextField, 'Max send (KiB/s)'));
    expect(recv.controller!.text, '0');
    expect(send.controller!.text, '0');

    await tester.enterText(
        find.widgetWithText(TextField, 'Device ID'), _kTestDeviceId);
    await tester.pumpAndSettle();
    await tester.enterText(
        find.widgetWithText(TextField, 'Max receive (KiB/s)'), '2048');
    await tester.pumpAndSettle();
    await tester.enterText(
        find.widgetWithText(TextField, 'Max send (KiB/s)'), '1024');
    await tester.pumpAndSettle();

    await _scrollSheetUntilVisible(
        tester, find.widgetWithText(FilledButton, 'Add device'));
    await tester.tap(find.widgetWithText(FilledButton, 'Add device'));
    await tester.pumpAndSettle();

    expect(client.createdDevice, isNotNull);
    expect(client.createdDevice!.maxRecvKbps, 2048);
    expect(client.createdDevice!.maxSendKbps, 1024);

    engine.dispose();
    config.dispose();
  });

  testWidgets('invalid bandwidth cap blocks submit with an inline error',
      (tester) async {
    final client = _ScriptedClient();
    final (engine, config) = await _makeControllers(client);

    await tester.pumpWidget(_openDeviceFormHarness(engine, config));
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    await tester.enterText(
        find.widgetWithText(TextField, 'Device ID'), _kTestDeviceId);
    await tester.enterText(
        find.widgetWithText(TextField, 'Max receive (KiB/s)'), 'abc');
    await tester.pumpAndSettle();

    await _scrollSheetUntilVisible(
        tester, find.widgetWithText(FilledButton, 'Add device'));
    await tester.tap(find.widgetWithText(FilledButton, 'Add device'));
    await tester.pumpAndSettle();

    // The sheet stays open, the error is visible, nothing was sent.
    expect(client.createdDevice, isNull);
    expect(find.text('Enter a whole number of 0 or more'), findsOneWidget);

    engine.dispose();
    config.dispose();
  });

  testWidgets('licenses Core header: credit fits one line when wide',
      (tester) async {
    await tester.pumpWidget(MaterialApp(
      localizationsDelegates: flowTestDelegates,
      supportedLocales: flowTestLocales,
      home: const LicensesScreen(textOverrides: {
        kSyncthingLicenseAsset: 'MPL 2.0 full text here.',
        kFlutterLicenseAsset: 'Flutter BSD text here.',
        kGoLicenseAsset: 'Go BSD text here.',
      }),
    ));
    await tester.pumpAndSettle();

    // The app name sits above the full credit line — single line with the
    // mid-dot on the default test surface.
    expect(find.text(kAppName), findsOneWidget);
    expect(
        find.text('Powered by Syncthing · Built with Flutter'),
        findsOneWidget);
    // And the split statements are NOT rendered separately.
    expect(find.text('Powered by Syncthing'), findsNothing);
  });

  testWidgets(
      'licenses Core header: narrow screen wraps each statement centered '
      'with the mid-dot dropped', (tester) async {
    tester.view.physicalSize = const Size(240, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      localizationsDelegates: flowTestDelegates,
      supportedLocales: flowTestLocales,
      home: const LicensesScreen(textOverrides: {
        kSyncthingLicenseAsset: 'MPL 2.0 full text here.',
        kFlutterLicenseAsset: 'Flutter BSD text here.',
        kGoLicenseAsset: 'Go BSD text here.',
      }),
    ));
    await tester.pumpAndSettle();

    // Each statement on its own line — and the dotted variant gone.
    expect(find.text('Powered by Syncthing'), findsOneWidget);
    expect(find.text('Built with Flutter'), findsOneWidget);
    expect(
        find.text('Powered by Syncthing · Built with Flutter'),
        findsNothing);
  });

  testWidgets('About footer order: tagline, then credit, then version',
      (tester) async {
    final engine = EngineController(
      bridge: _FakeBridge(),
      clientFactory: ({required guiAddress, required apiKey,
          pinnedCertSha256}) =>
          _ScriptedClient(),
    );
    addTearDown(engine.dispose);
    final config = SyncConfigController(engine: engine);
    addTearDown(config.dispose);
    final appearance = AppearanceController(_MemoryStore());
    addTearDown(appearance.dispose);
    final prefs = SyncPrefsController(_MemoryStore());
    addTearDown(prefs.dispose);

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
    // The About footer sits at the bottom of a lazy ListView.
    await tester.scrollUntilVisible(
      find.text('Changelog'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pump(const Duration(milliseconds: 50));

    final tagline = tester
        .getTopLeft(find.text('An independent Syncthing client for Android'))
        .dy;
    final credit = tester
        .getTopLeft(find.text('Powered by Syncthing · Built with Flutter'))
        .dy;
    final version = tester.getTopLeft(find.text(kAppVersionLabel)).dy;
    expect(tagline < credit, isTrue,
        reason: 'tagline must paint ABOVE the credit line');
    expect(credit < version, isTrue,
        reason: 'credit line must paint ABOVE the version (v1.17.0 order)');
  });

  testWidgets(
      'licenses Core header reproduces the stock license-page typography '
      'verbatim (moved, not restyled)', (tester) async {
    await tester.pumpWidget(MaterialApp(
      localizationsDelegates: flowTestDelegates,
      supportedLocales: flowTestLocales,
      home: const LicensesScreen(textOverrides: {
        kSyncthingLicenseAsset: 'MPL 2.0 full text here.',
        kFlutterLicenseAsset: 'Flutter BSD text here.',
        kGoLicenseAsset: 'Go BSD text here.',
      }),
    ));
    await tester.pumpAndSettle();

    // The stock _AboutProgram header: headlineSmall name, bodyMedium
    // version and credit — no restyled weights, sizes, or tints.
    final theme = Theme.of(tester.element(find.text(kAppName)));
    expect(tester.widget<Text>(find.text(kAppName)).style,
        same(theme.textTheme.headlineSmall),
        reason: 'the name uses the stock headlineSmall, not a new font');
    expect(tester.widget<Text>(find.text(kAppVersionLabel)).style,
        same(theme.textTheme.bodyMedium));
    expect(
        tester
            .widget<Text>(
                find.text('Powered by Syncthing · Built with Flutter'))
            .style,
        same(theme.textTheme.bodyMedium),
        reason: 'the credit sits in the stock "Powered by Flutter" slot');
    // The version line is part of the moved header block, not an invention.
    expect(find.text(kAppVersionLabel), findsOneWidget);
  });

  testWidgets('About footer identity lines carry an even 4 px rhythm '
      '(spacing pass)', (tester) async {
    final engine = EngineController(
      bridge: _FakeBridge(),
      clientFactory: ({required guiAddress, required apiKey,
          pinnedCertSha256}) =>
          _ScriptedClient(),
    );
    addTearDown(engine.dispose);
    final config = SyncConfigController(engine: engine);
    addTearDown(config.dispose);
    final appearance = AppearanceController(_MemoryStore());
    addTearDown(appearance.dispose);
    final prefs = SyncPrefsController(_MemoryStore());
    addTearDown(prefs.dispose);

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
    await tester.scrollUntilVisible(
      find.text('Changelog'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pump(const Duration(milliseconds: 50));

    // All three lines are bodySmall, so equal box-to-box gaps mean the
    // SizedBox rhythm is even — the old 6/2/0 mix is gone.
    final tagline =
        find.text('An independent Syncthing client for Android');
    final credit =
        find.text('Powered by Syncthing · Built with Flutter');
    final version = find.text(kAppVersionLabel);
    final gapTaglineCredit =
        tester.getTopLeft(credit).dy - tester.getBottomRight(tagline).dy;
    final gapCreditVersion =
        tester.getTopLeft(version).dy - tester.getBottomRight(credit).dy;
    expect(gapTaglineCredit, closeTo(gapCreditVersion, 0.5),
        reason: 'the four identity lines must be evenly spaced');
    expect(gapCreditVersion, allOf(greaterThan(3.0), lessThan(5.0)),
        reason: 'an even ~4 px rhythm: tagline no longer floats away, '
            'version and engine no longer sit glued together');
  });

  testWidgets('Advanced explanations wrap and the new fields breathe '
      '(spacing pass)', (tester) async {
    final client = _ScriptedClient();
    final (engine, config) = await _makeControllers(client);

    await tester.pumpWidget(_openFormHarness(engine, config));
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    await _scrollSheetUntilVisible(tester, find.text('Advanced'));
    await tester.tap(find.text('Advanced'));
    await tester.pumpAndSettle();

    // Explanation lines must be allowed to wrap — the default single
    // helper line clipped them mid-sentence.
    final pull = tester.widget<DropdownButtonFormField<String>>(
        find.widgetWithText(DropdownButtonFormField<String>, 'Pull order'));
    expect(pull.decoration.helperMaxLines, 3,
        reason: 'pull order helper must be allowed to wrap');
    for (final label in [
      'Max conflict copies',
      'Watch delay (seconds)',
      'Min free disk',
    ]) {
      final field = tester.widget<TextField>(
          find.widgetWithText(TextField, label));
      expect(field.decoration!.helperMaxLines, 3,
          reason: '$label helper must be allowed to wrap');
    }

    // The two new fields carry the 12 px device-sheet gap so they never
    // sit flush against the helper text above them.
    final tile = tester.widget<ExpansionTile>(find.ancestor(
        of: find.text('Advanced'), matching: find.byType(ExpansionTile)));
    final kids = tile.children;
    expect(kids[2], isA<TextField>(), reason: 'max conflicts field');
    expect((kids[3] as SizedBox).height, 12,
        reason: 'gap above the watch delay field');
    expect(kids[4], isA<TextField>(), reason: 'watch delay field');
    expect((kids[5] as SizedBox).height, 12,
        reason: 'gap above the min free disk row');
    expect(kids[6], isA<Row>(), reason: 'min free disk + unit row');

    engine.dispose();
    config.dispose();
  });
}
