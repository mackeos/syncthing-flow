/// v1.14.0 feature tests: folder versioning config, conflict-name parsing,
/// the durable share-path folder cache, and the rebranded config-archive
/// name. Widget-level coverage lives in test/widget/v1140_widgets_test.dart.
library;

import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:syncthing_flow/engine/files_controller.dart';
import 'package:syncthing_flow/engine/sync_models.dart';
import 'package:syncthing_flow/storage/sync_prefs.dart';
import 'package:syncthing_flow/ui/theme.dart';
import 'package:syncthing_flow/ui/settings_screen.dart';

class _MemoryStore implements AppearanceStore {
  final _ints = <String, int>{};
  final _strings = <String, String>{};

  @override
  int? readInt(String key) => _ints[key];
  @override
  String? readString(String key) => _strings[key];
  @override
  Future<void> writeInt(String key, int value) async => _ints[key] = value;
  @override
  Future<void> writeString(String key, String value) async =>
      _strings[key] = value;
}

void main() {
  // ------------------------------------------------------------------
  // VersioningConfig (engine v2.1.7 contract, verified live 16/16)
  // ------------------------------------------------------------------
  group('VersioningConfig', () {
    test('default is versioning OFF (empty type)', () {
      const v = VersioningConfig();
      expect(v.isEnabled, isFalse);
      expect(v.toJson()['type'], '');
    });

    test('forType builds the verified engine param shapes', () {
      expect(
        VersioningConfig.forType('simple', '3').toJson(),
        {
          'type': 'simple',
          'params': {'keep': '3'},
          'cleanupIntervalS': 3600,
          'fsPath': '',
          'fsType': 'basic',
        },
      );
      expect(
        VersioningConfig.forType('trashcan', '14').params,
        {'cleanoutDays': '14'},
      );
      expect(
        VersioningConfig.forType('staggered', '31536000').params,
        {'maxAge': '31536000'},
      );
      expect(
        VersioningConfig.forType('external', 'my-cmd %F').params,
        {'command': 'my-cmd %F'},
      );
    });

    test('empty type or unknown type disables; empty param keeps default', () {
      expect(VersioningConfig.forType('', '5').isEnabled, isFalse);
      expect(VersioningConfig.forType('nonsense', '5').isEnabled, isFalse);
      // Empty parameter = engine default (verified semantics).
      expect(VersioningConfig.forType('simple', '').params, isEmpty);
      expect(VersioningConfig.forType('simple', '').type, 'simple');
    });

    test('fromJson normalizes stringly-typed params', () {
      final v = VersioningConfig.fromJson(const {
        'type': 'simple',
        'params': {'keep': 3},
        'cleanupIntervalS': 3600,
      });
      expect(v.isEnabled, isTrue);
      expect(v.paramValue, '3');
      expect(v.cleanupIntervalS, 3600);
    });

    test('toJson/fromJson round-trip and equality', () {
      const v = VersioningConfig(
          type: 'trashcan', params: {'cleanoutDays': '30'});
      final back = VersioningConfig.fromJson(v.toJson());
      expect(back, v);
      expect(back.hashCode, v.hashCode);
      // Differing params are unequal (form dirty-checking relies on it).
      expect(
        back,
        isNot(const VersioningConfig(
            type: 'trashcan', params: {'cleanoutDays': '31'})),
      );
    });

    test('FolderConfig carries versioning through the engine JSON', () {
      const folder = FolderConfig(
        id: 'f1',
        label: 'F1',
        path: '/data/f1',
        type: 'sendreceive',
        paused: false,
        deviceIds: [],
        versioning: VersioningConfig(
            type: 'simple', params: {'keep': '5'}),
      );
      final created = FolderConfig.fromJson(folder.toCreateJson());
      expect(created.versioning.isEnabled, isTrue);
      expect(created.versioning.type, 'simple');
      expect(created.versioning.paramValue, '5');
      // PATCH bodies carry the whole object (replace semantics, verified).
      expect(folder.toPatchJson()['versioning'], isA<Map<String, Object?>>());
      // A folder without versioning reads back disabled (engine normalize).
      const plain = FolderConfig(
        id: 'f2',
        label: 'F2',
        path: '/data/f2',
        type: 'sendreceive',
        paused: false,
        deviceIds: [],
      );
      expect(
        FolderConfig.fromJson(plain.toCreateJson()).versioning.isEnabled,
        isFalse,
      );
    });
  });

  // ------------------------------------------------------------------
  // Conflict-name parsing (FilesController.originalNameOf)
  // ------------------------------------------------------------------
  group('conflict name parsing', () {
    test('standard engine conflict template derives the original', () {
      expect(
        FilesController.originalNameOf(
            'doc.sync-conflict-20261027-031500-KIW3IO5.txt'),
        'doc.txt',
      );
      expect(
        FilesController.originalNameOf(
            'x.sync-conflict-20260101-000000-x.txt'),
        'x.txt',
      );
    });

    test('dots in the base name and no-extension files both parse', () {
      expect(
        FilesController.originalNameOf(
            'my.photo.v2.sync-conflict-20261027-031500-KIW3IO5.png'),
        'my.photo.v2.png',
      );
      expect(
        FilesController.originalNameOf(
            'README.sync-conflict-20261027-031500-KIW3IO5'),
        'README',
      );
    });

    test('non-conflict names return null (no restore action offered)', () {
      expect(FilesController.originalNameOf('plain.txt'), isNull);
      expect(
        FilesController.originalNameOf('doc.sync-conflict-badformat.txt'),
        isNull,
      );
    });
  });

  // ------------------------------------------------------------------
  // Durable last-known folder cache (share-target cold path)
  // ------------------------------------------------------------------
  group('SyncPrefsController folder cache', () {
    test('round-trips a list and treats empty as absent', () async {
      final store = _MemoryStore();
      final prefs = SyncPrefsController(store);
      expect(prefs.lastKnownFoldersJson, isNull);

      const folder = FolderConfig(
        id: 'photos',
        label: 'Photos',
        path: '/data/photos',
        type: 'sendreceive',
        paused: false,
        deviceIds: [],
      );
      await prefs.setLastKnownFoldersJson(
          jsonEncode([folder.toCreateJson()]));
      expect(prefs.lastKnownFoldersJson, isNotNull);

      // A NEW controller reads the persisted list (cold isolate path).
      final second = SyncPrefsController(store);
      final decoded = (jsonDecode(second.lastKnownFoldersJson!) as List)
          .map((m) => FolderConfig.fromJson((m as Map).cast<String, Object?>()))
          .toList();
      expect(decoded.single.id, 'photos');
      expect(decoded.single.path, '/data/photos');

      await prefs.setLastKnownFoldersJson(null);
      expect(SyncPrefsController(store).lastKnownFoldersJson, isNull);
    });
  });

  // ------------------------------------------------------------------
  // Rebranded config-archive name
  // ------------------------------------------------------------------
  group('config backup suggested name', () {
    test('rebranded, versioned and stamped', () {
      final name = configBackupSuggestedName(
          '1.14.0', DateTime(2026, 10, 17, 3, 10, 62 % 60));
      expect(name, startsWith('syncthing-flow-config-v1.14.0-'));
      expect(name, endsWith('.zip'));
      expect(name, isNot(contains('modern')));
      expect(name, isNot(contains('build')));
    });

    test('zero-pads every component', () {
      final name = configBackupSuggestedName(
          '1.14.0', DateTime(2026, 1, 2, 3, 4, 5));
      expect(name, 'syncthing-flow-config-v1.14.0-20260102-030405.zip');
    });
  });
}
