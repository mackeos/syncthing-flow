// EngineController regression tests for the first-run TLS pin race observed
// on device (build 1.0.1+3): the engine writes https-cert.pem only during its
// first start, so a REST client built during bootstrap has no pin and, under
// the fail-closed trust model (D7), rejects every certificate — permanently,
// unless the pin is re-read and the client rebuilt. Mocks live in tests only.
library;

import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:syncthing_flow/engine/engine_bridge.dart';
import 'package:syncthing_flow/engine/engine_controller.dart';
import 'package:syncthing_flow/engine/engine_state.dart';
import 'package:syncthing_flow/engine/rest_client.dart';

class _FakeBridge extends EngineBridge {
  _FakeBridge({
    this.configExists = true,
    this.ensureConfigReady = true,
    this.configError,
  });

  final bool configExists;
  final bool ensureConfigReady;

  /// When set, getConfigInfo throws this — simulating the typed native
  /// failure introduced with the D12 bridge error contract.
  final PlatformExceptionWithCode? configError;

  int ensureConfigCalls = 0;
  int certFingerprintReads = 0;
  int permissionRequests = 0;
  String? certFingerprintValue;

  final _state = StreamController<EngineSnapshot>.broadcast();
  final _logs = StreamController<String>.broadcast();

  void emitState(EngineSnapshot snapshot) => _state.add(snapshot);

  @override
  Future<BootstrapInfo> bootstrap() async => BootstrapInfo(
        configExists: configExists,
        configDir: '/data/user/0/org.syncthing.modern/files',
        binaryPath: '/data/app/libsyncthing.so',
        abi: 'arm64-v8a',
      );

  @override
  Future<bool> ensureConfig() async {
    ensureConfigCalls++;
    return ensureConfigReady;
  }

  @override
  Future<GuiConfigInfo> getConfigInfo() async {
    final error = configError;
    if (error != null) throw error;
    return const GuiConfigInfo(guiAddress: '127.0.0.1:8384', apiKey: 'test-key');
  }

  @override
  Future<String?> getCertFingerprint() async {
    certFingerprintReads++;
    return certFingerprintValue;
  }

  @override
  Future<EngineSnapshot> getEngineState() async =>
      const EngineSnapshot(status: EngineStatus.init);

  @override
  Future<List<String>> getRecentLogs() async => const <String>[];

  @override
  Future<NotificationPermissionInfo> requestNotificationPermission() async {
    permissionRequests++;
    return const NotificationPermissionInfo(
      asked: true,
      granted: null,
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
  Stream<EngineSnapshot> get stateStream => _state.stream;

  @override
  Stream<String> get logStream => _logs.stream;
}

const _fakeVersionJson = '{"version":"v2.1.6","codename":"Hafnium Hornet",'
    '"os":"android","arch":"arm64","longVersion":"syncthing v2.1.6"}';
const _fakeStatusJson = '{"myID":"AAAAAAA-BBBBBBB-CCCCCCC-DDDDDDD-'
    'EEEEEEE-FFFFFFF-GGGGGGG-HHHHHHH"}';

Future<http.Response> _route(http.Request req) async {
  switch (req.url.path) {
    case '/rest/noauth/health':
      return http.Response('{"status":"OK"}', 200);
    case '/rest/system/version':
      return http.Response(_fakeVersionJson, 200);
    case '/rest/system/status':
      return http.Response(_fakeStatusJson, 200);
    default:
      return http.Response('not found', 404);
  }
}

void main() {
  test('bootstrap builds the client with the pin available at that time',
      () async {
    final bridge = _FakeBridge()..certFingerprintValue = 'a' * 64;
    final pins = <String?>[];
    final controller = EngineController(
      bridge: bridge,
      clientFactory: ({required guiAddress, required apiKey, pinnedCertSha256}) {
        pins.add(pinnedCertSha256);
        return SyncthingRestClient(
          guiAddress: guiAddress,
          apiKey: apiKey,
          pinnedCertSha256: pinnedCertSha256,
          client: MockClient(_route),
        );
      },
    );

    await controller.bootstrap();

    expect(controller.bootstrapError, isNull);
    expect(pins, ['a' * 64]);
    controller.dispose();
  });

  test('first run: ACTIVE event after the cert appears rebuilds the client '
      'with the fresh pin and reads REST', () async {
    // Reproduces build 1.0.1+3 on device: during bootstrap there is no
    // certificate yet (engine not started), so the pin is null.
    final bridge = _FakeBridge()..certFingerprintValue = null;
    final pins = <String?>[];
    late EngineController controller;
    controller = EngineController(
      bridge: bridge,
      clientFactory: ({required guiAddress, required apiKey, pinnedCertSha256}) {
        pins.add(pinnedCertSha256);
        return SyncthingRestClient(
          guiAddress: guiAddress,
          apiKey: apiKey,
          pinnedCertSha256: pinnedCertSha256,
          client: MockClient(_route),
        );
      },
    );

    await controller.bootstrap();
    expect(pins, [null]); // fail-closed client until the cert exists

    // Engine start wrote the certificate and reached ACTIVE.
    bridge.certFingerprintValue = 'b' * 64;
    bridge.emitState(const EngineSnapshot(status: EngineStatus.active));
    await pumpEventQueue();
    await controller.refreshesSettled();

    expect(pins.length, 2);
    expect(pins.last, 'b' * 64);
    expect(controller.restAuthState, RestAuthState.authenticated);
    expect(controller.version?.version, 'v2.1.6');
    expect(controller.localDeviceId, isNotNull);
    expect(controller.restFailureDetail, isNull);
    controller.dispose();
  });

  test('manual retry after a first-run failure heals the pin and succeeds',
      () async {
    final bridge = _FakeBridge()..certFingerprintValue = null;
    final pins = <String?>[];
    final controller = EngineController(
      bridge: bridge,
      clientFactory: ({required guiAddress, required apiKey, pinnedCertSha256}) {
        pins.add(pinnedCertSha256);
        return SyncthingRestClient(
          guiAddress: guiAddress,
          apiKey: apiKey,
          pinnedCertSha256: pinnedCertSha256,
          client: MockClient(_route),
        );
      },
    );

    await controller.bootstrap();
    expect(controller.restAuthState, RestAuthState.notChecked);

    // Certificate exists now (user pressed retry after the engine came up).
    bridge.certFingerprintValue = 'c' * 64;
    await controller.refreshRestInfo();

    expect(pins.last, 'c' * 64);
    expect(controller.restAuthState, RestAuthState.authenticated);
    expect(controller.restFailureDetail, isNull);
    controller.dispose();
  });

  test('first run defers identity creation to an explicit user action (M2)',
      () async {
    // M2 onboarding: bootstrap must NOT generate anything on a fresh install.
    final bridge = _FakeBridge(configExists: false);
    final controller = EngineController(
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

    await controller.bootstrap();

    expect(controller.onboardingRequired, isTrue);
    expect(bridge.ensureConfigCalls, 0);
    expect(controller.bootstrapError, isNull);
    expect(controller.guiConfig, isNull);
    expect(controller.restClient, isNull);
    controller.dispose();
  });

  test('completeOnboarding generates the identity exactly once and reads '
      'credentials', () async {
    final bridge = _FakeBridge(configExists: false, ensureConfigReady: true);
    final controller = EngineController(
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

    await controller.bootstrap();
    final ready = await controller.completeOnboarding();

    expect(ready, isTrue);
    expect(bridge.ensureConfigCalls, 1);
    expect(controller.onboardingRequired, isFalse);
    expect(controller.guiConfig, isNotNull);
    expect(controller.restClient, isNotNull);
    // The notification permission is requested as part of onboarding.
    expect(bridge.permissionRequests, 1);
    controller.dispose();
  });

  test('completeOnboarding reports an honest error when generate fails',
      () async {
    final bridge = _FakeBridge(configExists: false, ensureConfigReady: false);
    final controller = EngineController(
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

    await controller.bootstrap();
    final ready = await controller.completeOnboarding();

    expect(ready, isFalse);
    expect(bridge.ensureConfigCalls, 1);
    expect(controller.bootstrapError, isNotNull);
    expect(controller.onboardingRequired, isTrue);
    expect(controller.guiConfig, isNull);
    controller.dispose();
  });

  test('a typed native config-read failure surfaces with code and diagnostics',
      () async {
    // D12 regression (device-test rounds 4 and 5): when the native config read
    // fails, the failure must reach the UI as a typed error carrying
    // secret-free diagnostics — never as a silent MissingPluginException,
    // which is what a checked exception crossing JNI produced on device.
    final bridge = _FakeBridge(
      configError: PlatformExceptionWithCode(
        'configUnreadable',
        'config.xml unreadable (0 bytes): dom: SAXParseException; '
            'scan: no <gui> element in raw markup',
      ),
    );
    final controller = EngineController(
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

    await controller.bootstrap();

    expect(controller.bootstrapError, contains('configUnreadable'));
    expect(controller.bootstrapError, contains('config.xml unreadable'));
    expect(controller.guiConfig, isNull);
    controller.dispose();
  });
}
