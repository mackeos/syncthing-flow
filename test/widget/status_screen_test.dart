// Widget tests for the M1 dashboard using a fake bridge (contract: mocks in
// tests only — production binds to the real platform channel).
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import '../flow_l10n_test_support.dart';
import 'package:syncthing_flow/engine/engine_bridge.dart';
import 'package:syncthing_flow/engine/engine_controller.dart';
import 'package:syncthing_flow/engine/engine_state.dart';
import 'package:syncthing_flow/engine/rest_client.dart';
import 'package:syncthing_flow/ui/diagnostics_screen.dart';
import 'package:syncthing_flow/ui/status_screen.dart';

class _FakeBridge extends EngineBridge {
  _FakeBridge({BootstrapInfo? info, EngineSnapshot? initialState})
      : _info = info ??
            const BootstrapInfo(
              configExists: true,
              configDir: '/data/data/com.mackeos.syncflow/files',
              binaryPath: '/native/lib/libsyncthing.so',
              abi: 'arm64-v8a',
            ),
        _initial = initialState ??
            const EngineSnapshot(status: EngineStatus.init);

  final BootstrapInfo _info;
  final EngineSnapshot _initial;
  final stateCtrl = StreamController<EngineSnapshot>.broadcast();
  final logCtrl = StreamController<String>.broadcast();

  void emit(EngineSnapshot s) => stateCtrl.add(s);
  void emitLog(String line) => logCtrl.add(line);

  @override
  Future<BootstrapInfo> bootstrap() async => _info;

  @override
  Future<bool> ensureConfig() async => true;

  @override
  Future<GuiConfigInfo> getConfigInfo() async =>
      const GuiConfigInfo(guiAddress: '127.0.0.1:8384', apiKey: 'test-key');

  @override
  Future<String?> getCertFingerprint() async =>
      'b41a21504ce333dafff2e50db554d90db4703a1926655e5e7df445638ab539d1';

  @override
  Future<EngineSnapshot> getEngineState() async => _initial;

  @override
  Stream<EngineSnapshot> get stateStream => stateCtrl.stream;

  @override
  Stream<String> get logStream => logCtrl.stream;
}

class _NeverBridge extends _FakeBridge {
  @override
  Future<BootstrapInfo> bootstrap() => Completer<BootstrapInfo>().future;
}

SyncthingRestClientFactory restFactory() {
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
        if (req.url.path == '/rest/noauth/health') {
          return http.Response('{"status":"OK"}', 200);
        }
        if (req.url.path == '/rest/system/version') {
          return http.Response(
            '{"version":"v2.1.6","codename":"Hafnium Hornet",'
            '"os":"android","arch":"arm64","longVersion":"x"}',
            200,
          );
        }
        if (req.url.path == '/rest/system/status') {
          return http.Response(
            '{"myID":"AAAAAAA-BBBBBBB-CCCCCCC-DDDDDDD-EEEEEEE-FFFFFFF-GGGGGGG-HHHHHHH"}',
            200,
          );
        }
        return http.Response('{}', 404);
      }),
    );
  };
}

Future<EngineController> makeController(
  WidgetTester tester,
  EngineBridge bridge,
) async {
  final controller = EngineController(bridge: bridge, clientFactory: restFactory());
  final bootstrap = controller.bootstrap();
  await tester.pump();
  await bootstrap;
  await tester.pump();
  return controller;
}

const materialApp = MaterialApp(home: Scaffold(body: SizedBox.shrink()));

Future<void> pumpScreen(WidgetTester tester, EngineController controller) async {
  await tester.pumpWidget(
    MaterialApp(
      // v1.10.0 (WS2): screens read AppLocalizations — install the
      // same delegate set the production app uses.
      localizationsDelegates: flowTestDelegates,
      supportedLocales: flowTestLocales,
      home: StatusScreen(controller: controller, animateRing: false)),
  );
  await tester.pump();
}

void main() {
  testWidgets('shows a loading state before bootstrap completes', (tester) async {
    final controller = EngineController(bridge: _NeverBridge(), clientFactory: restFactory());
    // Intentionally NOT awaited: the bridge never completes, which is the
    // exact situation under test (user sees a loading state, no fake data).
    controller.bootstrap();
    await pumpScreen(tester, controller);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    controller.dispose();
  });

  testWidgets('INIT state: Start enabled, Stop disabled', (tester) async {
    final bridge = _FakeBridge();
    final controller = await makeController(tester, bridge);
    await pumpScreen(tester, controller);

    final startBtn = find.widgetWithText(FilledButton, 'Start');
    expect(startBtn, findsOneWidget);
    expect(tester.widget<FilledButton>(startBtn).onPressed, isNotNull);
    final stopBtn = find.widgetWithText(OutlinedButton, 'Stop');
    expect(tester.widget<OutlinedButton>(stopBtn).onPressed, isNull);
    expect(find.text('INIT'), findsOneWidget);
  });

  testWidgets('ACTIVE state: shows version, device ID, auth state; Stop enabled', (tester) async {
    final bridge = _FakeBridge();
    final controller = await makeController(tester, bridge);
    await pumpScreen(tester, controller);

    bridge.emit(const EngineSnapshot(status: EngineStatus.active));
    await tester.pumpAndSettle();

    // v1.6.0 one-pager: a healthy engine keeps the surface clean — the
    // state badge shows ONLY when the engine is NOT active; the headline
    // ("Up to date" / "Syncing") carries the live status instead.
    expect(find.text('ACTIVE'), findsNothing);
    final stopBtn = find.widgetWithText(OutlinedButton, 'Stop');
    expect(tester.widget<OutlinedButton>(stopBtn).onPressed, isNotNull);
    final startBtn = find.widgetWithText(FilledButton, 'Start');
    expect(tester.widget<FilledButton>(startBtn).onPressed, isNull);

    // Identity + transport details live in Diagnostics since M6 (M6 kept the
    // Home tab human; the technical truth moved one hop away, not gone).
    await tester.pumpWidget(MaterialApp(
      // v1.10.0 (WS2): screens read AppLocalizations — install the
      // same delegate set the production app uses.
      localizationsDelegates: flowTestDelegates,
      supportedLocales: flowTestLocales,
      
      home: DiagnosticsScreen(controller: controller),
    ));
    await tester.pump();
    expect(find.textContaining('v2.1.6'), findsWidgets);
    expect(
      find.textContaining('AAAAAAA-BBBBBBB-CCCCCCC-DDDDDDD'),
      findsOneWidget,
    );
    expect(find.textContaining('TLS-pinned'), findsOneWidget);
  });

  testWidgets('ERROR state surfaces the native detail verbatim', (tester) async {
    final bridge = _FakeBridge();
    final controller = await makeController(tester, bridge);
    await pumpScreen(tester, controller);

    bridge.emit(const EngineSnapshot(
      status: EngineStatus.error,
      detail: 'engine crashed with exit code 2',
      exitCode: 2,
    ));
    await tester.pumpAndSettle();

    expect(find.text('ERROR'), findsOneWidget);
    expect(find.text('engine crashed with exit code 2'), findsOneWidget);
  });

  testWidgets('DISABLED state preserves the exit code evidence', (tester) async {
    final bridge = _FakeBridge();
    final controller = await makeController(tester, bridge);
    await pumpScreen(tester, controller);

    bridge.emit(const EngineSnapshot(status: EngineStatus.disabled, exitCode: 0));
    await tester.pumpAndSettle();

    expect(find.text('STOPPED'), findsOneWidget);
    expect(find.textContaining('exit code 0'), findsOneWidget);
    expect(find.textContaining('Configuration preserved'), findsOneWidget);
  });

  testWidgets('log console renders streamed engine lines', (tester) async {
    final bridge = _FakeBridge();
    final controller = await makeController(tester, bridge);
    await pumpScreen(tester, controller);

    bridge.emitLog('2026-10-11 INF Starting syncthing');
    bridge.emitLog('2026-10-11 INF My ID: AAAAAAA-BBBBBBB');
    await tester.pumpAndSettle();

    await tester.pumpWidget(MaterialApp(
      // v1.10.0 (WS2): screens read AppLocalizations — install the
      // same delegate set the production app uses.
      localizationsDelegates: flowTestDelegates,
      supportedLocales: flowTestLocales,
      
      home: DiagnosticsScreen(controller: controller),
    ));
    await tester.pump();
    expect(find.textContaining('Starting syncthing'), findsOneWidget);
    expect(find.textContaining('My ID: AAAAAAA-BBBBBBB'), findsOneWidget);
  });

  testWidgets('empty log console shows guidance, not fake output', (tester) async {
    final bridge = _FakeBridge();
    final controller = await makeController(tester, bridge);
    await pumpScreen(tester, controller);

    await tester.pumpWidget(MaterialApp(
      // v1.10.0 (WS2): screens read AppLocalizations — install the
      // same delegate set the production app uses.
      localizationsDelegates: flowTestDelegates,
      supportedLocales: flowTestLocales,
      
      home: DiagnosticsScreen(controller: controller),
    ));
    await tester.pump();
    expect(find.textContaining('No engine output yet'), findsOneWidget);
  });

  testWidgets('action buttons expose semantic labels', (tester) async {
    final bridge = _FakeBridge();
    final controller = await makeController(tester, bridge);
    await pumpScreen(tester, controller);

    expect(find.bySemanticsLabel('Start engine'), findsOneWidget);
    expect(find.bySemanticsLabel('Stop engine'), findsOneWidget);
    expect(find.bySemanticsLabel('Restart engine'), findsOneWidget);
  });
}
