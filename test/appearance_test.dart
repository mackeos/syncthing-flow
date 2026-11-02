/// Appearance system tests (decision D23/D26).
///
/// Covers: design-token fidelity (Flow palettes verbatim), catalog integrity
/// (4 dark + 4 light, unique ids/labels), ThemeData construction with exact
/// exact backgrounds, ring palette mapping, and controller persistence
/// semantics against an in-memory store.
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:syncthing_flow/ui/theme.dart';

class _FakeStore implements AppearanceStore {
  final Map<String, Object> data = {};

  @override
  int? readInt(String key) => data[key] as int?;

  @override
  String? readString(String key) => data[key] as String?;

  @override
  Future<void> writeInt(String key, int value) async => data[key] = value;

  @override
  Future<void> writeString(String key, String value) async => data[key] = value;
}

void main() {
  group('palette catalog', () {
    test('dark catalog has the four palette options', () {
      expect(kDarkPalettes.map((p) => p.id), ['flow', 'oled', 'abyss', 'ember']);
    });

    test('light catalog has the four palette options', () {
      expect(kLightPalettes.map((p) => p.id), ['flow', 'paper', 'atoll', 'poppy']);
    });

    test('Flow palettes carry the exact design tokens', () {
      final dark = paletteById('flow', Brightness.dark);
      expect(dark.bg, const Color(0xFF001C51));
      expect(dark.primary, const Color(0xFF069EF9));
      expect(dark.secondary, const Color(0xFF0DBCE3));

      final light = paletteById('flow', Brightness.light);
      expect(light.bg, const Color(0xFFEDF3FA));
      expect(light.primary, const Color(0xFF004596));
      expect(light.secondary, const Color(0xFF0DBCE3));
      expect(light.tertiary, const Color(0xFF069EF9));
    });

    test('OLED surface is pure black; Paper keeps Flow ink on #EDEAE1', () {
      expect(paletteById('oled', Brightness.dark).bg, const Color(0xFF000000));
      final paper = paletteById('paper', Brightness.light);
      expect(paper.bg, const Color(0xFFEDEAE1));
      final flowLight = paletteById('flow', Brightness.light);
      expect(paper.primary, flowLight.primary);
      expect(paper.secondary, flowLight.secondary);
    });

    test('ids are unique across each catalog and labels non-empty', () {
      for (final list in [kDarkPalettes, kLightPalettes]) {
        final ids = list.map((p) => p.id).toSet();
        expect(ids.length, list.length);
        for (final p in list) {
          expect(p.label, isNotEmpty);
          expect(p.brightness, list == kDarkPalettes ? Brightness.dark : Brightness.light);
        }
      }
    });
  });

  group('buildTheme', () {
    test('uses the exact specified background as scaffold/surface color', () {
      for (final p in [...kDarkPalettes, ...kLightPalettes]) {
        final theme = buildTheme(p);
        expect(theme.colorScheme.surface, p.bg, reason: 'surface for ${p.id}');
        expect(theme.scaffoldBackgroundColor, p.bg, reason: 'scaffold for ${p.id}');
        expect(theme.useMaterial3, isTrue);
        expect(theme.colorScheme.primary, p.primary);
        expect(theme.colorScheme.secondary, p.secondary);
      }
    });

    test('container roles stay distinct from the surface', () {
      final theme = buildTheme(paletteById('flow', Brightness.dark));
      final scheme = theme.colorScheme;
      expect(scheme.surfaceContainer, isNot(scheme.surface));
      expect(scheme.surfaceContainerHigh, isNot(scheme.surfaceContainer));
    });
  });

  group('ringPaletteFor', () {
    test('Flow palettes use the Node Ring Rev 07 tokens verbatim', () {
      expect(ringPaletteFor(paletteById('flow', Brightness.dark)).rail,
          const Color(0xFF004596));
      expect(ringPaletteFor(paletteById('flow', Brightness.dark)).hub,
          const Color(0xFF069EF9));
      expect(ringPaletteFor(paletteById('flow', Brightness.dark)).offGray,
          const Color(0xFF4E5D80));
      expect(ringPaletteFor(paletteById('flow', Brightness.light)).arm,
          const Color(0xFF004596));
      expect(ringPaletteFor(paletteById('flow', Brightness.light)).offGray,
          const Color(0xFF76829E));
    });

    test('every app palette maps to a distinct ring palette', () {
      final all = [
        ...kDarkPalettes.map(ringPaletteFor),
        ...kLightPalettes.map(ringPaletteFor),
      ];
      // flow-dark/paper share ink by design; every other mapping must be unique.
      expect(all.map((r) => '${r.rail.toARGB32()}-${r.hub.toARGB32()}-${r.rest.toARGB32()}').toSet().length,
          all.length - 1);
    });
  });

  group('AppearanceController', () {
    test('defaults: system mode, Flow on both brightness buckets', () {
      final c = AppearanceController(_FakeStore());
      expect(c.mode, ThemeModePref.system);
      expect(c.materialThemeMode, ThemeMode.system);
      expect(c.darkPaletteId, 'flow');
      expect(c.lightPaletteId, 'flow');
    });

    test('picks persist and round-trip through the store', () async {
      final store = _FakeStore();
      final c = AppearanceController(store);
      await c.setMode(ThemeModePref.dark);
      await c.setDarkPalette('ember');
      await c.setLightPalette('poppy');

      final c2 = AppearanceController(store);
      expect(c2.mode, ThemeModePref.dark);
      expect(c2.materialThemeMode, ThemeMode.dark);
      expect(c2.darkPaletteId, 'ember');
      expect(c2.lightPaletteId, 'poppy');
    });

    test('invalid palette ids are rejected, defaults survive corruption', () {
      final store = _FakeStore()
        ..data['appearance.colorDark'] = 'not-a-palette'
        ..data['appearance.themeMode'] = 99;
      final c = AppearanceController(store);
      expect(c.darkPaletteId, 'flow');
      expect(c.mode, ThemeModePref.system);
    });

    test('launcher icon preference defaults dark and round-trips', () async {
      final store = _FakeStore();
      final c = AppearanceController(store);
      expect(c.launcherIcon, 'dark');
      await c.setLauncherIcon('light');
      expect(c.launcherIcon, 'light');
      final c2 = AppearanceController(store);
      expect(c2.launcherIcon, 'light');
      // Anything else normalizes to dark.
      await c2.setLauncherIcon('neon');
      expect(c2.launcherIcon, 'dark');
    });

    test('notifyListeners fires on changes', () async {
      final c = AppearanceController(_FakeStore());
      var fired = 0;
      c.addListener(() => fired++);
      await c.setMode(ThemeModePref.light);
      await c.setLightPalette('atoll');
      expect(fired, 2);
    });
  });
}
