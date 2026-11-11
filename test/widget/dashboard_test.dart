/// Widget tests for the v1.6.0 one-page Home: first-run onboarding, the
/// one-row transfer panel with smooth uptime, the app-bar activity/QR
/// sheets, and the Folders screen live listing. Fake bridge + fake REST
/// client — mocks live in tests only.
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import '../flow_l10n_test_support.dart';
import 'package:syncthing_flow/engine/dashboard_controller.dart';
import 'package:syncthing_flow/engine/engine_bridge.dart';
import 'package:syncthing_flow/engine/engine_controller.dart';
import 'package:syncthing_flow/engine/engine_state.dart';
import 'package:syncthing_flow/engine/files_controller.dart';
import 'package:syncthing_flow/engine/rest_client.dart';
import 'package:syncthing_flow/engine/sync_config_controller.dart';
import 'package:syncthing_flow/engine/sync_models.dart';
import 'package:syncthing_flow/storage/storage_bridge.dart';
import 'package:syncthing_flow/ui/folders_screen.dart';
import 'package:syncthing_flow/ui/status_screen.dart';

class _FakeBridge extends EngineBridge {
  _FakeBridge({this.configExists = true});

  final bool configExists;
  int permissionRequests = 0;

  final stateCtrl = StreamController<EngineSnapshot>.broadcast();
  final logCtrl = StreamController<String>.broadcast();

  void emit(EngineSnapshot s) => stateCtrl.add(s);

  @override
  Future<BootstrapInfo> bootstrap() async => BootstrapInfo(
        configExists: configExists,
        configDir: '/data/data/org.syncthing.modern/files',
        binaryPath: '/native/lib/libsyncthing.so',
        abi: 'arm64-v8a',
        versionName: '1.6.0',
        versionCode: 13,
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
      const EngineSnapshot(status: EngineStatus.active);

  @override
  Future<List<String>> getRecentLogs() async => const <String>[];

  @override
  Future<NotificationPermissionInfo> requestNotificationPermission() async {
    permissionRequests++;
    return const NotificationPermissionInfo(
      asked: true,
      granted: true,
      sdkInt: 34,
    );
  }

  @override
  Future<NotificationPermissionInfo> getNotificationPermissionState() async =>
      const NotificationPermissionInfo(
        asked: false,
        granted: true,
        sdkInt: 34,
      );

  @override
  Stream<EngineSnapshot> get stateStream => stateCtrl.stream;

  @override
  Stream<String> get logStream => logCtrl.stream;
}

int _scanPosts = 0;

/// Same bridge with a STARTING state pull: the v1.19.0 already-running
/// handshake only fires for ACTIVE, so tests that script their own
/// dashboard snapshots (and cannot dispose fake-async poll timers) use
/// this to keep the pre-handshake world (v1.18.1 convention).
class _StartingBridge extends _FakeBridge {
  @override
  Future<EngineSnapshot> getEngineState() async =>
      const EngineSnapshot(status: EngineStatus.starting);
}

Future<http.Response> _route(http.Request req) async {
  switch (req.url.path) {
    case '/rest/noauth/health':
      return http.Response('{"status":"OK"}', 200);
    case '/rest/system/version':
      return http.Response(
        '{"version":"v2.1.6","codename":"Hafnium Hornet",'
        '"os":"android","arch":"arm64","longVersion":"syncthing v2.1.6"}',
        200,
      );
    case '/rest/system/status':
      return http.Response(
        '{"myID":"AAAAAAA-BBBBBBB-CCCCCCC-DDDDDDD-'
        'EEEEEEE-FFFFFFF-GGGGGGG-HHHHHHH","uptime":42}',
        200,
      );
    case '/rest/db/scan':
      if (req.method == 'POST') {
        _scanPosts++;
        return http.Response('', 200);
      }
      return http.Response('method not allowed', 405);
    // v1.19.0: the already-running handshake authenticates at bootstrap,
    // so the dashboard poll cycle runs in this test — serve the full poll
    // surface (byte totals identical to the old hand-scripted snapshot).
    case '/rest/system/connections':
      return http.Response(
        '{"total":{"inBytesTotal":12582912,"outBytesTotal":5242880},'
        '"connections":{}}',
        200,
      );
    case '/rest/config/folders':
      return http.Response('[]', 200);
    case '/rest/config/devices':
      return http.Response('[]', 200);
    case '/rest/events':
      return http.Response('[]', 200);
    default:
      return http.Response('not found', 404);
  }
}

EngineController _engine(_FakeBridge bridge) => EngineController(
      bridge: bridge,
      clientFactory: ({required guiAddress, required apiKey, pinnedCertSha256}) {
        return SyncthingRestClient(
          guiAddress: guiAddress,
          apiKey: apiKey,
          pinnedCertSha256: pinnedCertSha256,
          client: MockClient(_route),
        );
      },
    );

DashboardSnapshot _snapshot({
  List<EngineEvent> events = const [],
  String? connectionsError,
  List<FolderConfig> folderConfigs = const [],
}) {
  return DashboardSnapshot(
    updatedAt: DateTime.now(),
    systemStatus: const SystemStatus(
      myId: 'AAAAAAA-BBBBBBB-CCCCCCC-DDDDDDD-EEEEEEE-FFFFFFF-GGGGGGG-HHHHHHH',
      uptimeSeconds: 42,
    ),
    inRate: 1024 * 1024 * 1.5,
    outRate: 1024 * 2.0,
    totalInBytes: 1024 * 1024 * 12,
    totalOutBytes: 1024 * 1024 * 5,
    recentEvents: events,
    connectionsError: connectionsError,
    folderConfigs: folderConfigs,
  );
}

void main() {
  Widget wrap(StatusScreen screen) => MaterialApp(
      // v1.10.0 (WS2): screens read AppLocalizations — install the
      // same delegate set the production app uses.
      localizationsDelegates: flowTestDelegates,
      supportedLocales: flowTestLocales,
      home: screen);

  testWidgets('first run shows onboarding and does NOT generate silently',
      (tester) async {
    final bridge = _FakeBridge(configExists: false);
    final controller = _engine(bridge);
    await controller.bootstrap();

    await tester.pumpWidget(wrap(StatusScreen(controller: controller, animateRing: false)));
    await tester.pumpAndSettle();

    expect(find.text('Welcome to Syncthing Flow'), findsOneWidget);
    expect(
      find.text('Create engine configuration'),
      findsOneWidget,
    );
    expect(bridge.permissionRequests, 0);
    controller.dispose();
  });

  testWidgets('pressing the onboarding button creates the configuration',
      (tester) async {
    final bridge = _FakeBridge(configExists: false);
    final controller = _engine(bridge);
    await controller.bootstrap();

    await tester.pumpWidget(wrap(StatusScreen(controller: controller, animateRing: false)));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Create engine configuration'));
    await tester.pumpAndSettle();

    expect(bridge.permissionRequests, 1);
    expect(controller.onboardingRequired, isFalse);
    expect(find.text('Welcome to Syncthing Flow'), findsNothing);
    controller.dispose();
  });

  testWidgets('home shows the ONE-ROW transfer panel (download/upload/uptime) '
      'and the uptime ticks smoothly instead of jumping', (tester) async {
    // ACTIVE bridge on purpose: the uptime column gates on engineActive.
    // The client's health endpoint deliberately fails, so the v1.19.0
    // already-running handshake fails honestly and the poll cycle never
    // arms — the hand-scripted snapshot stays authoritative and the fake
    // wall clock stays the only time source (the real-clock anchors a live
    // poll refreshes would make the interpolated 45s assertion flaky).
    final bridge = _FakeBridge();
    final controller = EngineController(
      bridge: bridge,
      clientFactory: ({required guiAddress, required apiKey,
          pinnedCertSha256}) =>
          SyncthingRestClient(
            guiAddress: guiAddress,
            apiKey: apiKey,
            pinnedCertSha256: pinnedCertSha256,
            client: MockClient((req) async {
              if (req.url.path == '/rest/noauth/health') {
                return http.Response('{"status":"unavailable"}', 503);
              }
              return _route(req);
            }),
          ),
    );
    await controller.bootstrap();

    final dashboard = DashboardController(engine: controller)
      ..snapshot = _snapshot();

    // Fake wall clock: advances only when the test steps it (the production
    // default is DateTime.now — this seam exists for exactly this test).
    var fakeNow = DateTime.now();

    await tester.pumpWidget(wrap(StatusScreen(
      controller: controller,
      dashboard: dashboard,
      animateRing: false,
      clock: () => fakeNow,
    )));
    await tester.pumpAndSettle();

    // One row, three columns, rate over total — and NO version label, NO
    // old section cards. The app bar carries the app name on the left.
    expect(find.text('Syncthing Flow'), findsOneWidget);
    expect(find.text('DOWNLOAD'), findsOneWidget);
    expect(find.text('UPLOAD'), findsOneWidget);
    expect(find.text('UPTIME'), findsOneWidget);
    expect(find.text('total 12.0 MiB'), findsOneWidget);
    expect(find.text('total 5.00 MiB'), findsOneWidget);
    expect(find.text('42s'), findsOneWidget);
    expect(find.text('Folders'), findsNothing);
    expect(find.text('Devices'), findsNothing);
    expect(find.text('Recent activity'), findsNothing);
    expect(find.byType(NavigationBar), findsNothing);
    // The brand header carries NO version/build line. (The build identity
    // still lives in the technical overlay + Settings — M5 honesty contract
    // for device bug reports — but never on the visible one-pager surface.)

    // Interpolated uptime: step the fake clock 3 s and let one periodic
    // tick fire — the SAME surface reads 45s, no poll needed.
    fakeNow = fakeNow.add(const Duration(seconds: 3));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('45s'), findsOneWidget);

    dashboard.dispose();
    controller.dispose();
  });

  testWidgets('engine read failures render ABOVE the transfer panel '
      'without moving anything', (tester) async {
    final bridge = _StartingBridge();
    final controller = _engine(bridge);
    await controller.bootstrap();

    final dashboard = DashboardController(engine: controller)
      ..snapshot = _snapshot(
        connectionsError:
            'cannot reach engine: Broken pipe (errno 32)',
      );

    await tester.pumpWidget(wrap(StatusScreen(
      controller: controller,
      dashboard: dashboard,
      animateRing: false,
    )));
    await tester.pumpAndSettle();

    // The verbatim engine failure, one line above the panel — NOT inside it.
    final errorFinder = find.textContaining('Connection read failed:');
    expect(errorFinder, findsOneWidget);
    expect(find.textContaining('Broken pipe'), findsOneWidget);
    final errorTop = tester.getTopLeft(errorFinder).dy;
    final panelTop = tester.getTopLeft(find.text('DOWNLOAD')).dy;
    expect(errorTop, lessThan(panelTop));

    // The slot is reserved even with NO error: removing the error must not
    // move the transfer panel (no elements moving).
    final panelTopBefore = panelTop;
    dashboard.snapshot = _snapshot();
    dashboard.notifyListeners();
    await tester.pumpAndSettle();
    expect(find.textContaining('Connection read failed:'), findsNothing);
    expect(
      tester.getTopLeft(find.text('DOWNLOAD')).dy,
      panelTopBefore,
      reason: 'the error slot keeps its height so the panel never shifts',
    );

    dashboard.dispose();
    controller.dispose();
  });

  testWidgets('v1.8.0: the state badge appears in a FIXED slot — the '
      'living mark neither resizes nor moves', (tester) async {
    tester.view.physicalSize = const Size(400, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final bridge = _FakeBridge();
    final controller = _engine(bridge);
    await controller.bootstrap();

    final dashboard = DashboardController(engine: controller)
      ..snapshot = _snapshot();

    await tester.pumpWidget(wrap(StatusScreen(
      controller: controller,
      dashboard: dashboard,
      animateRing: false,
    )));
    await tester.pumpAndSettle();

    // Healthy engine: no badge, mark at 90% width.
    double ringSize() => tester
        .widgetList<CustomPaint>(find.byType(CustomPaint))
        .map((c) => c.size.width)
        .reduce((a, b) => a > b ? a : b);
    final healthyRing = ringSize();
    final healthyPanelTop = tester.getTopLeft(find.text('DOWNLOAD')).dy;
    expect(find.text('STOPPED'), findsNothing);

    // Engine goes down: the badge + detail line appear in their reserved
    // slots below the mark — the mark keeps its EXACT size and position,
    // and the transfer panel does not move either.
    bridge.emit(const EngineSnapshot(status: EngineStatus.disabled, exitCode: 0));
    await tester.pumpAndSettle();

    expect(find.text('STOPPED'), findsOneWidget);
    expect(ringSize(), healthyRing,
        reason: 'the mark box is constant across engine states');
    expect(
      tester.getTopLeft(find.text('DOWNLOAD')).dy,
      healthyPanelTop,
      reason: 'the chip/text slots are pre-reserved above the error slot',
    );

    dashboard.dispose();
    controller.dispose();
  });

  testWidgets('connection details open as a bottom sheet, never push '
      'the page content down', (tester) async {
    final bridge = _FakeBridge();
    final controller = _engine(bridge);
    await controller.bootstrap();

    final dashboard = DashboardController(engine: controller)
      ..snapshot = _snapshot();

    await tester.pumpWidget(wrap(StatusScreen(
      controller: controller,
      dashboard: dashboard,
      animateRing: false,
    )));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Connection details'));
    await tester.pumpAndSettle();

    // The sheet renders the REST/transport truth (RestInfoView content).
    expect(find.text('Endpoint'), findsOneWidget);

    dashboard.dispose();
    controller.dispose();
  });

  testWidgets('Rescan all folders POSTs /rest/db/scan per folder and '
      'reports honestly', (tester) async {
    _scanPosts = 0;
    final bridge = _StartingBridge();
    final controller = _engine(bridge);
    await controller.bootstrap();

    final dashboard = DashboardController(engine: controller)
      ..snapshot = _snapshot(folderConfigs: const [
        FolderConfig(
          id: 'photos',
          label: 'Photos',
          path: '/photos',
          type: 'sendreceive',
          paused: false,
          deviceIds: [],
        ),
        FolderConfig(
          id: 'docs',
          label: '',
          path: '/docs',
          type: 'sendreceive',
          paused: false,
          deviceIds: [],
        ),
      ]);

    await tester.pumpWidget(wrap(StatusScreen(
      controller: controller,
      dashboard: dashboard,
      animateRing: false,
    )));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Rescan all folders'));
    await tester.pumpAndSettle();

    expect(_scanPosts, 2, reason: 'one POST /rest/db/scan per folder');
    expect(find.textContaining('Rescan requested for 2 folder(s)'),
        findsOneWidget);

    dashboard.dispose();
    controller.dispose();
  });

  testWidgets('QR sheet: copy/share buttons visible without scrolling '
      'on a small phone', (tester) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final bridge = _FakeBridge();
    final controller = _engine(bridge);
    await controller.bootstrap();
    controller.localDeviceId =
        'AAAAAAA-BBBBBBB-CCCCCCC-DDDDDDD-EEEEEEE-FFFFFFF-GGGGGGG-HHHHHHH';

    final dashboard = DashboardController(engine: controller)..snapshot = _snapshot();

    await tester.pumpWidget(wrap(StatusScreen(
      controller: controller,
      dashboard: dashboard,
      animateRing: false,
    )));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('My device ID (QR)'));
    await tester.pumpAndSettle();

    // Both action buttons sit fully inside the visible sheet — scrolling
    // to reach them was the defect.
    final screenHeight = tester.view.physicalSize.height /
        tester.view.devicePixelRatio;
    final copyBottom = tester.getBottomRight(find.text('Copy')).dy;
    final shareBottom = tester.getBottomRight(find.text('Share')).dy;
    expect(copyBottom, lessThanOrEqualTo(screenHeight));
    expect(shareBottom, lessThanOrEqualTo(screenHeight));

    dashboard.dispose();
    controller.dispose();
  });

  testWidgets('recent activity opens from the app bar like connection details',
      (tester) async {
    final bridge = _StartingBridge();
    final controller = _engine(bridge);
    await controller.bootstrap();

    final dashboard = DashboardController(engine: controller)
      ..snapshot = _snapshot(events: [
        const EngineEvent(
          id: 7,
          type: 'DeviceConnected',
          time: '2026-10-14T06:00:00Z',
          data: {'id': 'BBBBBBB-CCCCCCC'},
        ),
      ]);

    await tester.pumpWidget(wrap(StatusScreen(
      controller: controller,
      dashboard: dashboard,
      animateRing: false,
    )));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Recent activity'));
    await tester.pumpAndSettle();

    expect(find.text('Recent activity'), findsOneWidget);
    expect(find.textContaining('Device BBBBBBB-CCCCCCC connected'), findsOneWidget);

    dashboard.dispose();
    controller.dispose();
  });

  testWidgets('the app bar QR button opens this device ID sheet',
      (tester) async {
    final bridge = _FakeBridge();
    final controller = _engine(bridge);
    await controller.bootstrap();
    controller.localDeviceId =
        'AAAAAAA-BBBBBBB-CCCCCCC-DDDDDDD-EEEEEEE-FFFFFFF-GGGGGGG-HHHHHHH';

    final dashboard = DashboardController(engine: controller)..snapshot = _snapshot();

    await tester.pumpWidget(wrap(StatusScreen(
      controller: controller,
      dashboard: dashboard,
      animateRing: false,
    )));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('My device ID (QR)'));
    await tester.pumpAndSettle();

    expect(find.text('Device ID'), findsOneWidget);
    expect(
      find.textContaining('AAAAAAA-BBBBBBB-CCCCCCC-DDDDDDD'),
      findsOneWidget,
    );
    expect(find.text('Copy'), findsOneWidget);

    dashboard.dispose();
    controller.dispose();
  });

  testWidgets('the living mark rides at 90% of screen width (v1.8.0, '
      'geometry scaled 1.18x inside the box)',
      (tester) async {
    tester.view.physicalSize = const Size(400, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final bridge = _FakeBridge();
    final controller = _engine(bridge);
    await controller.bootstrap();

    final dashboard = DashboardController(engine: controller)..snapshot = _snapshot();

    await tester.pumpWidget(wrap(StatusScreen(
      controller: controller,
      dashboard: dashboard,
      animateRing: false,
    )));
    await tester.pumpAndSettle();

    // The hero mark renders at exactly 90% of screen width (v1.8.0; the
    // painter scales the geometry 1.18x inside the box, so the VISIBLE ring
    // grew ~29% vs the old 82% box without any overflow risk).
    final ringPaints = tester
        .widgetList<CustomPaint>(find.byType(CustomPaint))
        .map((c) => c.size.width)
        .toList();
    expect(ringPaints, contains(400 * 0.90));

    dashboard.dispose();
    controller.dispose();
  });

  testWidgets('folders screen renders FULL-FEATURED live cards: status, '
      'size, file count and the sync progress bar', (tester) async {
    final engine = EngineController(bridge: _FoldersFakeBridge());
    await engine.bootstrap();
    final config = SyncConfigController(engine: engine)
      ..folders = const [
        FolderConfig(
          id: 'vx',
          label: 'Photos',
          path: '/storage/photos',
          type: 'sendreceive',
          paused: false,
          deviceIds: [],
        ),
        FolderConfig(
          id: 'docs',
          label: 'Docs',
          path: '/storage/docs',
          type: 'sendreceive',
          paused: false,
          deviceIds: [],
        ),
      ];
    final dashboard = DashboardController(engine: engine)
      ..snapshot = DashboardSnapshot(
        updatedAt: DateTime.now(),
        folderConfigs: config.folders,
        folderStatuses: {
          'vx': const FolderStatus(
            state: 'idle',
            globalBytes: 1024 * 1024 * 12,
            localBytes: 1024 * 1024 * 12,
            needBytes: 0,
            globalFiles: 120,
            localFiles: 120,
            needFiles: 0,
            pullErrors: 0,
            errors: 0,
          ),
          // Half-synced: progress bar must show.
          'docs': FolderStatus(
            state: 'syncing',
            globalBytes: 1024 * 1024 * 10,
            localBytes: 1024 * 1024 * 5,
            needBytes: 1024 * 1024 * 5,
            globalFiles: 40,
            localFiles: 20,
            needFiles: 20,
            pullErrors: 0,
            errors: 0,
          ),
        },
      );

    await tester.pumpWidget(MaterialApp(
      // v1.10.0 (WS2): screens read AppLocalizations — install the
      // same delegate set the production app uses.
      localizationsDelegates: flowTestDelegates,
      supportedLocales: flowTestLocales,
      
      home: FoldersScreen(
        config: config,
        storage: _FoldersFakeStorage(),
        filesController: FilesController(
          engine: engine,
          config: config,
          dashboard: dashboard,
        ),
        dashboard: dashboard,
        engineActive: true,
        restReady: true,
      ),
    ));
    await tester.pumpAndSettle();

    // Live status + size + file count.
    expect(find.text('Photos'), findsOneWidget);
    expect(find.text('UP TO DATE'), findsOneWidget);
    expect(find.text('12.0 MiB · 120 / 120 files'), findsOneWidget);

    // Syncing folder: SYNCING badge, remaining line, progress bar present.
    expect(find.text('SYNCING'), findsOneWidget);
    expect(find.text('5.00 MiB of 10.0 MiB · 20 / 40 files'), findsOneWidget);
    expect(find.text('50%'), findsOneWidget);
    final progress = find.byType(LinearProgressIndicator);
    expect(progress, findsOneWidget);
    expect(tester.widget<LinearProgressIndicator>(progress).value, closeTo(0.5, 0.01));

    dashboard.dispose();
    config.dispose();
    engine.dispose();
  });
}

/// Shared doubles for the Folders live-listing test.
class _FoldersFakeBridge extends EngineBridge {
  final stateCtrl = StreamController<EngineSnapshot>.broadcast();
  final logCtrl = StreamController<String>.broadcast();

  @override
  Future<BootstrapInfo> bootstrap() async => const BootstrapInfo(
        configExists: true,
        configDir: '/data/data/org.syncthing.modern/files',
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
      const EngineSnapshot(status: EngineStatus.active);

  @override
  Stream<EngineSnapshot> get stateStream => stateCtrl.stream;

  @override
  Stream<String> get logStream => logCtrl.stream;
}

class _FoldersFakeStorage extends StorageBridge {
  @override
  Future<PickedFolder?> pickFolder() async => null;

  @override
  Future<bool> hasStorageAccess() async => false;

  @override
  Future<StorageAccessRequestResult> requestStorageAccess() async =>
      const StorageAccessRequestResult(granted: true);

  @override
  Future<String> appStorageDir() async => '/data';

  @override
  Future<bool> pathExists(String path) async => false;

  @override
  Future<void> shareText(String text) async {}
}
