/// Custom language maps (v1.10.0 WS4).
///
/// A language map is a simple JSON key→string overlay the user installs to
/// run the app in ANY language without shipping a built-in translation:
///
/// ```json
/// {
///   "meta": {
///     "targetLanguage": "de",
///     "name": "Deutsch (community)",
///     "direction": "ltr",
///     "targetAppVersion": "1.10.0"
///   },
///   "entries": { "navHome": "Start", "...": "..." }
/// }
/// ```
///
/// Resolution chain: user map → built-in ARB → English.
/// v1 constraints: simple strings only — ICU plurals
/// always render the built-in text; placeholder sets must match the
/// English template exactly, otherwise the entry is ignored with a warning.
/// Storage rides the same key-value seam as every other preference (D23),
/// one JSON blob per language under `locale.map.<code>`.
library;

import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../ui/theme.dart' show AppearanceStore;
import 'map_overrides.dart' show kFlowPluralKeys, kFlowStringCatalog;

/// One installed language map (validated).
class LanguageMapData {
  const LanguageMapData({
    required this.languageCode,
    required this.name,
    required this.entries,
    this.direction,
    this.targetAppVersion,
    this.warnings = const [],
  });

  /// BCP47 language subtag the map targets ('de', 'pt', ...).
  final String languageCode;

  /// Display name (shown in the maps screen).
  final String name;

  /// 'ltr' | 'rtl' | null (null = inherit the language's default).
  final String? direction;

  /// Informational: the app version the map was written against.
  final String? targetAppVersion;

  /// Validated overrides actually applied (key → text).
  final Map<String, String> entries;

  /// Non-fatal issues found at import time (unknown keys, plural keys,
  /// placeholder mismatches) — surfaced in the maps screen.
  final List<String> warnings;

  /// Overridden keys / total overridable catalog keys.
  double get coverage {
    final total = kFlowStringCatalog.length - kFlowPluralKeys.length;
    if (total == 0) return 0;
    return entries.length / total;
  }

  Map<String, dynamic> toJson() => {
        'meta': {
          'targetLanguage': languageCode,
          'name': name,
          if (direction != null) 'direction': direction,
          if (targetAppVersion != null) 'targetAppVersion': targetAppVersion,
        },
        'entries': entries,
      };
}

/// Result of parsing + validating a map JSON document.
class LanguageMapParseResult {
  const LanguageMapParseResult(this.map, this.fatalError);
  final LanguageMapData? map;

  /// Non-null when the document could not be installed at all.
  final String? fatalError;

  bool get ok => fatalError == null && map != null;
}

/// Owns the installed maps, persisted as JSON blobs (D23 seam).
class LanguageMapStore extends ChangeNotifier {
  LanguageMapStore(this._store) {
    for (final code in _installedCodes()) {
      final raw = _store.readString('$_prefix$code');
      if (raw == null) continue;
      try {
        final data = _decodeStored(raw);
        if (data != null) _maps[code] = data;
      } catch (_) {
        // A corrupted blob must never crash the app; it is simply absent.
      }
    }
  }

  static const String _prefix = 'locale.map.';

  final AppearanceStore _store;
  final Map<String, LanguageMapData> _maps = {};
  int _revision = 0;

  /// Monotonic change counter — the content delegate compares revisions to
  /// decide when the Localizations cache must reload.
  int get revision => _revision;

  /// Unmodifiable view: code → map.
  Map<String, LanguageMapData> get maps => Map.unmodifiable(_maps);

  bool get isEmpty => _maps.isEmpty;

  LanguageMapData? forCode(String languageCode) => _maps[languageCode];

  // ------------------------------------------------------------- import

  /// Parses + validates [raw] and installs it (replacing any map for the
  /// same language). Throws [FormatException] with a precise reason when
  /// the document is unusable; warnings are returned on the data.
  LanguageMapParseResult installFromJson(String raw) {
    Object? doc;
    try {
      doc = const JsonDecoder().convert(raw);
    } on FormatException catch (e) {
      return LanguageMapParseResult(null, 'Not valid JSON: ${e.message}');
    }
    if (doc is! Map<String, dynamic>) {
      return LanguageMapParseResult(null,
          'The map must be a JSON object with a "meta" block and "entries".');
    }

    // Accept BOTH the shipped layout ({"meta": {...}, "entries": {...}})
    // and the flat editing layout where strings sit at the top level.
    final meta = (doc['meta'] as Map<String, dynamic>?) ?? const {};
    final rawEntries = (doc['entries'] as Map<String, dynamic>?) ?? doc;

    final code = (meta['targetLanguage'] as String?)?.trim() ?? '';
    if (code.isEmpty) {
      return LanguageMapParseResult(null,
          'meta.targetLanguage is missing (e.g. "de", "pt", "tr").');
    }
    if (!RegExp(r'^[a-zA-Z]{2,3}(-[A-Za-z0-9]{2,8})*$').hasMatch(code)) {
      return LanguageMapParseResult(
          null, 'meta.targetLanguage "$code" is not a valid language code.');
    }
    final directionRaw = meta['direction'] as String?;
    if (directionRaw != null &&
        directionRaw != 'ltr' &&
        directionRaw != 'rtl') {
      return LanguageMapParseResult(
          null, 'meta.direction must be "ltr" or "rtl" (got "$directionRaw").');
    }

    final warnings = <String>[];
    final entries = <String, String>{};
    rawEntries.forEach((key, value) {
      if (key == 'meta') return;
      if (!kFlowStringCatalog.containsKey(key)) {
        warnings.add('unknown key ignored: $key');
        return;
      }
      if (kFlowPluralKeys.contains(key)) {
        warnings.add('$key is a plural — maps cannot override it in v1');
        return;
      }
      if (value is! String) {
        warnings.add('$key ignored: value must be a string');
        return;
      }
      final expected = _placeholdersOf(kFlowStringCatalog[key]!);
      final got = _placeholdersOf(value);
      if (!setEquals(expected, got)) {
        warnings.add(
            '$key ignored: placeholders $got do not match the required $expected');
        return;
      }
      entries[key] = value;
    });

    if (entries.isEmpty) {
      return LanguageMapParseResult(null,
          'No usable entries ${warnings.isEmpty ? '' : '($warnings)'} — the map would change nothing.');
    }

    final data = LanguageMapData(
      languageCode: code.toLowerCase(),
      name: (meta['name'] as String?)?.trim() ?? code.toUpperCase(),
      direction: directionRaw,
      targetAppVersion: meta['targetAppVersion'] as String?,
      entries: Map.unmodifiable(entries),
      warnings: List.unmodifiable(warnings),
    );
    _persist(data);
    return LanguageMapParseResult(data, null);
  }

  void remove(String languageCode) {
    final code = languageCode.toLowerCase();
    if (_maps.remove(code) == null) return;
    _store.writeString('$_prefix$code', '');
    _writeIndex();
    _revision++;
    notifyListeners();
  }

  // ------------------------------------------------------------ template

  /// The example map shipped to the user: full catalog, English text as the
  /// starting point, meta pre-filled — edit values, set meta.targetLanguage,
  /// re-import — the map is a plain JSON file, so editing a downloaded
  /// example locally is the intended customization path.
  String exportTemplate({String targetLanguage = 'en'}) {
    return const JsonEncoder.withIndent('  ').convert({
      'meta': {
        'targetLanguage': targetLanguage,
        'name': 'My Language (edit me)',
        'direction': 'ltr',
        'targetAppVersion': '1.10.0',
        '_guide': [
          'Set meta.targetLanguage to your language code (e.g. "de").',
          'Translate any subset of the entries below — missing keys fall back to English.',
          'Keep {placeholders} like {count} exactly as they appear.',
          'Plural keys are overridden by the app built-in in v1 and can be left as-is.',
        ],
      },
      'entries': kFlowStringCatalog,
    });
  }

  // ------------------------------------------------------------ internal

  void _persist(LanguageMapData data) {
    _maps[data.languageCode] = data;
    _store.writeString(
        '$_prefix${data.languageCode}',
        const JsonEncoder.withIndent('  ').convert(data.toJson()));
    _writeIndex();
    _revision++;
    notifyListeners();
  }

  /// AppearanceStore has no key enumeration, so installed codes are kept in
  /// a small index blob alongside the maps.
  void _writeIndex() {
    _store.writeString(
        '${_prefix}index', jsonEncode(_maps.keys.toList(growable: false)));
  }

  List<String> _installedCodes() {
    // AppearanceStore has no key enumeration; codes are discoverable from
    // their non-empty stored blobs via a marker index entry.
    final index = _store.readString('${_prefix}index');
    if (index == null || index.isEmpty) return const [];
    try {
      final list = const JsonDecoder().convert(index) as List<dynamic>;
      return list.cast<String>();
    } on FormatException {
      return const [];
    }
  }

  LanguageMapData? _decodeStored(String raw) {
    final doc = const JsonDecoder().convert(raw) as Map<String, dynamic>;
    final meta = doc['meta'] as Map<String, dynamic>? ?? const {};
    final entries = (doc['entries'] as Map<String, dynamic>? ?? const {})
        .map((k, v) => MapEntry(k, v as String));
    return LanguageMapData(
      languageCode: meta['targetLanguage'] as String,
      name: meta['name'] as String? ?? meta['targetLanguage'] as String,
      direction: meta['direction'] as String?,
      targetAppVersion: meta['targetAppVersion'] as String?,
      entries: Map.unmodifiable(entries),
    );
  }
}

Set<String> _placeholdersOf(String template) {
  // ICU-plural-aware: only placeholders before the ', plural,' selector.
  final cut = template.indexOf(', plural,');
  final scan = cut >= 0 ? template.substring(0, cut) : template;
  return RegExp(r'\{(\w+)\}').allMatches(scan).map((m) => m.group(1)!).toSet();
}
