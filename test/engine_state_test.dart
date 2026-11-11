// Engine snapshot parsing tests.
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:syncthing_flow/engine/engine_state.dart';

void main() {
  test('parses the bridge state payload', () {
    final s = EngineSnapshot.fromMap({
      'state': 'ACTIVE',
      'detail': null,
      'exitCode': null,
    });
    expect(s.status, EngineStatus.active);
    expect(s.detail, isNull);
    expect(s.exitCode, isNull);
    expect(s.isRunning, isTrue);
  });

  test('parses ERROR with detail and exit code', () {
    final s = EngineSnapshot.fromMap({
      'state': 'ERROR',
      'detail': 'engine crashed with exit code 2',
      'exitCode': 2,
    });
    expect(s.status, EngineStatus.error);
    expect(s.detail, contains('exit code 2'));
    expect(s.exitCode, 2);
    expect(s.isRunning, isFalse);
  });

  test('parses DISABLED with exit code', () {
    final s = EngineSnapshot.fromMap({'state': 'DISABLED', 'exitCode': 0});
    expect(s.status, EngineStatus.disabled);
    expect(s.isRunning, isFalse);
  });

  test('unknown state name and null map are tolerated', () {
    expect(EngineSnapshot.fromMap({'state': 'NOPE'}).status, EngineStatus.unknown);
    expect(EngineSnapshot.fromMap(null).status, EngineStatus.unknown);
    expect(engineStatusFromName('STARTING'), EngineStatus.starting);
    expect(engineStatusFromName(null), EngineStatus.unknown);
  });

  test('STARTING counts as running', () {
    expect(
      EngineSnapshot.fromMap({'state': 'STARTING'}).isRunning,
      isTrue,
    );
  });
}
