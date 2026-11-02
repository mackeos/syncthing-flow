/// REST-client tests for the M3 mutation surface. Every request shape here
/// was captured by executing the REAL pinned engine v2.1.6
/// (scripts/rest_verify_m3.sh + scripts/pairing_e2e.sh; responses preserved
/// in test/fixtures/m3-*.json and docs/REST-VERIFICATION.md). Mocks live in
/// tests only — production talks to the real engine over TLS with pinning.
library;

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:syncthing_flow/engine/rest_client.dart';
import 'package:syncthing_flow/engine/sync_models.dart';

void main() {
  late http.Client mockClient;
  late List<http.Request> sent;
  late SyncthingRestClient client;

  Future<http.Response> Function(http.Request) handler =
      (_) async => http.Response('', 200);

  setUp(() {
    sent = [];
    handler = (_) async => http.Response('', 200);
    mockClient = MockClient((request) async {
      sent.add(request);
      return handler(request);
    });
    client = SyncthingRestClient(
      guiAddress: '127.0.0.1:8384',
      apiKey: 'test-key',
      pinnedCertSha256: null,
      client: mockClient,
    );
  });

  group('folder CRUD (verified verbs on v2.1.6)', () {
    test('createFolder POSTs the create payload to /rest/config/folders',
        () async {
      await client.createFolder(const FolderConfig(
        id: 'photos',
        label: 'Photos',
        path: '/storage/emulated/0/Photos',
        type: 'sendreceive',
        paused: false,
        deviceIds: ['PEER1'],
      ));

      expect(sent, hasLength(1));
      final req = sent.single;
      expect(req.method, 'POST');
      expect(req.url.path, '/rest/config/folders');
      expect(req.headers['X-API-Key'], 'test-key');
      final body = json.decode(req.body) as Map<String, Object?>;
      expect(body['id'], 'photos');
      expect(body['path'], '/storage/emulated/0/Photos');
      expect(body['devices'], [
        {'deviceID': 'PEER1'}
      ]);
    });

    test('updateFolder PATCHes /rest/config/folders/{id}', () async {
      await client.updateFolder('photos', {'paused': true});
      final req = sent.single;
      expect(req.method, 'PATCH');
      expect(req.url.path, '/rest/config/folders/photos');
      expect(json.decode(req.body), {'paused': true});
    });

    test('deleteFolder DELETEs /rest/config/folders/{id}', () async {
      await client.deleteFolder('photos');
      final req = sent.single;
      expect(req.method, 'DELETE');
      expect(req.url.path, '/rest/config/folders/photos');
    });

    test('folder id is percent-encoded in the URL path', () async {
      await client.deleteFolder('my folder');
      expect(sent.single.url.path, '/rest/config/folders/my%20folder');
    });

    test('engine error bodies surface verbatim (empty path case)', () async {
      handler = (_) async => http.Response(
            'folder "bad-folder": folder has empty path',
            500,
          );
      await expectLater(
        client.createFolder(const FolderConfig(
          id: 'bad-folder',
          label: '',
          path: '',
          type: 'sendreceive',
          paused: false,
          deviceIds: [],
        )),
        throwsA(isA<RestStatusFailure>()
            .having((e) => e.toString(), 'message',
                contains('folder has empty path'))
            .having((e) => e.statusCode, 'statusCode', 500)),
      );
    });
  });

  group('device CRUD (verified verbs on v2.1.6)', () {
    test('createDevice POSTs to /rest/config/devices', () async {
      await client.createDevice(const DeviceConfig(
        deviceId: 'AEDMDFP-XCEKJ3R-GZDCXZX-EBECPU2-X5XAXMP-4X2QGDV-OOQGOSU-R6ZZDQQ',
        name: 'Laptop',
        addresses: ['dynamic'],
        paused: false,
      ));
      final req = sent.single;
      expect(req.method, 'POST');
      expect(req.url.path, '/rest/config/devices');
      final body = json.decode(req.body) as Map<String, Object?>;
      expect(body['deviceID'],
          'AEDMDFP-XCEKJ3R-GZDCXZX-EBECPU2-X5XAXMP-4X2QGDV-OOQGOSU-R6ZZDQQ');
      expect(body['addresses'], ['dynamic']);
    });

    test('updateDevice PATCHes /rest/config/devices/{id}', () async {
      await client.updateDevice('DEV1', {'name': 'Renamed'});
      final req = sent.single;
      expect(req.method, 'PATCH');
      expect(req.url.path, '/rest/config/devices/DEV1');
    });

    test('deleteDevice DELETEs /rest/config/devices/{id}', () async {
      await client.deleteDevice('DEV1');
      expect(sent.single.method, 'DELETE');
      expect(sent.single.url.path, '/rest/config/devices/DEV1');
    });

    test('invalid engine ID response maps to RestStatusFailure with text',
        () async {
      handler = (_) async => http.Response(
            'device ID invalid: incorrect length',
            400,
          );
      await expectLater(
        client.createDevice(const DeviceConfig(
          deviceId: 'BAD',
          name: '',
          addresses: ['dynamic'],
          paused: false,
        )),
        throwsA(isA<RestStatusFailure>().having(
            (e) => e.toString(), 'message', contains('incorrect length'))),
      );
    });
  });

  group('pending pairing endpoints (fixtures from the two-engine E2E)',
      () {
    test('pendingDevices parses the verified map shape', () async {
      final fixture =
          await loadFixture('test/fixtures/m3-pending-devices.json');
      handler = (_) async => http.Response(fixture, 200);
      final pending = await client.pendingDevices();
      expect(pending, hasLength(1));
      expect(pending.single.deviceId,
          'OLVUU3C-DS3MULC-A3VFNTF-YFNP5WB-BSQOO7V-D7ZBXMY-CSGQS3O-6BYU4A7');
      expect(pending.single.name, 'c-6acd8f58-14810412-d40d5159fba7');
      expect(pending.single.address, '127.0.0.1:22000');
    });

    test('pendingFolders flattens the offeredBy nesting', () async {
      final fixture =
          await loadFixture('test/fixtures/m3-pending-folders.json');
      handler = (_) async => http.Response(fixture, 200);
      final offers = await client.pendingFolders();
      expect(offers, hasLength(1));
      expect(offers.single.folderId, 'junk-folder');
      expect(offers.single.label, 'Junk');
      expect(offers.single.offeredByDeviceId,
          'OLVUU3C-DS3MULC-A3VFNTF-YFNP5WB-BSQOO7V-D7ZBXMY-CSGQS3O-6BYU4A7');
      expect(offers.single.receiveEncrypted, isFalse);
    });

    test('empty pending maps parse to empty lists (verified `{}`)', () async {
      handler = (_) async => http.Response('{}', 200);
      expect(await client.pendingDevices(), isEmpty);
      expect(await client.pendingFolders(), isEmpty);
    });

    test('dismissPendingDevice DELETEs with the device query param',
        () async {
      await client.dismissPendingDevice('DEV1');
      final req = sent.single;
      expect(req.method, 'DELETE');
      expect(req.url.path, '/rest/cluster/pending/devices');
      expect(req.url.queryParameters['device'], 'DEV1');
    });

    test('dismissPendingFolder DELETEs folder+device query params', () async {
      await client.dismissPendingFolder(folderId: 'junk', deviceId: 'DEV1');
      final req = sent.single;
      expect(req.method, 'DELETE');
      expect(req.url.path, '/rest/cluster/pending/folders');
      expect(req.url.queryParameters['folder'], 'junk');
      expect(req.url.queryParameters['device'], 'DEV1');
    });
  });

  group('restart-required + restart', () {
    test('restartRequired parses the verified payload', () async {
      handler = (_) async => http.Response('{"requiresRestart": false}', 200);
      expect(await client.restartRequired(), isFalse);
      handler = (_) async => http.Response('{"requiresRestart": true}', 200);
      expect(await client.restartRequired(), isTrue);
    });

    test('requestEngineRestart POSTs /rest/system/restart', () async {
      await client.requestEngineRestart();
      expect(sent.single.method, 'POST');
      expect(sent.single.url.path, '/rest/system/restart');
    });
  });

  group('auth failures', () {
    test('mutation 403 maps to RestAuthFailure', () async {
      handler = (_) async => http.Response('CSRF Error', 403);
      await expectLater(
        client.deleteFolder('x'),
        throwsA(isA<RestAuthFailure>()),
      );
    });
  });
}

Future<String> loadFixture(String path) => File(path).readAsString();
