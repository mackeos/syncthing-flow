/// Language-map tests (v1.10.0 WS4).
///
/// Contract: template → edit → install round-trip; validation honesty
/// (unknown keys, plurals and placeholder mismatches are reported and
/// skipped, never crash); map overrides beat built-in, built-in beats
/// English; plurals always render the built-in text.
library;

import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:syncthing_flow/i18n/flow_localizations.dart';
import 'package:syncthing_flow/i18n/language_map.dart';
import 'package:syncthing_flow/i18n/map_overrides.dart';
import 'package:syncthing_flow/l10n/app_localizations.dart';
import 'package:syncthing_flow/ui/theme.dart' show AppearanceStore;

class _MemoryStore implements AppearanceStore {
  final Map<String, Object> data;
  _MemoryStore([Map<String, Object>? data]) : data = data ?? {};

  @override
  int? readInt(String key) => data[key] as int?;
  @override
  String? readString(String key) => data[key] as String?;
  @override
  Future<void> writeInt(String key, int value) async => data[key] = value;
  @override
  Future<void> writeString(String key, String value) async =>
      data[key] = value;
}

Map<String, dynamic> _template() =>
    const JsonDecoder().convert(LanguageMapStore(_MemoryStore()).exportTemplate())
        as Map<String, dynamic>;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('template exports the full catalog and re-imports as a valid map',
      () {
    final template = _template();
    expect((template['entries'] as Map).length, kFlowStringCatalog.length);
    final meta = template['meta'] as Map;
    expect(meta['targetLanguage'], 'en');

    final store = LanguageMapStore(_MemoryStore());
    // Simulate the customization flow: edit meta.targetLanguage + a few values.
    (template['meta'] as Map)['targetLanguage'] = 'de';
    (template['meta'] as Map)['name'] = 'Deutsch';
    final entries = template['entries'] as Map<String, dynamic>;
    entries['navHome'] = 'Start';
    entries['navFolders'] = 'Ordner';

    final result = store.installFromJson(const JsonEncoder().convert(template));
    expect(result.ok, isTrue, reason: result.fatalError);
    final map = result.map!;
    expect(map.languageCode, 'de');
    expect(map.name, 'Deutsch');
    expect(map.coverage, closeTo(1.0, 0.001));
  });

  test('validation: unknown keys, plurals and placeholder mismatches are '
      'reported and skipped; fatal problems never install', () {
    final store = LanguageMapStore(_MemoryStore());
    final doc = {
      'meta': {'targetLanguage': 'pt', 'name': 'Português'},
      'entries': {
        'navHome': 'Início',
        'notARealKey': 'bogus', // unknown → warning
        'detailConflictsBanner': 'x', // plural → warning + skipped
        'homeRescanRequested': '{things} requested', // placeholder mismatch → warning
        'navFolders': 42, // non-string → warning
      },
    };
    final result = store.installFromJson(const JsonEncoder().convert(doc));
    expect(result.ok, isTrue);
    final map = result.map!;
    expect(map.entries.keys, ['navHome']);
    expect(map.warnings, hasLength(4));

    // Fatal cases.
    expect(store.installFromJson('not json').ok, isFalse);
    expect(store.installFromJson('[]').ok, isFalse);
    expect(
      store.installFromJson('{"entries": {"navHome": "x"}}').ok,
      isFalse,
      reason: 'missing meta.targetLanguage is fatal',
    );
    expect(
      store.installFromJson(const JsonEncoder().convert({
        'meta': {'targetLanguage': 'not a code!'},
        'entries': {'navHome': 'x'},
      })).ok,
      isFalse,
    );
  });

  test('install persists; a fresh store reloads from the index', () {
    final store = _MemoryStore();
    final first = LanguageMapStore(store);
    first.installFromJson(const JsonEncoder().convert({
      'meta': {'targetLanguage': 'tr', 'name': 'Türkçe'},
      'entries': {'navSettings': 'Ayarlar'},
    }));
    final reloaded = LanguageMapStore(store);
    expect(reloaded.maps.keys, ['tr']);
    expect(reloaded.forCode('tr')!.entries['navSettings'], 'Ayarlar');

    reloaded.remove('tr');
    expect(LanguageMapStore(store).isEmpty, isTrue);
  });

  testWidgets('MappedAppLocalizations: map beats built-in; built-in fills '
      'the rest; plurals always built-in', (tester) async {
    late BuildContext captured;
    await tester.pumpWidget(MaterialApp(
      localizationsDelegates: FlowLocalizations.delegates,
      supportedLocales: FlowLocalizations.supportedLocales,
      home: Builder(builder: (context) {
        captured = context;
        return const SizedBox.shrink();
      }),
    ));

    final fallback = await AppLocalizations.delegate.load(const Locale('en'));
    final mapped = MappedAppLocalizations(
      'de',
      fallback,
      {
        'navHome': 'Start',
        'commonOperationFailed': '{operation} ist fehlgeschlagen',
      },
    );

    expect(mapped.navHome, 'Start', reason: 'override wins');
    expect(mapped.navFolders, fallback.navFolders, reason: 'built-in fills');
    expect(
      mapped.commonOperationFailed('Backup'),
      'Backup ist fehlgeschlagen',
      reason: 'placeholder formats from the map template',
    );
    // Plural: built-in text regardless of any map entry.
    expect(
      mapped.detailConflictsBanner(3),
      '3 conflict copies in this directory',
    );
    expect(captured, isNotNull);
  });

  testWidgets('FlowContentDelegate applies the installed map for its '
      'language and stays plain for built-in languages', (tester) async {
    final store = _MemoryStore();
    final maps = LanguageMapStore(store);
    maps.installFromJson(const JsonEncoder().convert({
      'meta': {'targetLanguage': 'de', 'name': 'Deutsch'},
      'entries': {'navHome': 'Start'},
    }));

    final delegate = FlowContentDelegate(maps);
    final de = await delegate.load(const Locale('de'));
    expect(de, isA<MappedAppLocalizations>());
    expect((de as MappedAppLocalizations).mapEntries['navHome'], 'Start');

    // English keeps the built-in instance (map is per-language).
    final en = await delegate.load(const Locale('en'));
    expect(en, isNot(isA<MappedAppLocalizations>()));

    // A language with no map resolves its built-in base (English).
    final fr = await delegate.load(const Locale('fr'));
    expect(fr.navHome, 'Home');
  });
}
