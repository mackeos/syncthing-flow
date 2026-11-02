/// Layout-direction tests (v1.10.0 WS3).
///
/// Contract: the Appearance toggle persists through the D23 store seam, and
/// an explicit pick wraps the WHOLE shell in a fixed [Directionality] (the
/// main.dart builder); `system` leaves the locale-derived direction intact.
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:syncthing_flow/i18n/flow_localizations.dart';
import 'package:syncthing_flow/main.dart';
import 'package:syncthing_flow/storage/sync_prefs.dart';
import 'package:syncthing_flow/ui/theme.dart';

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

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  SharedPreferences.setMockInitialValues({});

  test('layout-direction pref persists and round-trips', () async {
    final store = _MemoryStore();
    final c = AppearanceController(store);
    expect(c.layoutDirection, LayoutDirectionPref.system);
    await c.setLayoutDirection(LayoutDirectionPref.rtl);
    expect(store.readInt('appearance.layoutDirection'), 2);

    final reloaded = AppearanceController(store);
    expect(reloaded.layoutDirection, LayoutDirectionPref.rtl);
    expect(reloaded.layoutDirection.materialDirection, TextDirection.rtl);
  });

  test('materialDirection mapping', () {
    expect(LayoutDirectionPref.system.materialDirection, isNull);
    expect(LayoutDirectionPref.ltr.materialDirection, TextDirection.ltr);
    expect(LayoutDirectionPref.rtl.materialDirection, TextDirection.rtl);
  });

  testWidgets('an explicit RTL pick forces the shell direction regardless '
      'of the app language', (tester) async {
    final store = _MemoryStore(
        {'appearance.layoutDirection': LayoutDirectionPref.rtl.index});
    await tester.pumpWidget(SyncthingFlowApp(
      appearance: AppearanceController(store),
      syncPrefs: SyncPrefsController(store),
      language: LanguageController(store),
    ));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(milliseconds: 100));

    final ctx = tester.element(find.byType(NavigationBar));
    expect(Directionality.of(ctx), TextDirection.rtl,
        reason: 'the builder-wrapped Directionality must reach the shell');
  });

  testWidgets('system keeps the ambient LTR direction for an English app',
      (tester) async {
    final store = _MemoryStore();
    await tester.pumpWidget(SyncthingFlowApp(
      appearance: AppearanceController(store),
      syncPrefs: SyncPrefsController(store),
      language: LanguageController(store),
    ));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(milliseconds: 100));

    final ctx = tester.element(find.byType(NavigationBar));
    expect(Directionality.of(ctx), TextDirection.ltr);
  });
}
