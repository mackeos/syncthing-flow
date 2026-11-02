/// Share-target inbound client (v1.12.0).
///
/// Thin wrapper over the native `com.mackeos.syncflow/share` channel: the
/// platform stages shared streams into a private cache area the moment the
/// intent lands (ShareInbound.kt); this class peeks at that staging area,
/// runs the import into a chosen sync folder, or discards it. Every call
/// degrades to "nothing inbound" on platforms without the channel (tests,
/// non-Android) instead of throwing.
library;

import 'package:flutter/services.dart';

class ShareInboundFile {
  const ShareInboundFile({
    required this.name,
    required this.mime,
    required this.size,
  });

  final String name;
  final String mime;
  final int size;

  static ShareInboundFile? fromMap(Object? raw) {
    if (raw is! Map<Object?, Object?>) return null;
    final name = raw['name'] as String?;
    if (name == null || name.isEmpty) return null;
    return ShareInboundFile(
      name: name,
      mime: raw['mime'] as String? ?? '*/*',
      size: raw['size'] is int ? raw['size'] as int : 0,
    );
  }
}

class ShareImportResult {
  const ShareImportResult({
    required this.name,
    required this.ok,
    this.error,
    this.path,
  });

  final String name;
  final bool ok;
  final String? error;
  final String? path;

  static ShareImportResult fromMap(Object? raw) {
    if (raw is! Map<Object?, Object?>) {
      return const ShareImportResult(name: '?', ok: false, error: 'malformed');
    }
    return ShareImportResult(
      name: raw['name'] as String? ?? '?',
      ok: raw['ok'] == true,
      error: raw['error'] as String?,
      path: raw['path'] as String?,
    );
  }
}

class ShareInboundSnapshot {
  const ShareInboundSnapshot({
    required this.files,
    required this.text,
  });

  final List<ShareInboundFile> files;
  final String? text;

  bool get isEmpty => files.isEmpty && text == null;
}

class ShareInbound {
  ShareInbound({MethodChannel? channel})
      : _channel = channel ??
            const MethodChannel('com.mackeos.syncflow/share');

  final MethodChannel _channel;

  /// Peek at the staging area; nothing is consumed.
  Future<ShareInboundSnapshot> pull() async {
    try {
      final map = await _channel
          .invokeMethod<Map<Object?, Object?>>('pullInbound')
          .then(_requireMap);
      final files = (map['files'] as List<Object?>?)
              ?.map(ShareInboundFile.fromMap)
              .whereType<ShareInboundFile>()
              .toList() ??
          const <ShareInboundFile>[];
      return ShareInboundSnapshot(files: files, text: map['text'] as String?);
    } on PlatformException {
      rethrow;
    } on MissingPluginException {
      return const ShareInboundSnapshot(files: [], text: null);
    }
  }

  /// Imports everything staged into the sync folder at [folderPath] and
  /// clears the staging area. [textNote] is only informational (the native
  /// side stages text itself).
  Future<List<ShareImportResult>> importTo(String folderPath) async {
    final map = await _channel
        .invokeMethod<Map<Object?, Object?>>(
          'importToFolder',
          <String, Object?>{'folderPath': folderPath},
        )
        .then(_requireMap);
    final results = (map['results'] as List<Object?>?)
            ?.map(ShareImportResult.fromMap)
            .toList() ??
        const <ShareImportResult>[];
    return results;
  }

  /// Drops everything staged (user cancelled).
  Future<void> discard() async {
    try {
      await _channel.invokeMethod<Object?>('discardInbound');
    } on MissingPluginException {
      // Nothing staged anywhere.
    }
  }

  Map<Object?, Object?> _requireMap(Object? raw) {
    if (raw is Map<Object?, Object?>) return raw;
    throw PlatformException(code: 'badarg', message: 'expected a map');
  }
}
