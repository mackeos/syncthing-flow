/// v1.13.0 — GUI access credentials: pure decision rules, the REST client's
/// config/gui contract, and the SyncConfigController honest-failure
/// regression for the v1.12.0 share defect (share → second isolate →
/// "Null check operator used on a null value" on folder creation).
///
/// The REST shapes below are the ones captured from the REAL engine binary
/// (host build, scripts/verify_gui_credentials_v1130.sh — 16/16 PASS).
library;

import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:syncthing_flow/engine/engine_bridge.dart';
import 'package:syncthing_flow/engine/engine_controller.dart';
import 'package:syncthing_flow/engine/engine_state.dart';
import 'package:syncthing_flow/engine/gui_access_rules.dart';
import 'package:syncthing_flow/engine/rest_client.dart';
import 'package:syncthing_flow/engine/sync_config_controller.dart';
import 'package:syncthing_flow/engine/sync_models.dart';

SyncthingRestClient clientWith(MockClientHandler handler) {
  return SyncthingRestClient(
    guiAddress: '127.0.0.1:8384',
    apiKey: 'test-key',
    pinnedCertSha256: null,
    client: MockClient(handler),
  );
}

Map<String, Object?> decodeBody(String raw) =>
    raw.isEmpty ? {} : (jsonDecode(raw) as Map).cast<String, Object?>();

/// Verbatim shape from the host-engine verification run (pretty-printed by
/// the engine; the parser must not care about whitespace). The hash is a
/// REAL bcrypt string captured in the run.
const String guiJsonOn =
    '{"enabled":true,"address":"127.0.0.1:8384","user":"gui-user",'
    '"password":"\$2a\$10\$BLdHVRawpiPAUvEPBS3y6O/IwMbuNZNMyUBpL50cMKgX9HRir7jte",'
    '"authMode":"static","useTLS":false,'
    '"apiKey":"w7zPTUW4pCTRfZV7gj9AYghayfMcNs7A","theme":"default",'
    '"sendBasicAuthPrompt":false,"sessionCookieDurationS":604800}';

void main() {
  group('guiCredentialSaveIssue', () {
    test('protection OFF requires user, password and confirm', () {
      expect(
        guiCredentialSaveIssue(
            authEnabled: false, user: '', password: 'pw', confirm: 'pw'),
        GuiSaveIssue.userRequired,
      );
      expect(
        guiCredentialSaveIssue(
            authEnabled: false, user: 'u', password: '', confirm: ''),
        GuiSaveIssue.passwordRequired,
      );
      expect(
        guiCredentialSaveIssue(
            authEnabled: false, user: 'u', password: 'pw', confirm: 'px'),
        GuiSaveIssue.confirmMismatch,
      );
      expect(
        guiCredentialSaveIssue(
            authEnabled: false, user: 'u', password: 'pw', confirm: 'pw'),
        GuiSaveIssue.none,
      );
    });

    test('protection ON allows blank password (keep current), still checks '
        'a typed one', () {
      expect(
        guiCredentialSaveIssue(
            authEnabled: true, user: 'u', password: '', confirm: ''),
        GuiSaveIssue.none,
      );
      expect(
        guiCredentialSaveIssue(
            authEnabled: true, user: 'u', password: 'new', confirm: 'nope'),
        GuiSaveIssue.confirmMismatch,
      );
      expect(
        guiCredentialSaveIssue(
            authEnabled: true, user: 'u', password: 'new', confirm: 'new'),
        GuiSaveIssue.none,
      );
      expect(
        guiCredentialSaveIssue(
            authEnabled: true, user: '', password: '', confirm: ''),
        GuiSaveIssue.userRequired,
      );
    });

    test('guiSaveSendsPassword drives the confirm field visibility', () {
      expect(guiSaveSendsPassword(authEnabled: false, password: ''), isTrue);
      expect(guiSaveSendsPassword(authEnabled: true, password: ''), isFalse);
      expect(guiSaveSendsPassword(authEnabled: true, password: 'x'), isTrue);
    });
  });

  group('GuiAccessConfig', () {
    test('parses the verified engine shape (hash kept as-is)', () {
      final config = GuiAccessConfig.fromJson(
        {
          'user': 'gui-user',
          'password':
              '\$2a\$10\$BLdHVRawpiPAUvEPBS3y6O/IwMbuNZNMyUBpL50cMKgX9',
        },
      );
      expect(config.user, 'gui-user');
      expect(config.passwordHash, startsWith('\$2a\$'));
      expect(config.authEnabled, isTrue);
    });

    test('empty user OR empty password means auth disabled', () {
      expect(GuiAccessConfig(user: '', passwordHash: '').authEnabled, isFalse);
      expect(GuiAccessConfig(user: 'u', passwordHash: '').authEnabled, isFalse);
      expect(
        GuiAccessConfig(user: '', passwordHash: '\$2a\$10\$x').authEnabled,
        isFalse,
      );
    });
  });

  group('SyncthingRestClient gui credentials (verified contract)', () {
    test('configGui() parses the real GET shape', () async {
      final c = clientWith((req) async {
        expect(req.url.path, '/rest/config/gui');
        expect(req.headers['X-API-Key'], 'test-key');
        return http.Response(guiJsonOn, 200);
      });
      final gui = await c.configGui();
      expect(gui.user, 'gui-user');
      expect(gui.passwordHash, startsWith('\$2a\$10\$'));
      expect(gui.authEnabled, isTrue);
      c.close();
    });

    test('updateGuiCredentials sends user+password PATCH (enable path)',
        () async {
      String? method;
      String? path;
      Map<String, Object?>? body;
      final c = clientWith((req) async {
        method = req.method;
        path = req.url.path;
        body = decodeBody(req.body);
        return http.Response('', 200);
      });
      await c.updateGuiCredentials(user: 'gui-user', password: 's3cret-pw');
      expect(method, 'PATCH');
      expect(path, '/rest/config/gui');
      expect(body, {'user': 'gui-user', 'password': 's3cret-pw'});
      c.close();
    });

    test('omitting the password keeps the stored hash (no password key sent)',
        () async {
      Map<String, Object?>? body;
      final c = clientWith((req) async {
        body = decodeBody(req.body);
        return http.Response('', 200);
      });
      await c.updateGuiCredentials(user: 'owner2');
      expect(body, {'user': 'owner2'});
      c.close();
    });

    test('empty user + empty password disables GUI authentication', () async {
      Map<String, Object?>? body;
      final c = clientWith((req) async {
        body = decodeBody(req.body);
        return http.Response('', 200);
      });
      await c.updateGuiCredentials(user: '', password: '');
      expect(body, {'user': '', 'password': ''});
      c.close();
    });
  });

  group('SyncConfigController honest failure without a REST client '
      '(v1.12.0 split-brain regression)', () {
    test('createFolder with a null client fails honestly instead of crashing',
        () async {
      // A controller whose engine never bootstrapped has no authenticated
      // REST client — the exact state of the v1.12.0 second isolate.
      final engine = EngineController(
        bridge: _NoConfigBridge(),
        clientFactory: ({
          required String guiAddress,
          required String apiKey,
          required String? pinnedCertSha256,
        }) =>
            throw StateError('client factory must not be reached'),
      );
      final config = SyncConfigController(engine: engine);
      final result = await config.createFolder(
        const FolderConfig(
          id: 'abcdx-efghx',
          label: 'x',
          path: '/storage/emulated/0/x',
          type: 'sendreceive',
          paused: false,
          deviceIds: [],
          fsWatcherEnabled: true,
        ),
      );
      expect(result.isFailed, isTrue);
      expect(result.error, contains('Engine is not ready'));
      engine.dispose();
      config.dispose();
    });

    test('every mutation path returns the same honest failure', () async {
      final engine = EngineController(bridge: _NoConfigBridge());
      final config = SyncConfigController(engine: engine);
      final results = <MutationResult>[
        await config.deleteFolder('f'),
        await config.createDevice(const DeviceConfig(
          deviceId:
              'AAAAAAA-BBBBBBB-CCCCCCC-DDDDDDD-EEEEEEE-FFFFFFF-GGGGGGG-HHHHHHH',
          name: 'n',
          addresses: ['dynamic'],
          paused: false,
        )),
        await config.deleteDevice('d'),
        await config.restartEngine(),
      ];
      for (final r in results) {
        expect(r.isFailed, isTrue);
        expect(r.error, contains('Engine is not ready'));
      }
      engine.dispose();
      config.dispose();
    });
  });
}

/// Bridge double that reports NO configuration — the engine (and therefore
/// the REST client) never comes up.
class _NoConfigBridge extends EngineBridge {
  @override
  Future<BootstrapInfo> bootstrap() async => const BootstrapInfo(
        configExists: false,
        configDir: '/data/user/0/com.mackeos.syncflow/files',
        binaryPath: '/native/lib/libsyncthing.so',
        abi: 'arm64-v8a',
      );

  @override
  Future<bool> ensureConfig() async => true;

  @override
  // EngineSnapshot's const-ness depends on its own class decl; non-const is
  // always safe here.
  Future<EngineSnapshot> getEngineState() async =>
      EngineSnapshot(status: EngineStatus.init);

  @override
  Stream<EngineSnapshot> get stateStream => const Stream.empty();

  @override
  Stream<String> get logStream => const Stream.empty();
}
