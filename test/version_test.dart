/// Guard: the compile-time version constants in lib/app_version.dart must
/// mirror pubspec.yaml. A stale constant would render a wrong build identity
/// on device, defeating the self-identifying-build discipline introduced
/// after the v1.0.2+4 incident (a stale APK masquerading as the newest
/// build — all previous deliverables shared the filename app-debug.apk).
library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:syncthing_flow/app_version.dart';

void main() {
  test('app_version constants mirror pubspec.yaml', () {
    final pubspec = File('pubspec.yaml').readAsStringSync();
    final match = RegExp(r'^version:\s*(\S+)\s*$', multiLine: true).firstMatch(
      pubspec,
    );
    expect(match, isNotNull, reason: 'pubspec.yaml must declare a version');
    final raw = match!.group(1)!;
    final dot = raw.indexOf('+');
    final name = dot == -1 ? raw : raw.substring(0, dot);
    final build = dot == -1 ? '' : raw.substring(dot + 1);

    expect(kAppVersion, name, reason: 'lib/app_version.dart kAppVersion is stale');
    expect(
      kAppBuild,
      build,
      reason: 'lib/app_version.dart kAppBuild is stale',
    );
    expect(kAppVersionLabel, 'v$name (build $build)');
  });

  // v1.11.4 (D28): the pinned-engine identity is a single set of constants
  // in lib/app_version.dart. Before this guard, the identity lived as string
  // literals at two UI sites; the v1.11.2 engine bump (2.1.6 -> 2.1.7) left
  // both stale until the bug surfaced on device. The suite
  // now fails if the Dart constants drift from the build-side pin source.
  test('kPinnedEngineVersion mirrors native/ENGINE-VERSION', () {
    final pinFile = File('native/ENGINE-VERSION');
    expect(
      pinFile.existsSync(),
      isTrue,
      reason: 'native/ENGINE-VERSION must exist (build-side pin source)',
    );
    final raw = pinFile.readAsStringSync().trim();
    final version = raw.startsWith('v') ? raw.substring(1) : raw;
    expect(
      kPinnedEngineVersion,
      version,
      reason: 'lib/app_version.dart kPinnedEngineVersion is stale vs '
          'native/ENGINE-VERSION ($raw)',
    );
    expect(kPinnedEngineLabel, 'Syncthing v$version (MPL-2.0)');
  });
}
