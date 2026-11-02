// v1.12.0: persistence codec for the last successful update check — the
// About button's "update found" state must survive restarts, whether the
// check that found it was manual or the weekly auto-check. A malformed or
// hand-edited prefs value must never crash the app.
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:syncthing_flow/engine/update_check.dart';

void main() {
  group('update state codec', () {
    test('round-trips a found-update result', () {
      const result = UpdateCheckResult(
        feed: UpdateFeedInfo(
          version: '1.13.0',
          build: 25,
          apkUrl: 'https://example.com/app.apk',
          expectedSha256: 'abc123',
          releaseName: 'v1.13.0',
          publishedAt: '2026-10-25T00:00:00Z',
          notesBody: '## Fixed\n- something',
        ),
        isNewer: true,
        elapsedMs: 123,
      );
      final state = PersistedUpdateState(
        result: result,
        checkedAt: DateTime.fromMillisecondsSinceEpoch(1700000000000),
      );
      final restored = decodeUpdateState(encodeUpdateState(state));
      expect(restored, isNotNull);
      expect(restored!.result.feed?.version, '1.13.0');
      expect(restored.result.feed?.build, 25);
      expect(restored.result.feed?.apkUrl, 'https://example.com/app.apk');
      expect(restored.result.feed?.expectedSha256, 'abc123');
      expect(restored.result.feed?.releaseName, 'v1.13.0');
      expect(restored.result.feed?.publishedAt, '2026-10-25T00:00:00Z');
      expect(restored.result.feed?.notesBody, '## Fixed\n- something');
      expect(restored.result.isNewer, isTrue);
      expect(
        restored.checkedAt,
        DateTime.fromMillisecondsSinceEpoch(1700000000000),
      );
    });

    test('round-trips an up-to-date result (no feed details needed)', () {
      const result = UpdateCheckResult(
        feed: UpdateFeedInfo(version: '1.12.0'),
        isNewer: false,
        elapsedMs: 50,
      );
      final state = PersistedUpdateState(
        result: result,
        checkedAt: DateTime.fromMillisecondsSinceEpoch(1700000001000),
      );
      final restored = decodeUpdateState(encodeUpdateState(state));
      expect(restored!.result.isNewer, isFalse);
      expect(restored.result.feed?.version, '1.12.0');
    });

    test('malformed JSON restores to null, never throws', () {
      expect(decodeUpdateState('not json'), isNull);
      expect(decodeUpdateState('[]'), isNull);
      expect(decodeUpdateState('{"checkedAtMs": "nope"}'), isNull);
      expect(decodeUpdateState('{"checkedAtMs": 1, "version": 42}'), isNull);
    });

    test('a failed result carries no feed after the round-trip', () {
      const result = UpdateCheckResult(
        isNewer: false,
        error: 'HTTP 404',
        elapsedMs: 10,
      );
      final state = PersistedUpdateState(
        result: result,
        checkedAt: DateTime.fromMillisecondsSinceEpoch(1700000002000),
      );
      final restored = decodeUpdateState(encodeUpdateState(state));
      expect(restored!.result.succeeded, isFalse);
      expect(restored.result.feed, isNull);
    });
  });
}
