// REST client unit tests with a mock HTTP layer (contract: mocks live in
// tests only). Error mapping follows the verified v2.1.6 semantics:
// missing/bad API key => 403, good key => 200.
library;

import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:syncthing_flow/engine/rest_client.dart';

SyncthingRestClient clientWith(MockClientHandler handler, {String? pin}) {
  return SyncthingRestClient(
    guiAddress: '127.0.0.1:8384',
    apiKey: 'test-key',
    pinnedCertSha256: pin,
    client: MockClient(handler),
  );
}

void main() {
  test('version() parses the real v2.1.6 response shape', () async {
    final c = clientWith((req) async {
      expect(req.url.path, '/rest/system/version');
      expect(req.headers['X-API-Key'], 'test-key');
      return http.Response(
        '{"version":"v2.1.6","codename":"Hafnium Hornet","os":"android",'
        '"arch":"arm64","longVersion":"syncthing v2.1.6"}',
        200,
      );
    });
    final v = await c.version();
    expect(v.version, 'v2.1.6');
    expect(v.codename, 'Hafnium Hornet');
    expect(v.os, 'android');
    expect(v.arch, 'arm64');
    c.close();
  });

  test('missing/incorrect API key (403) maps to RestAuthFailure', () async {
    final c = clientWith((req) async => http.Response('Forbidden', 403));
    await expectLater(c.version(), throwsA(isA<RestAuthFailure>()));
    c.close();
  });

  test('401 also maps to RestAuthFailure', () async {
    final c = clientWith((req) async => http.Response('Unauthorized', 401));
    await expectLater(c.localDeviceId(), throwsA(isA<RestAuthFailure>()));
    c.close();
  });

  test('other non-200 maps to RestStatusFailure', () async {
    final c = clientWith((req) async => http.Response('oops', 500));
    await expectLater(c.version(), throwsA(isA<RestStatusFailure>()));
    c.close();
  });

  test('malformed JSON maps to RestFormatFailure', () async {
    final c = clientWith((req) async => http.Response('<html>gateway</html>', 200));
    await expectLater(c.version(), throwsA(isA<RestFormatFailure>()));
    c.close();
  });

  test('localDeviceId() reads myID from /rest/system/status', () async {
    final c = clientWith((req) async {
      expect(req.url.path, '/rest/system/status');
      return http.Response('{"myID":"AAAAAAA-BBBBBBB-CCCCCCC-DDDDDDD-EEEEEEE-FFFFFFF-GGGGGGG-HHHHHHH"}', 200);
    });
    final id = await c.localDeviceId();
    expect(id, 'AAAAAAA-BBBBBBB-CCCCCCC-DDDDDDD-EEEEEEE-FFFFFFF-GGGGGGG-HHHHHHH');
    c.close();
  });

  test('health() sends no API key and parses {"status":"OK"}', () async {
    String? seenKey;
    final c = clientWith((req) async {
      seenKey = req.headers['X-API-Key'];
      return http.Response('{"status":"OK"}', 200);
    });
    expect(await c.health(), isTrue);
    expect(seenKey, isNull);
    c.close();
  });

  test('timeout maps to RestTimeoutFailure', () async {
    final c = clientWith((req) async {
      await Completer<void>().future.timeout(const Duration(milliseconds: 50));
      return http.Response('never', 200);
    });
    await expectLater(c.version(), throwsA(isA<RestTimeoutFailure>()));
    c.close();
  });
}
