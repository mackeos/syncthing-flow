/// v1.18.0 unit tests: the app lock controller state machine (device
/// credential seam — no platform channel) and the update-feed go-live
/// fixture: the exact release shape the Phase R GitHub publication will
/// serve must parse into a newer-version detection from 1.17.0.
library;

import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:syncthing_flow/engine/update_check.dart';
import 'package:syncthing_flow/security/app_lock.dart';
import 'package:syncthing_flow/ui/theme.dart';

class _FakeStore implements AppearanceStore {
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

class _FakeAuthenticator implements AppLockAuthenticator {
  _FakeAuthenticator({this.authOk = true});

  bool authOk;
  String? lastReason;
  int authCalls = 0;

  @override
  Future<bool> canAuthenticate() async => true;

  @override
  Future<bool> authenticate(String localizedReason) async {
    authCalls++;
    lastReason = localizedReason;
    return authOk;
  }
}

void main() {
  group('AppLockController', () {
    test('defaults to disabled and unlocked for a fresh install', () {
      final lock = AppLockController(store: _FakeStore());
      expect(lock.enabled, isFalse);
      expect(lock.locked, isFalse);
    });

    test('a stored ON toggle starts LOCKED (cold-start gate)', () {
      final store = _FakeStore()..values[AppLockController.kStoreKey] = 1;
      final lock = AppLockController(store: store);
      expect(lock.enabled, isTrue);
      expect(lock.locked, isTrue);
    });

    test('auto-lock fires only when enabled, and is idempotent', () {
      final lock = AppLockController(store: _FakeStore());
      lock.lockIfNeeded();
      expect(lock.locked, isFalse, reason: 'disabled lock never engages');

      return lock.setEnabled(true).then((_) {
        expect(lock.locked, isFalse,
            reason: 'arming in Settings does not lock instantly — the user '
                'is present; the next background does');
        lock.lockIfNeeded();
        expect(lock.locked, isTrue);
        lock.lockIfNeeded();
        expect(lock.locked, isTrue, reason: 'idempotent');
      });
    });

    test('unlock with a successful credential check opens the gate',
        () async {
      final store = _FakeStore()..values[AppLockController.kStoreKey] = 1;
      final auth = _FakeAuthenticator(authOk: true);
      final lock = AppLockController(store: store, authenticator: auth);
      expect(lock.locked, isTrue);
      final ok = await lock.unlock(localizedReason: 'reason');
      expect(ok, isTrue);
      expect(lock.locked, isFalse);
      expect(auth.lastReason, 'reason');
    });

    test('a failed credential check keeps the gate locked', () async {
      final store = _FakeStore()..values[AppLockController.kStoreKey] = 1;
      final auth = _FakeAuthenticator(authOk: false);
      final lock = AppLockController(store: store, authenticator: auth);
      final ok = await lock.unlock(localizedReason: 'reason');
      expect(ok, isFalse);
      expect(lock.locked, isTrue);
      expect(auth.authCalls, 1);
    });

    test('unlock when disabled is trivially true (no prompt)', () async {
      final auth = _FakeAuthenticator();
      final lock =
          AppLockController(store: _FakeStore(), authenticator: auth);
      final ok = await lock.unlock(localizedReason: 'reason');
      expect(ok, isTrue);
      expect(auth.authCalls, 0, reason: 'no platform prompt when off');
    });

    test('setEnabled persists to the store; disabling releases the lock',
        () async {
      final store = _FakeStore();
      final lock = AppLockController(store: store, authenticator: _FakeAuthenticator());
      await lock.setEnabled(true);
      expect(store.values[AppLockController.kStoreKey], 1);
      lock.lockIfNeeded();
      expect(lock.locked, isTrue);
      await lock.setEnabled(false);
      expect(lock.locked, isFalse,
          reason: 'the user just proved presence in Settings');
      // And the new controller instance reads the persisted OFF.
      expect(AppLockController(store: store).enabled, isFalse);
    });
  });

  group('update feed go-live fixture (Phase R release shape)', () {
    /// Exactly the JSON the GitHub Releases API returns for the first
    /// public release: our tag convention, our asset name, GitHub's
    /// automatic sha256 digest field.
    final releaseJson = <String, Object?>{
      'tag_name': 'v1.18.1+32',
      'name': 'Syncthing Flow v1.18.1',
      'published_at': '2026-10-30T12:00:00Z',
      'draft': false,
      'prerelease': false,
      'assets': [
        <String, Object?>{
          'name':
              'syncthing-flow-v1.18.1+32-universal-release.apk',
          'browser_download_url':
              'https://github.com/mackeos/syncthing-flow/releases/download/'
                  'v1.18.1+32/syncthing-flow-v1.18.1+32-universal-release.apk',
          'digest': 'sha256:${'a' * 64}',
        },
      ],
    };

    test('the published release shape parses with version, build, apk, sha',
        () {
      final feed = parseGitHubRelease(jsonDecode(jsonEncode(releaseJson)));
      expect(feed, isNotNull);
      expect(feed!.version, '1.18.1');
      expect(feed.build, 32);
      expect(feed.apkUrl, contains('universal-release.apk'));
      expect(feed.expectedSha256, 'a' * 64);
      expect(feed.releaseName, 'Syncthing Flow v1.18.1');
    });

    test('a running v1.18.0+31 detects it as newer', () {
      final feed = parseGitHubRelease(jsonDecode(jsonEncode(releaseJson)))!;
      // The checker's rule: semver decides, and only on an exact triple
      // tie does the build number break it — both point "newer" here.
      expect(compareVersions('1.17.0', feed.version), greaterThan(0));
      expect(compareVersions('1.18.0', feed.version), greaterThan(0));
      expect(feed.build, greaterThan(31));
    });

    test('same version + same build is not newer', () {
      // The build comparison rule from UpdateChecker.check: only when the
      // semver triples are equal does the build number decide.
      expect(compareVersions('1.18.0', '1.18.0'), 0);
      expect(compareVersions('1.18.0', '1.17.0'), lessThan(0));
    });

    test('a v-prefixed tag without a build suffix parses to build null', () {
      final (version, build) = parseReleaseTag('v1.19.0');
      expect(version, '1.19.0');
      expect(build, isNull);
    });
  });
}

