#!/usr/bin/env dart
// GENERATED OUTPUT GENERATOR for the v1.10.0 language-map feature (WS4).
//
// Reads lib/l10n/app_en.arb (the catalog) and emits lib/i18n/map_overrides.dart:
//   * class MappedAppLocalizations — implements every AppLocalizations string
//     member as `map override -> built-in fallback` (type-safe, no mirrors);
//   * const Map<String, String> kFlowStringCatalog — the English template
//     catalog (key -> ARB value) for language-map templates + validation;
//   * const Set<String> kFlowPluralKeys — ICU plural keys, which custom maps
//     cannot override in v1 (they always fall back to the built-in text).
//
// Re-run after ANY change to app_en.arb:
//   flutter dart run scripts/gen_map_overrides.dart  (or: dart run ...)
// `flutter analyze` fails the build if map_overrides.dart drifts behind the
// ARB (missing/extra overrides).
// ignore_for_file: avoid_print
import 'dart:convert';
import 'dart:io';

void main() {
  final arbPath = File('lib/l10n/app_en.arb');
  final arb = jsonDecode(arbPath.readAsStringSync()) as Map<String, dynamic>;

  final keys = <String>[];
  final placeholders = <String, Map<String, String>>{}; // key -> name -> type
  final isPlural = <String>{};
  final values = <String, String>{};

  arb.forEach((k, v) {
    if (k.startsWith('@')) return;
    keys.add(k);
    values[k] = v as String;
    final meta = arb['@$k'] as Map<String, dynamic>?;
    if (v.contains(', plural,')) isPlural.add(k);
    final ph = meta?['placeholders'] as Map<String, dynamic>?;
    if (ph != null) {
      placeholders[k] =
          ph.map((name, spec) => MapEntry(name, spec['type'] as String));
    }
  });

  String escape(String s) => s
      .replaceAll('\\', r'\\')
      .replaceAll("'", r"\'")
      .replaceAll('\$', r'\$')
      .replaceAll('\n', r'\n');

  final out = StringBuffer()
    ..writeln('// GENERATED FILE — do not edit by hand.')
    ..writeln('// Regenerate after changing lib/l10n/app_en.arb:')
    ..writeln('//   dart run scripts/gen_map_overrides.dart')
    ..writeln('//')
    ..writeln('// Backing for the language-map feature (v1.10.0 WS4): every')
    ..writeln('// AppLocalizations string member reads the user map first and')
    ..writeln('// falls back to the built-in text. ICU plurals always fall back')
    ..writeln('// (custom maps are simple key->string in v1).')
    ..writeln("import '../l10n/app_localizations.dart';")
    ..writeln()
    ..writeln('/// English template catalog (key -> ARB text).')
    ..writeln('const Map<String, String> kFlowStringCatalog = {')
    ..write(keys
        .map((k) => "  '$k': '${escape(values[k] ?? '')}',")
        .join('\n'))
    ..writeln('\n};')
    ..writeln()
    ..writeln('/// Keys whose built-in text is an ICU plural — not overridable')
    ..writeln('// by v1 language maps (custom entries for them are ignored).')
    ..writeln('const Set<String> kFlowPluralKeys = {')
    ..write(isPlural.map((k) => "  '$k',").join('\n'))
    ..writeln('\n};')
    ..writeln()
    ..writeln('/// An [AppLocalizations] whose members read [mapEntries] first')
    ..writeln('/// and fall back to [mapFallback] (the built-in instance for the')
    ..writeln('/// effective locale).')
    ..writeln('class MappedAppLocalizations extends AppLocalizations {')
    ..writeln(
        '  MappedAppLocalizations(super.locale, this.mapFallback, this.mapEntries);')
    ..writeln()
    ..writeln('  final AppLocalizations mapFallback;')
    ..writeln('  final Map<String, String> mapEntries;')
    ..writeln()
    ..writeln('  String _plain(String key, String fb) => mapEntries[key] ?? fb;')
    ..writeln('  String _fmt(String key, String fb, Map<String, String> ph) {')
    ..writeln('    final template = mapEntries[key];')
    ..writeln('    if (template == null) return fb;')
    ..writeln('    var out = template;')
    ..writeln("    ph.forEach((name, value) { out = out.replaceAll('{\$name}', value); });")
    ..writeln('    return out;')
    ..writeln('  }')
    ..writeln();

  for (final k in keys) {
    final ph = placeholders[k];
    if (ph == null || ph.isEmpty) {
      out.writeln(
          "  @override\n  String get $k => _plain('$k', mapFallback.$k);\n");
      continue;
    }
    // gen-l10n emits method parameters in the ARB @meta DECLARATION order —
    // NOT alphabetical. jsonDecode preserves insertion order (LinkedHashMap).
    final orderedNames = ph.keys.toList();
    final params =
        orderedNames.map((n) => '${ph[n]} $n').join(', ');
    final argsMap = orderedNames
        .map((n) => "'$n': ${_argExpr(ph[n]!, n)}")
        .join(', ');
    final call = orderedNames.map((n) => n).join(', ');
    if (isPlural.contains(k)) {
      out.writeln(
          '  @override\n  String $k($params) => mapFallback.$k($call); // ICU plural: built-in only (v1)\n');
    } else {
      out.writeln(
          '  @override\n  String $k($params) => _fmt(\'$k\', mapFallback.$k($call), {$argsMap});\n');
    }
  }
  out.writeln('}');

  File('lib/i18n/map_overrides.dart').writeAsStringSync(out.toString());
  print('emitted lib/i18n/map_overrides.dart: ${keys.length} keys '
      '(${isPlural.length} plural fallbacks)');
}

String _argExpr(String type, String name) {
  switch (type) {
    case 'int':
    case 'num':
      return '$name.toString()';
    case 'double':
      return '$name.toStringAsFixed(1)';
    default:
      return name;
  }
}
