/// v1.11.4 (D28): update-checker unit tests — feed parsing, version
/// comparison, asset selection and honest failure. The checker must never
/// throw: every feed misbehavior comes back as a typed result the UI can
/// render verbatim.
library;

import 'dart:async';
import 'dart:io';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;

import 'package:syncthing_flow/engine/update_check.dart';

http.Response _jsonResponse(Object? body, {int status = 200}) =>
    http.Response(jsonEncode(body), status, headers: {
      'content-type': 'application/json',
    });

/// One-shot fake client: returns a canned response for every call.
class _FakeClient extends http.BaseClient {
  _FakeClient(this._handler);

  final Future<http.Response> Function(Uri url) _handler;
  final List<Uri> requests = <Uri>[];

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    requests.add(request.url);
    final response = await _handler(request.url);
    return http.StreamedResponse(
      Stream.value(response.bodyBytes),
      response.statusCode,
      headers: response.headers,
    );
  }
}

Map<String, Object?> _release({
  String tag = 'v1.12.0',
  String name = 'Syncthing Flow v1.12.0',
  List<Object?> assets = const [],
}) =>
    {
      'tag_name': tag,
      'name': name,
      'published_at': '2026-10-31T00:00:00Z',
      'body': '## Notes\n- something',
      'assets': assets,
    };

void main() {
  group('parseReleaseTag', () {
    test('strips the v prefix', () {
      expect(parseReleaseTag('v1.12.0'), ('1.12.0', null));
    });
    test('splits the build suffix', () {
      expect(parseReleaseTag('1.12.0+24'), ('1.12.0', 24));
      expect(parseReleaseTag('v1.12.0+24'), ('1.12.0', 24));
    });
    test('trims whitespace', () {
      expect(parseReleaseTag('  v2.0.0 '), ('2.0.0', null));
    });
  });

  group('compareVersions', () {
    test('equal versions are equal', () {
      expect(compareVersions('1.11.4', '1.11.4'), 0);
    });
    test('patch/minor/major ordering', () {
      expect(compareVersions('1.11.4', '1.11.5'), isPositive);
      expect(compareVersions('1.11.4', '1.12.0'), isPositive);
      expect(compareVersions('1.11.4', '2.0.0'), isPositive);
      expect(compareVersions('1.11.4', '1.11.3'), isNegative);
      expect(compareVersions('1.11.4', '1.10.99'), isNegative);
    });
    test('malformed segments parse as 0.0.0 — never newer, never a throw', () {
      expect(compareVersions('1.11.4', ''), isNegative);
      expect(compareVersions('1.11.4', 'x.y.z'), isNegative);
      expect(compareVersions('0.0.0', 'x.y.z'), 0);
    });
  });

  group('parseGitHubRelease', () {
    test('parses tag, universal asset and digest', () {
      final feed = parseGitHubRelease(_release(assets: [
        {
          'name': 'syncthing-flow-v1.12.024-universal-release.apk',
          'browser_download_url': 'https://example/apk',
          'digest': 'sha256:abc123',
        },
      ]));
      expect(feed, isNotNull);
      expect(feed!.version, '1.12.0');
      expect(feed.build, isNull);
      expect(feed.apkUrl, 'https://example/apk');
      expect(feed.expectedSha256, 'abc123');
      expect(feed.releaseName, 'Syncthing Flow v1.12.0');
      expect(feed.notesBody, '## Notes\n- something');
    });

    test('prefers the universal asset over any other apk', () {
      final feed = parseGitHubRelease(_release(assets: [
        {
          'name': 'other-arm64.apk',
          'browser_download_url': 'https://example/arm64',
        },
        {
          'name': 'x-universal-release.apk',
          'browser_download_url': 'https://example/universal',
        },
      ]));
      expect(feed!.apkUrl, 'https://example/universal');
    });

    test('falls back to any apk when no universal asset exists', () {
      final feed = parseGitHubRelease(_release(assets: [
        {
          'name': 'only-one.apk',
          'browser_download_url': 'https://example/only',
        },
      ]));
      expect(feed!.apkUrl, 'https://example/only');
    });

    test('no apk asset leaves the url null but still reports the version', () {
      final feed = parseGitHubRelease(_release());
      expect(feed!.version, '1.12.0');
      expect(feed.apkUrl, isNull);
    });

    test('missing or blank tag yields null', () {
      expect(parseGitHubRelease(<String, Object?>{}), isNull);
      expect(parseGitHubRelease(<String, Object?>{'tag_name': '  '}), isNull);
      expect(parseGitHubRelease('not-a-map'), isNull);
    });

    test('digest without the sha256 prefix is ignored', () {
      final feed = parseGitHubRelease(_release(assets: [
        {
          'name': 'x-universal-release.apk',
          'browser_download_url': 'https://example/apk',
          'digest': 'md5:nope',
        },
      ]));
      expect(feed!.expectedSha256, isNull);
    });
  });

  group('UpdateChecker.check', () {
    test('reports a newer release', () async {
      final client = _FakeClient((_) async => _jsonResponse(_release(
            tag: 'v1.12.0+24',
            assets: [
              {
                'name': 'apk-universal-release.apk',
                'browser_download_url': 'https://example/apk',
                'digest': 'sha256:deadbeef',
              },
            ],
          )));
      final checker = UpdateChecker(client: client);
      final result = await checker.check(
        currentVersion: '1.11.4',
        currentBuild: '23',
      );
      expect(result.succeeded, isTrue);
      expect(result.isNewer, isTrue);
      expect(result.feed!.version, '1.12.0');
      expect(result.feed!.build, 24);
      expect(result.error, isNull);
      expect(client.requests.single.host, 'api.github.com');
    });

    test('same version and build is up to date', () async {
      final client = _FakeClient((_) async => _jsonResponse(_release(
            tag: 'v1.11.4+23',
          )));
      final result = await UpdateChecker(client: client)
          .check(currentVersion: '1.11.4', currentBuild: '23');
      expect(result.isNewer, isFalse);
    });

    test('same version with a higher build number is newer', () async {
      final client = _FakeClient((_) async => _jsonResponse(_release(
            tag: 'v1.11.4+24',
          )));
      final result = await UpdateChecker(client: client)
          .check(currentVersion: '1.11.4', currentBuild: '23');
      expect(result.isNewer, isTrue);
    });

    test('older release is not newer', () async {
      final client = _FakeClient((_) async => _jsonResponse(_release(
            tag: 'v1.11.3',
          )));
      final result = await UpdateChecker(client: client)
          .check(currentVersion: '1.11.4', currentBuild: '23');
      expect(result.isNewer, isFalse);
    });

    test('HTTP errors surface as typed failures', () async {
      final client = _FakeClient((_) async => _jsonResponse(
            <String, Object?>{'message': 'Not Found'},
            status: 404,
          ));
      final result = await UpdateChecker(client: client)
          .check(currentVersion: '1.11.4', currentBuild: '23');
      expect(result.succeeded, isFalse);
      expect(result.error, contains('404'));
      expect(result.isNewer, isFalse);
    });

    test('malformed JSON surfaces as a failure, never a throw', () async {
      final client = _FakeClient(
        (_) async => http.Response('<html>gateway error</html>', 200),
      );
      final result = await UpdateChecker(client: client)
          .check(currentVersion: '1.11.4', currentBuild: '23');
      expect(result.succeeded, isFalse);
      expect(result.error, isNotNull);
    });

    test('transport exceptions surface as failures, never a throw',
        () async {
      final client = _FakeClient((_) async {
        throw const SocketException('network unreachable');
      });
      final result = await UpdateChecker(client: client)
          .check(currentVersion: '1.11.4', currentBuild: '23');
      expect(result.succeeded, isFalse);
      expect(result.error, isNotNull);
    });
  });
}
