/// Model parser tests for the M4 endpoints. The inputs are the REAL engine
/// responses captured during the M4 verification runs
/// (scripts/rest_verify_m4*.sh against the pinned v2.1.6; transcripts in
/// logs/rest-verify-m4*.txt) — the tests read the exact fixture files
/// committed under test/fixtures/m4-*.json, so a regression in the engine
/// contract or in the parser is caught against real data, not hand-typed
/// JSON.
library;

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:syncthing_flow/engine/sync_models.dart';

Object? _load(String name) {
  final file = File('test/fixtures/$name');
  return json.decode(file.readAsStringSync());
}

void main() {
  group('browse fixtures (settled global index, run 2)', () {
    test('m4-browse-root-settled.json: nested tree with types + sizes',
        () async {
      final raw = _load('m4-browse-root-settled.json') as List;
      final entries = raw
          .whereType<Map>()
          .map((m) => BrowseEntry.fromJson(m.cast<String, Object?>()))
          .toList();

      expect(entries, hasLength(3),
          reason: 'alpha.txt, docs (with subtree), image.bin — verified');
      final byName = {for (final e in entries) e.name: e};

      final alpha = byName['alpha.txt']!;
      expect(alpha.isFile, isTrue);
      expect(alpha.isDirectory, isFalse);
      expect(alpha.size, 17);
      expect(alpha.modTime, isNotEmpty);

      final docs = byName['docs']!;
      expect(docs.isDirectory, isTrue);
      expect(docs.size, 0);
      expect(docs.children.map((c) => c.name), containsAll(['deep', 'report.txt']));
      final deep = docs.children.firstWhere((c) => c.name == 'deep');
      expect(deep.children.single.name, 'leaf.txt');
      expect(deep.children.single.size, 7);
    });

    test('m4-browse-prefix-docs.json: prefix listing (no leading slash)',
        () async {
      final raw = _load('m4-browse-prefix-docs.json') as List;
      final entries = raw
          .whereType<Map>()
          .map((m) => BrowseEntry.fromJson(m.cast<String, Object?>()))
          .toList();
      expect(entries.map((e) => e.name), containsAll(['deep', 'report.txt']));
      // Leading-slash prefix returned [] (verified) — model has nothing to
      // misinterpret; assert the empty capture stays empty.
      final leading = _load('m4-browse-prefix-leadingslash.json') as List;
      expect(leading, isEmpty);
    });

    test('m4-browse-with-conflict.json: conflict copy flags isConflict',
        () async {
      final raw = _load('m4-browse-with-conflict.json') as List;
      final entries = raw
          .whereType<Map>()
          .map((m) => BrowseEntry.fromJson(m.cast<String, Object?>()))
          .toList();
      final conflicts = entries.where((e) => e.isConflict).toList();
      expect(conflicts, hasLength(1));
      expect(conflicts.single.name,
          'alpha.sync-conflict-20260101-000000-alpha.txt');
      expect(conflicts.single.isFile, isTrue);
      expect(conflicts.single.size, 17);
    });

    test('m4-browse-dirsonly.json / levels variant shapes', () async {
      final dirsOnly = _load('m4-browse-dirsonly.json') as List;
      expect(dirsOnly, hasLength(1));
      expect((dirsOnly.single as Map)['name'], 'docs');
      final levels1 = _load('m4-browse-levels1.json') as List;
      expect(levels1, hasLength(3));
      final docs = (levels1.singleWhere(
        (e) => (e as Map)['name'] == 'docs',
      )) as Map;
      // levels=1 keeps the first child level attached (verified).
      expect((docs['children'] as List).length, 2);
    });
  });

  group('file detail fixtures', () {
    test('m4-file-conflict.json: global/local/availability parse', () async {
      final raw = _load('m4-file-conflict.json') as Map;
      final detail = FileDetail.fromJson(raw.cast<String, Object?>());

      expect(detail.global.name,
          'alpha.sync-conflict-20260101-000000-alpha.txt');
      expect(detail.global.exists, isTrue);
      expect(detail.global.deleted, isFalse);
      expect(detail.global.size, 17);
      expect(detail.global.modifiedBy, 'H7SZUW3');
      expect(detail.global.numBlocks, 1);
      // Local version mirrors global right after the engine synced it.
      expect(detail.local.exists, isTrue);
      expect(detail.local.size, 17);
      // Availability lists the device that can serve the file.
      expect(detail.availability,
          contains('HED76RW-SMMZUNA-P5HSPCU-D5J33FX-53ZGGR3-CQTEBBB-HPQHSYV-MRRZAAA'));
    });

    test('m4-file-alpha-settled.json parses (settled-index capture)', () async {
      final raw = _load('m4-file-alpha-settled.json') as Map;
      final detail = FileDetail.fromJson(raw.cast<String, Object?>());
      expect(detail.global.name, 'alpha.txt');
      expect(detail.global.exists, isTrue);
      expect(detail.global.size, 17);
    });
  });

  group('folder errors fixtures', () {
    test('m4-folder-errors-empty.json: errors null -> empty list', () {
      final raw = _load('m4-folder-errors-empty.json') as Map;
      final result = FolderErrorsResult.fromJson(raw.cast<String, Object?>());
      expect(result.folder, 'm4');
      expect(result.errors, isEmpty);
    });

    test('FileErrorEntry parses the engine Go contract {path, error}', () {
      // Live-entry capture was not achievable on the build host (three injection
      // attempts recorded in docs/REST-VERIFICATION.md); this is the pinned
      // source's Go struct contract: FileError{Path string `json:"path"`,
      // Err string `json:"error"`} (folder_sendrecv.go).
      final entry = FileErrorEntry.fromJson({
        'path': 'docs/report.txt',
        'error': 'permission denied',
      });
      expect(entry.path, 'docs/report.txt');
      expect(entry.error, 'permission denied');
      // Defensive: a live payload missing either field must not crash the
      // parser into an invalid state — empty strings, never fabricated text.
      final defensive = FileErrorEntry.fromJson(<String, Object?>{});
      expect(defensive.path, isEmpty);
      expect(defensive.error, isEmpty);
    });
  });

  group('ignores fixtures', () {
    test('m4-ignores-empty.json: all null -> empty lists, no engine error',
        () {
      final raw = _load('m4-ignores-empty.json') as Map;
      final result = FolderIgnores.fromJson(raw.cast<String, Object?>());
      expect(result.patterns, isEmpty);
      expect(result.expanded, isEmpty);
      expect(result.engineError, isNull);
    });

    test('m4-ignores-saved.json: raw lines verbatim + engine-expanded set',
        () {
      final raw = _load('m4-ignores-saved.json') as Map;
      final result = FolderIgnores.fromJson(raw.cast<String, Object?>());
      // `ignore` holds the lines EXACTLY as saved (verified).
      expect(result.patterns, ['*.tmp', '!keep.tmp', contains('# comment')]);
      // `expanded` is the engine's derived set (each pattern plus its
      // **/ variants — verified capture).
      expect(result.expanded, contains('**/*.tmp'));
      expect(result.expanded, contains('!**/keep.tmp'));
      expect(result.engineError, isNull);
    });
  });

  group('completion fixture', () {
    test('m4-completion-synced.json: fully-synced remote reads 100', () {
      final raw = _load('m4-completion-synced.json') as Map;
      final result = DeviceCompletion.fromJson(raw.cast<String, Object?>());
      expect(result.completion, 100);
      expect(result.globalBytes, 0);
      expect(result.needBytes, 0);
      expect(result.remoteState, 'unknown');
    });
  });

  group('folder status fixture (M4 counter additions)', () {
    test('m4-status-sendonly.json: inSync/receiveOnly counters parse', () {
      final raw = _load('m4-status-sendonly.json') as Map;
      final status = FolderStatus.fromJson(raw.cast<String, Object?>());
      expect(status.state, 'idle');
      expect(status.globalFiles, 7);
      expect(status.inSyncFiles, 7);
      expect(status.inSyncBytes, status.globalBytes);
      expect(status.receiveOnlyChangedFiles, 0);
      expect(status.pullErrors, 0);
    });

    test('m4-status-receiveonly-after-revert.json: revert counter zero',
        () {
      final raw = _load('m4-status-receiveonly-after-revert.json') as Map;
      final status = FolderStatus.fromJson(raw.cast<String, Object?>());
      expect(status.state, 'idle');
      expect(status.receiveOnlyChangedFiles, 0,
          reason: 'verified live: 1 with a local edit, 0 after revert '
              '(logs/rest-verify-m4.txt)');
    });
  });
}
