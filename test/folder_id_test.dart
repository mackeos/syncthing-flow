/// v1.11.3: default folder-ID generator — the Add-folder sheet now starts
/// with an official-style random ID (two 5-char groups of the engine's
/// unambiguous charset joined by a dash) instead of an empty field, with
/// collision re-draws and an honest failure when the taken-predicate is
/// broken. These tests pin the format, the uniqueness behavior, and the
/// charset discipline.
library;

import 'package:flutter_test/flutter_test.dart';

import 'package:syncthing_flow/engine/device_id.dart';

void main() {
  group('generateFolderId', () {
    test('draws official-style ids: 5-5 groups of the unambiguous charset', () {
      final pattern =
          RegExp('^[$folderIdCharset]{5}-[$folderIdCharset]{5}\$');
      for (var i = 0; i < 200; i++) {
        final id = generateFolderId(taken: (_) => false);
        expect(pattern.hasMatch(id), isTrue, reason: 'unexpected id: $id');
        expect(id.length, 11, reason: 'unexpected length: $id');
      }
    });

    test('draws are unique among themselves (taken never fires)', () {
      final ids = <String>{};
      for (var i = 0; i < 200; i++) {
        ids.add(generateFolderId(taken: (_) => false));
      }
      expect(ids.length, 200);
    });

    test('a colliding draw is regenerated (taken can veto)', () {
      // The predicate vetoes exactly the FIRST candidate it sees — forcing
      // the regen loop to run at least once, deterministically.
      String? poisoned;
      var vetoed = false;
      final id = generateFolderId(taken: (candidate) {
        poisoned ??= candidate;
        if (candidate == poisoned && !vetoed) {
          vetoed = true;
          return true;
        }
        return false;
      });
      expect(vetoed, isTrue, reason: 'the first draw must be regenerated');
      expect(id, isNot(poisoned));
    });

    test('an always-true taken predicate fails honestly', () {
      // A caller bug (e.g. checking the wrong list) must surface as a
      // StateError, never as a silently duplicated folder ID.
      expect(
        () => generateFolderId(taken: (_) => true),
        throwsStateError,
      );
    });

    test('charset excludes ambiguous characters (engine lib/rand discipline)',
        () {
      // The engine's randomCharset drops 0/1/8, lowercase l, and the
      // uppercase B/I/O; the Web GUI lowercases what it receives, so the
      // effective folder-ID alphabet carries none of these.
      expect(folderIdCharset, '2345679abcdefghijkmnopqrstuvwxyz');
      expect(folderIdCharset.contains('0'), isFalse);
      expect(folderIdCharset.contains('1'), isFalse);
      expect(folderIdCharset.contains('8'), isFalse);
      expect(folderIdCharset.contains('l'), isFalse);
      expect(folderIdCharset.contains(RegExp('[A-Z]')), isFalse);
    });
  });
}
