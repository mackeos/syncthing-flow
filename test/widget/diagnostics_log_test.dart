/// v1.11.4 regression tests for the Diagnostics screen:
///  * the header shows the LIVE engine version when reported and the
///    pinned identity otherwise (the stale-literal bug class — the header
///    used to freeze at the version string of an older release), and
///  * the log console Copy + Save actions behave honestly (payload content,
///    SAF round-trip, user cancel, disabled-without-logs).
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../flow_l10n_test_support.dart';
import 'package:syncthing_flow/app_version.dart';
import 'package:syncthing_flow/engine/engine_bridge.dart';
import 'package:syncthing_flow/engine/engine_controller.dart';
import 'package:syncthing_flow/engine/engine_state.dart';
import 'package:syncthing_flow/engine/rest_client.dart';
import 'package:syncthing_flow/storage/storage_bridge.dart';
import 'package:syncthing_flow/ui/diagnostics_screen.dart';

class _DiagBridge extends EngineBridge {
  final StreamController<EngineSnapshot> _stateCtrl =
      StreamController<EngineSnapshot>.broadcast();
  final StreamController<String> _logCtrl =
      StreamController<String>.broadcast();

  @override
  Stream<EngineSnapshot> get stateStream => _stateCtrl.stream;

  @override
  Stream<String> get logStream => _logCtrl.stream;

  @override
  Future<BootstrapInfo> bootstrap() async => const BootstrapInfo(
        configExists: true,
        configDir: '/data/user/0/com.mackeos.syncflow/files',
        binaryPath: '/data/app/libsyncthing.so',
        abi: 'arm64-v8a',
      );

  @override
  Future<EngineSnapshot> getEngineState() async =>
      const EngineSnapshot(status: EngineStatus.active);

  @override
  Future<NotificationPermissionInfo> getNotificationPermissionState() async =>
      const NotificationPermissionInfo(asked: true, granted: true, sdkInt: 34);

  @override
  Future<BatteryOptimizationState> getBatteryOptimizationState() async =>
      const BatteryOptimizationState(ignoring: true, sdkInt: 34);
}

const MethodChannel _kStorageChannel =
    MethodChannel('com.mackeos.syncflow/storage');

Future<void> _pump(WidgetTester tester, EngineController engine,
    {StorageBridge? storage}) async {
  await tester.pumpWidget(
    MaterialApp(
      localizationsDelegates: flowTestDelegates,
      supportedLocales: flowTestLocales,
      home: DiagnosticsScreen(controller: engine, storage: storage),
    ),
  );
  await tester.pump(const Duration(milliseconds: 50));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_kStorageChannel, null);
  });

  group('engine version header', () {
    testWidgets('falls back to the pinned identity before the engine reports',
        (tester) async {
      final engine = EngineController(bridge: _DiagBridge());
      addTearDown(engine.dispose);
      await _pump(tester, engine);
      expect(
        find.textContaining('engine v$kPinnedEngineVersion'),
        findsOneWidget,
        reason: 'no live version yet — the pin is the honest fallback',
      );
    });

    testWidgets('prefers the live engine-reported version', (tester) async {
      final engine = EngineController(bridge: _DiagBridge());
      addTearDown(engine.dispose);
      engine.version = const EngineVersionInfo(
        version: 'v2.1.7',
        codename: 'Hafnium Hornet',
        os: 'android',
        arch: 'arm64',
        longVersion: 'syncthing v2.1.7',
      );
      await _pump(tester, engine);
      expect(find.textContaining('engine v2.1.7'), findsOneWidget);
      expect(
        find.textContaining('v2.1.6'),
        findsNothing,
        reason: 'the stale v2.1.6 literal must never reappear',
      );
    });
  });

  group('log console actions', () {
    final logs = <String>[
      '[start] syncthing v2.1.7 "Hafnium Hornet" (go1.27.1)',
      'INFO: Listener started',
    ];

    testWidgets('Copy puts header + verbatim logs on the clipboard',
        (tester) async {
      final engine = EngineController(bridge: _DiagBridge());
      addTearDown(engine.dispose);
      engine.logs.addAll(logs);
      engine.localDeviceId = 'ABCD123-DEFG456-HIJK789';

      String? clipboard;
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'Clipboard.setData') {
            final data = call.arguments as Map<Object?, Object?>?;
            clipboard = data?['text'] as String?;
          }
          return null;
        },
      );
      addTearDown(() => tester.binding.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, null));

      await _pump(tester, engine);
      await tester.tap(find.text('Copy'));
      await tester.pump(const Duration(milliseconds: 50));

      expect(clipboard, isNotNull);
      expect(clipboard!, contains('Syncthing Flow engine log'));
      expect(clipboard!, contains(kAppVersionLabel));
      expect(clipboard!, contains('Device ID: ABCD123-DEFG456-HIJK789'));
      expect(clipboard!, contains(logs.first));
      expect(clipboard!, contains(logs.last));
      expect(find.text('Engine log copied'), findsOneWidget);
    });

    testWidgets('Save writes the payload through SAF and confirms',
        (tester) async {
      final engine = EngineController(bridge: _DiagBridge());
      addTearDown(engine.dispose);
      engine.logs.addAll(logs);

      String? createdName;
      String? createdMime;
      String? writtenUri;
      String? writtenText;
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        _kStorageChannel,
        (call) async {
          switch (call.method) {
            case 'createBackupFile':
              final args = call.arguments as Map<Object?, Object?>?;
              createdName = args?['suggestedName'] as String?;
              createdMime = args?['mime'] as String?;
              return {'uri': 'content://fake/engine.log'};
            case 'writeTextFile':
              final args = call.arguments as Map<Object?, Object?>?;
              writtenUri = args?['uri'] as String?;
              writtenText = args?['content'] as String?;
              return null;
            default:
              return null;
          }
        },
      );

      await _pump(tester, engine);
      await tester.tap(find.text('Save'));
      await tester.pump(const Duration(milliseconds: 50));

      expect(createdName, startsWith('syncthing-flow-engine-log-'));
      expect(createdName, endsWith('.log'));
      expect(createdMime, 'text/plain');
      expect(writtenUri, 'content://fake/engine.log');
      expect(writtenText, isNotNull);
      expect(writtenText!, contains(logs.first));
      expect(find.text('Engine log saved'), findsOneWidget);
    });

    testWidgets('a cancelled SAF dialog is silence, not a fake success',
        (tester) async {
      final engine = EngineController(bridge: _DiagBridge());
      addTearDown(engine.dispose);
      engine.logs.addAll(logs);

      var wrote = false;
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        _kStorageChannel,
        (call) async {
          if (call.method == 'createBackupFile') return {'cancelled': true};
          if (call.method == 'writeTextFile') wrote = true;
          return null;
        },
      );

      await _pump(tester, engine);
      await tester.tap(find.text('Save'));
      await tester.pump(const Duration(milliseconds: 50));

      expect(wrote, isFalse);
      expect(find.text('Engine log saved'), findsNothing);
    });

    testWidgets('actions are disabled while there is no engine output',
        (tester) async {
      final engine = EngineController(bridge: _DiagBridge());
      addTearDown(engine.dispose);
      await _pump(tester, engine);

      final copyButton = tester.widget<ButtonStyleButton>(
        find.ancestor(
          of: find.text('Copy'),
          matching: find.byType(OutlinedButton),
        ),
      );
      final saveButton = tester.widget<ButtonStyleButton>(
        find.ancestor(
          of: find.text('Save'),
          matching: find.byType(FilledButton),
        ),
      );
      expect(copyButton.onPressed, isNull);
      expect(saveButton.onPressed, isNull);
      expect(find.text('No engine output yet.'), findsNothing);
      expect(
        find.textContaining('No engine output yet'),
        findsOneWidget,
      );
    });

    testWidgets('the action row spans the full panel width', (tester) async {
      final engine = EngineController(bridge: _DiagBridge());
      addTearDown(engine.dispose);
      engine.logs.addAll(logs);
      await _pump(tester, engine);

      final copyWidth = tester.getSize(find.widgetWithText(
        OutlinedButton,
        'Copy',
      )).width;
      final saveWidth = tester.getSize(find.widgetWithText(
        FilledButton,
        'Save',
      )).width;
      expect(copyWidth, greaterThan(120),
          reason: 'each action is Expanded — half the panel width');
      expect(saveWidth, greaterThan(120));
      expect(copyWidth, closeTo(saveWidth, 1));
    });
  });
}
