/// Syncthing Flow — localization plumbing (v1.10.0).
///
/// WS2 wires the gen-l10n pipeline into the app; WS4 swaps
/// [FlowLocalizations.content] for the language-map-aware delegate and
/// extends [FlowLocalizations.supportedLocales] with user-installed map
/// languages; WS5 ships the built-in Persian ARB.
///
/// Every surface that pumps the app (production [MaterialApp] and every
/// test harness) installs [FlowLocalizations.delegates] so
/// `AppLocalizations.of(context)` resolves identically everywhere.
library;

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import '../ui/theme.dart' show AppearanceStore;
import '../l10n/app_localizations.dart';
import 'language_map.dart';
import 'map_overrides.dart' show MappedAppLocalizations;

/// Which language the app renders. [system] follows the device language;
/// explicit picks pin the app language regardless of the device.
enum LanguagePref { system, english, persian }

/// Owns the language preference, persisted namespaced `locale.*` through the
/// same key-value seam the appearance system uses (D23).
class LanguageController extends ChangeNotifier {
  LanguageController(this._store) {
    final stored = _store.readInt(_kLanguage);
    _pref = stored != null &&
            stored >= 0 &&
            stored < LanguagePref.values.length
        ? LanguagePref.values[stored]
        : LanguagePref.system;
  }

  static const String _kLanguage = 'locale.language';

  final AppearanceStore _store;

  LanguagePref _pref = LanguagePref.system;

  LanguagePref get pref => _pref;

  /// null = follow the system locale (MaterialApp default resolution).
  Locale? get effectiveLocale => switch (_pref) {
        LanguagePref.system => null,
        LanguagePref.english => const Locale('en'),
        LanguagePref.persian => const Locale('fa'),
      };

  Future<void> setPref(LanguagePref value) async {
    if (value == _pref) return;
    _pref = value;
    await _store.writeInt(_kLanguage, value.index);
    notifyListeners();
  }
}

/// The one seam for localization wiring.
abstract final class FlowLocalizations {
  /// The plain built-in content delegate (no maps) — test harnesses.
  static const LocalizationsDelegate<AppLocalizations> plainContent =
      AppLocalizations.delegate;

  /// Plain delegate set for bare test harnesses (no language maps).
  static const List<LocalizationsDelegate<Object>> delegates = [
    plainContent,
    GlobalMaterialLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
  ];

  /// v1.10.0: built-in languages. Persian joins with app_fa.arb (WS5); WS4
  /// appends user-installed map languages on top.
  static const List<Locale> builtinLocales = [Locale('en'), Locale('fa')];

  /// Plain supported locales (test harnesses).
  static const List<Locale> supportedLocales = builtinLocales;

  /// The app delegate set: map-aware content delegate when [maps] is
  /// provided (production), the plain set otherwise (tests).
  static List<LocalizationsDelegate<Object>> delegatesFor(
      LanguageMapStore? maps) {
    if (maps == null) return delegates;
    return [
      FlowContentDelegate(maps),
      GlobalMaterialLocalizations.delegate,
      GlobalWidgetsLocalizations.delegate,
      GlobalCupertinoLocalizations.delegate,
    ];
  }

  /// supportedLocales for the app: built-ins + every installed map language,
  /// so locale resolution can pick a mapped language for `system` pref.
  static List<Locale> localesFor(LanguageMapStore? maps) {
    if (maps == null || maps.isEmpty) return builtinLocales;
    return [
      ...builtinLocales,
      for (final code in maps.maps.keys) Locale(code),
    ];
  }
}

/// The app-content delegate with the user-map → built-in → English fallback
/// chain (WS4).
class FlowContentDelegate extends LocalizationsDelegate<AppLocalizations> {
  const FlowContentDelegate(this._maps);

  final LanguageMapStore _maps;

  @override
  bool isSupported(Locale locale) => true;

  @override
  Future<AppLocalizations> load(Locale locale) async {
    final language = locale.languageCode.toLowerCase();
    final builtinLanguage = _builtinLanguageFor(language);
    final builtin =
        await AppLocalizations.delegate.load(Locale(builtinLanguage));
    final map = _maps.forCode(language);
    if (map == null || map.entries.isEmpty) return builtin;
    return MappedAppLocalizations(locale.toString(), builtin, map.entries);
  }

  @override
  bool shouldReload(FlowContentDelegate old) => old._maps.revision != _maps.revision;

  @override
  String toString() => 'FlowContentDelegate(${_maps.maps.keys.toList()})';

  /// 'de' has no built-in ARB → the built-in base for a de map is English.
  String _builtinLanguageFor(String languageCode) =>
      FlowLocalizations.builtinLocales
          .any((l) => l.languageCode == languageCode)
          ? languageCode
          : 'en';
}
