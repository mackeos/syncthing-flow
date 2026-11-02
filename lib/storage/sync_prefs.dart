/// Sync behavior preferences (v1.9.0).
///
/// Currently one switch: whether accepting an incoming folder offer should
/// automatically share the folder back to the offering device (official
/// Syncthing behavior — the Web GUI pre-checks the sharing device in the
/// folder form). Default ON ("like the official
/// version"). Storage is the same key-value seam the appearance system uses
/// (`shared_preferences` in the app, in-memory fake in tests), namespaced
/// `sync.*`.
library;

import 'package:flutter/foundation.dart';

import '../ui/theme.dart' show AppearanceStore;

class SyncPrefsController extends ChangeNotifier {
  SyncPrefsController(this._store) {
    final stored = _store.readInt(_kAutoShareBack);
    // null (never set) and 1 both mean the default ON.
    _autoShareBack = stored != 0;
    // v1.14.0: empty string is the tombstone for "no cached list".
    final cached = _store.readString(_kLastFolders);
    _lastKnownFoldersJson =
        (cached == null || cached.isEmpty) ? null : cached;
  }

  static const String _kAutoShareBack = 'sync.autoShareBack';
  static const String _kLastFolders = 'sync.lastKnownFoldersJson';

  final AppearanceStore _store;

  bool _autoShareBack = true;
  String? _lastKnownFoldersJson;

  /// When true, the folder form pre-checks the offering device so accepting
  /// an offer shares the folder back — matching the official client.
  bool get autoShareBack => _autoShareBack;

  Future<void> setAutoShareBack(bool value) async {
    if (value == _autoShareBack) return;
    _autoShareBack = value;
    await _store.writeInt(_kAutoShareBack, value ? 1 : 0);
    notifyListeners();
  }

  /// v1.14.0: durable last-known sync folder list (engine JSON), read by
  /// the share-target screen when the engine is down so a cold share still
  /// offers the real destinations. Written ONLY from the config controller
  /// after the engine itself confirmed the list — never fabricated.
  String? get lastKnownFoldersJson => _lastKnownFoldersJson;

  Future<void> setLastKnownFoldersJson(String? value) async {
    final next = (value == null || value.isEmpty) ? null : value;
    if (next == _lastKnownFoldersJson) return;
    _lastKnownFoldersJson = next;
    await _store.writeString(_kLastFolders, next ?? '');
    // No notifyListeners: the cache is read at share-screen mount time,
    // not observed by widgets — avoids rebuild churn on config reloads.
  }
}
