/// REST-client tests for the M4 file/sync-operation surface. Every request
/// shape here was captured by executing the REAL pinned engine v2.1.6
/// (scripts/rest_verify_m4.sh + _m4b.sh + _m4c.sh; responses preserved in
/// test/fixtures/m4-*.json and docs/REST-VERIFICATION.md M4 addendum).
/// Mocks live in tests only — production talks to the real engine over TLS
/// with certificate pinning.
library;

import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:syncthing_flow/engine/rest_client.dart';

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

  group('browse (GET /rest/db/browse — verified prefix/levels semantics)', () {
    test('root listing sends folder + levels, no prefix param', () async {
      handler = (_) async => http.Response('[]', 200);
      await client.browse('photos');
      final req = sent.single;
      expect(req.method, 'GET');
      expect(req.url.path, '/rest/db/browse');
      expect(req.url.queryParameters['folder'], 'photos');
      expect(req.url.queryParameters['levels'], '1');
      expect(req.url.queryParameters.containsKey('prefix'), isFalse,
          reason: 'root has no prefix; the engine returns [] for a leading '
              'slash and the root IS the empty prefix (verified)');
      expect(req.headers['X-API-Key'], 'test-key');
    });

    test('subdirectory prefix has NO leading slash (verified: engine '
        'returns [] for /docs)', () async {
      handler = (_) async => http.Response('[]', 200);
      await client.browse('photos', prefix: 'docs/deep');
      final req = sent.single;
      expect(req.url.queryParameters['prefix'], 'docs/deep');
      expect(req.url.queryParameters['prefix']!.startsWith('/'), isFalse);
    });

    test('dirsonly=true is sent when requested', () async {
      handler = (_) async => http.Response('[]', 200);
      await client.browse('photos', dirsOnly: true);
      expect(sent.single.url.queryParameters['dirsonly'], 'true');
    });

    test('parses the verified entry shape (name/modTime/size/type)', () async {
      handler = (_) async => http.Response(
            json.encode([
              {
                'name': 'docs',
                'modTime': '2026-10-13T07:20:46.757649817Z',
                'size': 0,
                'type': 'FILE_INFO_TYPE_DIRECTORY',
                'children': [
                  {
                    'name': 'report.txt',
                    'modTime': '2026-10-13T07:20:46.757649817Z',
                    'size': 12,
                    'type': 'FILE_INFO_TYPE_FILE',
                  },
                ],
              },
              {
                'name': 'alpha.txt',
                'modTime': '2026-10-13T07:20:46.757649817Z',
                'size': 17,
                'type': 'FILE_INFO_TYPE_FILE',
              },
            ]),
            200,
          );
      final entries = await client.browse('photos');
      expect(entries, hasLength(2));
      expect(entries[0].isDirectory, isTrue);
      expect(entries[0].children, hasLength(1));
      expect(entries[1].isFile, isTrue);
      expect(entries[1].size, 17);
    });

    test('unknown folder: engine 500 "no such folder" surfaces verbatim',
        () async {
      handler = (_) async => http.Response('no such folder', 500);
      await expectLater(
        client.browse('nope'),
        throwsA(isA<RestStatusFailure>()
            .having((e) => e.toString(), 'message', contains('no such folder'))
            .having((e) => e.statusCode, 'statusCode', 500)),
      );
    });
  });

  group('file detail (GET /rest/db/file — verified shapes)', () {
    test('sends folder + file params', () async {
      handler = (_) async => http.Response('{}', 200);
      await client.fileInfo('photos', 'docs/report.txt');
      final req = sent.single;
      expect(req.url.path, '/rest/db/file');
      expect(req.url.queryParameters['folder'], 'photos');
      expect(req.url.queryParameters['file'], 'docs/report.txt');
    });

    test('missing file: engine 404 body surfaces verbatim', () async {
      handler = (_) async => http.Response('No such object in the index', 404);
      await expectLater(
        client.fileInfo('photos', 'ghost.txt'),
        throwsA(isA<RestStatusFailure>().having(
          (e) => e.toString(),
          'message',
          contains('No such object in the index'),
        )),
      );
    });
  });

  group('folder errors (GET /rest/folder/errors — verified shapes)', () {
    test('sends folder param', () async {
      handler = (_) async => http.Response(
            json.encode({'folder': 'photos', 'errors': null, 'page': 1, 'perpage': 65536}),
            200,
          );
      final result = await client.folderErrors('photos');
      expect(sent.single.url.queryParameters['folder'], 'photos');
      expect(result.errors, isEmpty,
          reason: 'the verified empty body carries errors: null (not [])');
    });

    test('unknown folder: engine 404 surfaces verbatim', () async {
      handler = (_) async => http.Response('no such folder', 404);
      await expectLater(
        client.folderErrors('nope'),
        throwsA(isA<RestStatusFailure>()
            .having((e) => e.statusCode, 'statusCode', 404)),
      );
    });
  });

  group('ignores (GET/POST /rest/db/ignores — verified shapes)', () {
    test('GET sends folder param', () async {
      handler = (_) async => http.Response(
            json.encode({'error': null, 'expanded': null, 'ignore': null}),
            200,
          );
      final result = await client.ignores('photos');
      expect(sent.single.url.path, '/rest/db/ignores');
      expect(sent.single.url.queryParameters['folder'], 'photos');
      expect(result.patterns, isEmpty,
          reason: 'no .stignore yet: ignore is null (verified)');
    });

    test('POST saves the pattern list verbatim as {"ignore": [...]}',
        () async {
      handler = (_) async => http.Response('', 200);
      await client.saveIgnores('photos', ['*.tmp', '!keep.tmp', '# mine']);
      final req = sent.single;
      expect(req.method, 'POST');
      expect(req.url.path, '/rest/db/ignores');
      expect(req.url.queryParameters['folder'], 'photos');
      expect(json.decode(req.body), {
        'ignore': ['*.tmp', '!keep.tmp', '# mine'],
      });
    });
  });

  group('sync operations (verified verbs, async engine behavior)', () {
    test('rescan POSTs /rest/db/scan?folder=', () async {
      await client.rescan('photos');
      final req = sent.single;
      expect(req.method, 'POST');
      expect(req.url.path, '/rest/db/scan');
      expect(req.url.queryParameters['folder'], 'photos');
      expect(req.url.queryParameters.containsKey('sub'), isFalse);
    });

    test('rescan with subPath adds sub= (verified &sub= accepted)', () async {
      await client.rescan('photos', subPath: 'docs');
      expect(sent.single.url.queryParameters['sub'], 'docs');
    });

    test('override POSTs /rest/db/override?folder=', () async {
      await client.overrideFolder('photos');
      final req = sent.single;
      expect(req.method, 'POST');
      expect(req.url.path, '/rest/db/override');
      expect(req.url.queryParameters['folder'], 'photos');
    });

    test('revert POSTs /rest/db/revert?folder=', () async {
      await client.revertFolder('photos');
      final req = sent.single;
      expect(req.method, 'POST');
      expect(req.url.path, '/rest/db/revert');
      expect(req.url.queryParameters['folder'], 'photos');
    });
  });

  group('completion (GET /rest/db/completion — verified shape)', () {
    test('sends device + folder params', () async {
      handler = (_) async => http.Response(
            json.encode({
              'completion': 100,
              'globalBytes': 0,
              'globalItems': 1,
              'needBytes': 0,
              'needDeletes': 0,
              'needItems': 1,
              'remoteState': 'unknown',
              'sequence': 0,
            }),
            200,
          );
      final result = await client.completion(
        deviceId: 'H7SZUW3-EPKBLPI-KQRFGWP-XYZJKLW-4KAOQCO-33J2AHN-Y4LPZPA-CAIL7QB',
        folderId: 'photos',
      );
      final req = sent.single;
      expect(req.url.path, '/rest/db/completion');
      expect(req.url.queryParameters['folder'], 'photos');
      expect(req.url.queryParameters['device'],
          'H7SZUW3-EPKBLPI-KQRFGWP-XYZJKLW-4KAOQCO-33J2AHN-Y4LPZPA-CAIL7QB');
      expect(result.completion, 100);
      expect(result.remoteState, 'unknown');
    });
  });
}
