/// Storage Access Framework + storage-permission bridge (M3).
///
/// The Syncthing engine is a plain Go process that reads/writes real
/// filesystem paths — it cannot consume content:// URIs. The bridge therefore
/// implements the same strategy as the official Android client: the user
/// picks a directory via ACTION_OPEN_DOCUMENT_TREE, the tree URI is resolved
/// to its real on-disk path, and the engine accesses that path under the
/// app's storage permissions.
///
/// Honesty contract: when a tree URI cannot be resolved to a real path
/// (third-party providers, cloud destinations), pickFolder FAILS with a
/// reason instead of inventing a path — no folder is ever created against a
/// path the engine cannot actually read.
library;

import 'package:flutter/services.dart';

class PickedFolder {
  const PickedFolder({
    required this.uri,
    required this.path,
    required this.name,
  });

  /// Persisted content:// tree URI (kept for provenance/debugging).
  final String uri;

  /// Resolved absolute filesystem path the engine can use.
  final String path;

  /// Display name of the chosen directory (may be '' when the provider
  /// gives no title).
  final String name;
}

class StorageAccessException implements Exception {
  const StorageAccessException(this.message);
  final String message;

  @override
  String toString() => message;
}

class StorageBridge {
  StorageBridge({MethodChannel? channel})
      : _channel = channel ?? const MethodChannel('com.mackeos.syncflow/storage');

  final MethodChannel _channel;

  /// Opens the system directory picker (ACTION_OPEN_DOCUMENT_TREE),
  /// persists the read/write grant, and resolves the tree URI to a real
  /// path. Returns null when the user cancelled.
  Future<PickedFolder?> pickFolder() async {
    try {
      final map = await _channel
          .invokeMethod<Map<Object?, Object?>>('pickFolder')
          .then(_requireMap);
      if (map['cancelled'] == true) return null;
      final path = map['path'] as String?;
      final uri = map['uri'] as String? ?? '';
      if (path == null || path.isEmpty) {
        throw StorageAccessException(
          map['error'] as String? ??
              'The selected location cannot be used by the sync engine '
                  '(its real filesystem path could not be determined).',
        );
      }
      return PickedFolder(uri: uri, path: path, name: map['name'] as String? ?? '');
    } on PlatformException catch (e) {
      throw StorageAccessException(e.message ?? e.code);
    }
  }

  /// True when the app may read/write general external storage:
  /// Android 11+ — All Files Access (MANAGE_EXTERNAL_STORAGE);
  /// Android 10 and below — WRITE_EXTERNAL_STORAGE granted.
  Future<bool> hasStorageAccess() async {
    final map = await _channel
        .invokeMethod<Map<Object?, Object?>>('hasStorageAccess')
        .then(_requireMap);
    return map['granted'] as bool? ?? false;
  }

  /// Guides the user to grant storage access. Android 11+ opens the
  /// All-Files-Access system page; Android 10 and below raises the runtime
  /// WRITE_EXTERNAL_STORAGE dialog. Returns the freshly-read state.
  /// [granted] may be null when the system page was opened instead (the
  /// user returns via back; caller should re-query on resume).
  Future<StorageAccessRequestResult> requestStorageAccess() async {
    final map = await _channel
        .invokeMethod<Map<Object?, Object?>>('requestStorageAccess')
        .then(_requireMap);
    return StorageAccessRequestResult(
      granted: map['granted'] as bool?,
      error: map['error'] as String?,
    );
  }

  /// Absolute path of this app's private external storage directory
  /// (…/Android/data/com.mackeos.syncflow/files). Writable by the engine
  /// WITHOUT any storage permission — the always-works option.
  Future<String> appStorageDir() async {
    final map = await _channel
        .invokeMethod<Map<Object?, Object?>>('appStorageDir')
        .then(_requireMap);
    final path = map['path'] as String?;
    if (path == null || path.isEmpty) {
      throw const StorageAccessException(
          'App storage directory is unavailable on this device.');
    }
    return path;
  }

  /// Cheap existence probe (same uid as the engine, so the result matches
  /// what the engine will see) for the manual-path advanced option.
  Future<bool> pathExists(String path) async {
    final map = await _channel
        .invokeMethod<Map<Object?, Object?>>('pathExists', {'path': path})
        .then(_requireMap);
    return map['exists'] as bool? ?? false;
  }

  /// Opens the Android share sheet with [text] (used for the device ID).
  /// Throws [StorageAccessException] when no foreground activity exists —
  /// the call never claims success it cannot observe.
  Future<void> shareText(String text) async {
    try {
      await _channel.invokeMethod<Object?>('shareText', {'text': text});
    } on PlatformException catch (e) {
      throw StorageAccessException(e.message ?? e.code);
    }
  }

  /// M5 (D20): raises ACTION_CREATE_DOCUMENT so the user names the config
  /// backup file. Returns the content:// URI to write to, or null on cancel.
  /// v1.10.0 (WS4): [mime] overrides the document type (language-map
  /// template export uses application/json).
  Future<String?> createBackupFile({String? suggestedName, String? mime}) async {
    try {
      final map = await _channel.invokeMethod<Map<Object?, Object?>>(
        'createBackupFile',
        {'suggestedName': suggestedName, 'mime': mime},
      ).then(_requireMap);
      if (map['cancelled'] == true) return null;
      return map['uri'] as String?;
    } on PlatformException catch (e) {
      throw StorageAccessException(e.message ?? e.code);
    }
  }

  /// M5 (D20): raises ACTION_OPEN_DOCUMENT for an existing backup ZIP.
  /// Returns the content:// URI to read from, or null on cancel.
  /// v1.10.0 (WS4): [mime] overrides the document type filter.
  Future<String?> openBackupFile({String? mime}) async {
    try {
      final map = await _channel.invokeMethod<Map<Object?, Object?>>(
        'openBackupFile',
        {'mime': mime},
      ).then(_requireMap);
      if (map['cancelled'] == true) return null;
      return map['uri'] as String?;
    } on PlatformException catch (e) {
      throw StorageAccessException(e.message ?? e.code);
    }
  }

  /// v1.10.0 (WS4): writes UTF-8 [content] into the SAF document [uri]
  /// (language-map template export). Fails honestly on provider errors.
  Future<void> writeTextFile(String uri, String content) async {
    try {
      await _channel.invokeMethod<Object?>(
        'writeTextFile',
        {'uri': uri, 'content': content},
      );
    } on PlatformException catch (e) {
      throw StorageAccessException(e.message ?? e.code);
    }
  }

  /// v1.14.0: deletes a file at a real filesystem path (conflict-copy
  /// resolution). Returns false when the file was already gone; throws on
  /// real failures (surfaced verbatim by the caller).
  Future<bool> deleteFile(String path) async {
    final map = await _channel
        .invokeMethod<Map<Object?, Object?>>(
            'deleteFile', {'path': path})
        .then(_requireMap);
    return map['deleted'] == true;
  }

  /// v1.14.0: copies [src] over [dst] (creating/replacing it) and deletes
  /// [src] — the conflict-copy "restore over original" operation. The
  /// copy lands BEFORE the source is removed; a failed copy leaves both
  /// files untouched.
  Future<void> overwriteFile(String src, String dst) async {
    await _channel.invokeMethod<void>(
        'overwriteFile', {'src': src, 'dst': dst});
  }

  /// v1.10.0 (WS4): reads the UTF-8 content of the SAF document [uri]
  /// (language-map import; 4 MiB cap enforced natively).
  Future<String> readTextFile(String uri) async {
    try {
      final map = await _channel
          .invokeMethod<Map<Object?, Object?>>('readTextFile', {'uri': uri})
          .then(_requireMap);
      return map['content'] as String? ?? '';
    } on PlatformException catch (e) {
      throw StorageAccessException(e.message ?? e.code);
    }
  }

  Map<Object?, Object?> _requireMap(Object? value) {
    if (value is Map<Object?, Object?>) return value;
    throw const FormatException('storage bridge returned no map');
  }
}

class StorageAccessRequestResult {
  const StorageAccessRequestResult({this.granted, this.error});

  /// Null when a system settings page was opened instead of a dialog.
  final bool? granted;
  final String? error;
}
