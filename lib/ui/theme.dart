/// Syncthing Flow — appearance system.
///
/// Design model (M6, decisions D23/D26; v1.8.0 ring inks):
///  * Two dropdowns in Settings: **Theme** (system / light / dark) and
///    **Colors** (the palette set matching the effective brightness).
///  * Dark palettes: Flow (Node-Ring azure, bg #001C51), OLED (bg #000000),
///    Abyss (deep-teal, house palette), Ember (crimson, house palette).
///  * Light palettes: Flow (bg #EDF3FA), Paper (Flow colors on #EDEAE1),
///    Atoll (teal, house palette), Poppy (crimson, house palette).
///  * Flow palettes carry the exact design tokens; every surface/background
///    color below is taken verbatim from the design specification.
///  * v1.8.0: every RING palette is a single-hue ladder with a pure neutral
///    off-gray (see [RingPalette]) — same machine as Flow, one spectrum per
///    theme, connected beads always distinguishable from disconnected.
///
/// The Node Ring living mark (lib/ui/ring_mark.dart) derives its paint colors
/// from the active palette via [ringPalette] so mark, icons and app shell
/// always read as one identity. Flow palettes use the Node Ring Rev 07
/// tokens verbatim.
library;

import 'package:flutter/material.dart';

/// Which mode the user selected in the Theme dropdown.
enum ThemeModePref { system, light, dark }

/// Which layout direction the app renders (v1.10.0 WS3). [system] follows
/// the ambient locale direction; explicit picks force the whole shell —
/// a user-facing toggle for testing the RTL work and for readers who
/// want a fixed direction regardless of app language.
enum LayoutDirectionPref { system, ltr, rtl }

extension LayoutDirectionPrefX on LayoutDirectionPref {
  /// null = follow the ambient (locale-derived) direction.
  TextDirection? get materialDirection => switch (this) {
        LayoutDirectionPref.system => null,
        LayoutDirectionPref.ltr => TextDirection.ltr,
        LayoutDirectionPref.rtl => TextDirection.rtl,
      };
}

/// One named color palette. [bg] is the exact specified background.
class AppPalette {
  const AppPalette({
    required this.id,
    required this.label,
    required this.brightness,
    required this.bg,
    required this.primary,
    required this.secondary,
    required this.tertiary,
    required this.onSurface,
    required this.onPrimary,
    required this.onSecondary,
  });

  final String id;
  final String label;
  final Brightness brightness;
  final Color bg;
  final Color primary;
  final Color secondary;
  final Color tertiary;
  final Color onSurface;
  final Color onPrimary;
  final Color onSecondary;

  bool get isDark => brightness == Brightness.dark;
}

/// Design token set (2026-10-14):
/// Flow DARK  : #001C51 · #069EF9 · #0DBCE3 · #069EF9
/// Flow LIGHT : #EDF3FA · #004596 · #0DBCE3 · #069EF9
const List<AppPalette> kDarkPalettes = [
  AppPalette(
    id: 'flow',
    label: 'Flow',
    brightness: Brightness.dark,
    bg: Color(0xFF001C51),
    primary: Color(0xFF069EF9),
    secondary: Color(0xFF0DBCE3),
    tertiary: Color(0xFF069EF9),
    onSurface: Color(0xFFE4EEFF),
    onPrimary: Color(0xFF001C51),
    onSecondary: Color(0xFF001C51),
  ),
  AppPalette(
    id: 'oled',
    label: 'OLED',
    brightness: Brightness.dark,
    bg: Color(0xFF000000),
    primary: Color(0xFF069EF9),
    secondary: Color(0xFF0DBCE3),
    tertiary: Color(0xFF069EF9),
    onSurface: Color(0xFFE4EEFF),
    onPrimary: Color(0xFF000000),
    onSecondary: Color(0xFF000000),
  ),
  AppPalette(
    id: 'abyss',
    label: 'Abyss',
    brightness: Brightness.dark,
    bg: Color(0xFF052623),
    primary: Color(0xFF2DD4BF),
    secondary: Color(0xFF14B8A6),
    tertiary: Color(0xFF5EEAD4),
    onSurface: Color(0xFFDDF3EE),
    onPrimary: Color(0xFF052623),
    onSecondary: Color(0xFF052623),
  ),
  AppPalette(
    id: 'ember',
    label: 'Ember',
    brightness: Brightness.dark,
    bg: Color(0xFF240A0D),
    primary: Color(0xFFFF5A6E),
    secondary: Color(0xFFFFB86B),
    tertiary: Color(0xFFFF8A5C),
    onSurface: Color(0xFFFFECEE),
    onPrimary: Color(0xFF2B070C),
    onSecondary: Color(0xFF2B070C),
  ),
];

const List<AppPalette> kLightPalettes = [
  AppPalette(
    id: 'flow',
    label: 'Flow',
    brightness: Brightness.light,
    bg: Color(0xFFEDF3FA),
    primary: Color(0xFF004596),
    secondary: Color(0xFF0DBCE3),
    tertiary: Color(0xFF069EF9),
    onSurface: Color(0xFF101F33),
    onPrimary: Color(0xFFFFFFFF),
    onSecondary: Color(0xFF00324A),
  ),
  AppPalette(
    id: 'paper',
    label: 'Paper',
    brightness: Brightness.light,
    bg: Color(0xFFEDEAE1),
    primary: Color(0xFF004596),
    secondary: Color(0xFF0DBCE3),
    tertiary: Color(0xFF069EF9),
    onSurface: Color(0xFF1F2430),
    onPrimary: Color(0xFFFFFFFF),
    onSecondary: Color(0xFF00324A),
  ),
  AppPalette(
    id: 'atoll',
    label: 'Atoll',
    brightness: Brightness.light,
    bg: Color(0xFFE8F4F0),
    primary: Color(0xFF0E7168),
    secondary: Color(0xFF14A79A),
    tertiary: Color(0xFF0F9488),
    onSurface: Color(0xFF12332E),
    onPrimary: Color(0xFFFFFFFF),
    onSecondary: Color(0xFF05332D),
  ),
  AppPalette(
    id: 'poppy',
    label: 'Poppy',
    brightness: Brightness.light,
    bg: Color(0xFFFBEFEC),
    primary: Color(0xFFB3203A),
    secondary: Color(0xFFD64550),
    tertiary: Color(0xFFE2593F),
    onSurface: Color(0xFF331217),
    onPrimary: Color(0xFFFFFFFF),
    onSecondary: Color(0xFFFFFFFF),
  ),
];

AppPalette paletteById(String id, Brightness brightness) {
  final list = brightness == Brightness.dark ? kDarkPalettes : kLightPalettes;
  for (final p in list) {
    if (p.id == id) return p;
  }
  return list.first;
}

/// Builds the app [ThemeData] for a palette. Surfaces are forced to the
/// specified [AppPalette.bg] family (fromSeed alone cannot honor exact
/// backgrounds); the rest of the scheme is seeded from the palette primary so
/// containers harmonize, then surface roles are overridden.
ThemeData buildTheme(AppPalette p) {
  final seed = ColorScheme.fromSeed(seedColor: p.primary, brightness: p.brightness);
  Color container(double t) => Color.lerp(p.bg, p.isDark ? Colors.white : Colors.black, t)!;

  final scheme = seed.copyWith(
    primary: p.primary,
    onPrimary: p.onPrimary,
    primaryContainer: Color.lerp(p.primary, p.bg, 0.72),
    onPrimaryContainer: p.isDark ? Color.lerp(p.primary, Colors.white, 0.75) : p.onPrimary,
    secondary: p.secondary,
    onSecondary: p.onSecondary,
    secondaryContainer: Color.lerp(p.secondary, p.bg, 0.76),
    onSecondaryContainer: p.isDark ? Color.lerp(p.secondary, Colors.white, 0.75) : p.onSecondary,
    tertiary: p.tertiary,
    surface: p.bg,
    onSurface: p.onSurface,
    surfaceContainerLowest: p.bg,
    surfaceContainerLow: container(0.035),
    surfaceContainer: container(0.065),
    surfaceContainerHigh: container(0.10),
    surfaceContainerHighest: container(0.145),
    onSurfaceVariant: Color.lerp(p.onSurface, p.bg, 0.28),
    outline: Color.lerp(p.onSurface, p.bg, 0.55),
    outlineVariant: Color.lerp(p.onSurface, p.bg, 0.78),
  );

  final inputBorder = OutlineInputBorder(
    borderSide: BorderSide(color: scheme.outlineVariant),
    borderRadius: BorderRadius.circular(5),
  );

  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: p.bg,
    visualDensity: VisualDensity.standard,
    // App typeface (v1.7.0): Onest everywhere; the brand
    // title renders w600 (medium-bold) on Home, body defaults carry 400–500.
    // v1.10.0 (WS5): Vazirmatn is the global first fallback — Persian (and
    // any Arabic-script) glyphs, which Onest does not cover, render in
    // Vazirmatn while Latin text keeps Onest, in every locale.
    fontFamily: 'Onest',
    fontFamilyFallback: const ['Vazirmatn'],
    appBarTheme: AppBarTheme(
      centerTitle: false,
      elevation: 0,
      scrolledUnderElevation: 0,
      backgroundColor: p.bg,
      foregroundColor: scheme.onSurface,
    ),
    cardTheme: CardThemeData(
      color: scheme.surfaceContainer,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: scheme.surfaceContainerHigh,
      border: inputBorder,
      enabledBorder: inputBorder,
      focusedBorder: OutlineInputBorder(
        borderSide: BorderSide(color: scheme.primary, width: 1.6),
        borderRadius: BorderRadius.circular(5),
      ),
      contentPadding: const EdgeInsets.symmetric(vertical: 10, horizontal: 10),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: scheme.primary,
        foregroundColor: scheme.onPrimary,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: scheme.primary,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: scheme.primary,
        foregroundColor: scheme.onPrimary,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: scheme.primary,
        side: BorderSide(color: scheme.outlineVariant),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      // v1.7.0: the bottom navigation bar has NO
      // background of its own — it sits directly on the scaffold background
      // so the screen reads as one flush surface, icons (and labels) only.
      backgroundColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      shadowColor: Colors.transparent,
      overlayColor: WidgetStateProperty.all(Colors.transparent),
      indicatorColor: scheme.primary.withValues(alpha: 0.10),
      elevation: 0,
      height: 64,
    ),
    dividerTheme: DividerThemeData(color: scheme.outlineVariant, thickness: 1, space: 1),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: scheme.inverseSurface,
      contentTextStyle: TextStyle(color: scheme.onInverseSurface),
    ),
  );
}

/// Paint tokens for the Node Ring living mark, one mapping per app palette.
///
/// v1.8.0 ("simpler, one spectrum — like Flow"): every
/// palette is a SINGLE-HUE ladder now. Roles read as one machine everywhere:
///
///   rail (track)   — deep shade of the hue
///   rest           — mid shade: a connected, idle bead
///   hub / arm      — bright shade: the center + the flowing dashes
///   busy / accent  — brightest tint: a transferring bead, arcs, pings, scan
///   offGray        — PURE neutral gray (no hue tint), clearly cooler and
///                    flatter than any connected bead color, so a
///                    disconnected bead can never be mistaken for a live one
///                    (v1.7.0 defect: Abyss' hue-tinted off-gray sat too
///                    close to its rest teal).
///   freeBead       — v1.10.0: ink of the three FREE beads in the static
///                    brand glyph (the trio NOT at the end of a spoke). The
///                    launcher foregrounds pin the Flow value to #0DBCE3 in
///                    both brightnesses; the connected trio is painted with
///                    [hub] (defect: beads/spokes must read as
///                    one piece with the hub, launcher icon is the canon).
///
/// Flow palettes keep the Rev 07 tokens verbatim.
class RingPalette {
  const RingPalette({
    required this.rail,
    required this.hub,
    required this.offGray,
    required this.rest,
    required this.busy,
    required this.arm,
    required this.accent,
    required this.freeBead,
  });

  final Color rail;
  final Color hub;
  final Color offGray;
  final Color rest;
  final Color busy;
  final Color arm;
  final Color accent;

  /// Static brand glyph only: ink of the three beads NOT at spoke ends
  /// (launcher-pinned #0DBCE3 for the Flow family; brightest tint elsewhere).
  final Color freeBead;

  static const flowDark = RingPalette(
    rail: Color(0xFF004596),
    hub: Color(0xFF069EF9),
    offGray: Color(0xFF4E5D80),
    rest: Color(0xFF0DBCE3),
    busy: Color(0xFF069EF9),
    arm: Color(0xFF069EF9),
    accent: Color(0xFF0DBCE3),
    freeBead: Color(0xFF0DBCE3),
  );

  static const flowLight = RingPalette(
    rail: Color(0xFF004596),
    hub: Color(0xFF069EF9),
    offGray: Color(0xFF76829E),
    rest: Color(0xFF069EF9),
    busy: Color(0xFF0DBCE3),
    arm: Color(0xFF004596),
    accent: Color(0xFF004596),
    freeBead: Color(0xFF0DBCE3),
  );

  static const oledDark = RingPalette(
    rail: Color(0xFF0857B8),
    hub: Color(0xFF069EF9),
    offGray: Color(0xFF54617F),
    rest: Color(0xFF0DBCE3),
    busy: Color(0xFF069EF9),
    arm: Color(0xFF069EF9),
    accent: Color(0xFF0DBCE3),
    freeBead: Color(0xFF0DBCE3),
  );

  static const abyssDark = RingPalette(
    rail: Color(0xFF0B5F55), // deep teal track
    hub: Color(0xFF2DD4BF), // bright teal center + arms
    offGray: Color(0xFF6B7280), // pure neutral gray
    rest: Color(0xFF14B8A6), // mid teal: connected idle
    busy: Color(0xFF5EEAD4), // brightest tint: transferring bead
    arm: Color(0xFF2DD4BF),
    accent: Color(0xFF5EEAD4),
    freeBead: Color(0xFF5EEAD4),
  );

  static const emberDark = RingPalette(
    rail: Color(0xFF6E1F2A), // deep crimson track
    hub: Color(0xFFFF5A6E), // bright crimson center + arms
    offGray: Color(0xFF6B7280), // pure neutral gray
    rest: Color(0xFFE14B60), // mid crimson: connected idle
    busy: Color(0xFFFF7A8C), // brightest tint: transferring bead
    arm: Color(0xFFFF5A6E),
    accent: Color(0xFFFF8A9A),
    freeBead: Color(0xFFFF7A8C),
  );

  static const atollLight = RingPalette(
    rail: Color(0xFF0A574F), // deep teal track
    hub: Color(0xFF0FA294), // bright teal center + arms
    offGray: Color(0xFF8B959E), // pure neutral gray
    rest: Color(0xFF0E7168), // deep-mid teal: connected idle
    busy: Color(0xFF14B8A6), // brightest teal: transferring bead
    arm: Color(0xFF0A574F),
    accent: Color(0xFF0A574F),
    freeBead: Color(0xFF14B8A6),
  );

  static const poppyLight = RingPalette(
    rail: Color(0xFF8C1B2E), // deep crimson track
    hub: Color(0xFFC21E3C), // bright crimson center + arms
    offGray: Color(0xFF9AA0A8), // pure neutral gray
    rest: Color(0xFFA61E36), // mid crimson: connected idle
    busy: Color(0xFFD64550), // brightest crimson: transferring bead
    arm: Color(0xFF8C1B2E),
    accent: Color(0xFFB3203A),
    freeBead: Color(0xFFD64550),
  );

  static const paperLight = flowLight;
}

RingPalette ringPaletteFor(AppPalette p) => switch (p.id) {
      'flow' when p.isDark => RingPalette.flowDark,
      'flow' => RingPalette.flowLight,
      'oled' => RingPalette.oledDark,
      'abyss' => RingPalette.abyssDark,
      'ember' => RingPalette.emberDark,
      'paper' => RingPalette.paperLight,
      'atoll' => RingPalette.atollLight,
      'poppy' => RingPalette.poppyLight,
      _ => p.isDark ? RingPalette.flowDark : RingPalette.flowLight,
    };

/// Key-value store seam for appearance preferences. The app wires the
/// shared_preferences implementation; tests use an in-memory fake.
abstract class AppearanceStore {
  int? readInt(String key);
  String? readString(String key);
  Future<void> writeInt(String key, int value);
  Future<void> writeString(String key, String value);
}

/// Persisted appearance preferences (decision D23). Storage is namespaced
/// `appearance.*`.
class AppearanceController extends ChangeNotifier {
  AppearanceController(this._store) {
    final mode = _store.readInt(_kMode);
    _mode = mode != null && mode >= 0 && mode < ThemeModePref.values.length
        ? ThemeModePref.values[mode]
        : ThemeModePref.system;
    final dark = _store.readString(_kDark);
    _darkId = kDarkPalettes.any((p) => p.id == dark) ? dark! : 'flow';
    final light = _store.readString(_kLight);
    _lightId = kLightPalettes.any((p) => p.id == light) ? light! : 'flow';
    final launcher = _store.readString(_kLauncher);
    _launcherIcon = launcher == 'light' ? 'light' : 'dark';
    final dir = _store.readInt(_kLayoutDirection);
    _layoutDirection = dir != null &&
            dir >= 0 &&
            dir < LayoutDirectionPref.values.length
        ? LayoutDirectionPref.values[dir]
        : LayoutDirectionPref.system;
  }

  static const String _kMode = 'appearance.themeMode';
  static const String _kDark = 'appearance.colorDark';
  static const String _kLight = 'appearance.colorLight';
  static const String _kLauncher = 'appearance.launcherIcon';
  static const String _kLayoutDirection = 'appearance.layoutDirection';

  final AppearanceStore _store;

  ThemeModePref _mode = ThemeModePref.system;
  String _darkId = 'flow';
  String _lightId = 'flow';
  String _launcherIcon = 'dark';
  LayoutDirectionPref _layoutDirection = LayoutDirectionPref.system;

  ThemeModePref get mode => _mode;
  String get darkPaletteId => _darkId;
  String get lightPaletteId => _lightId;

  /// v1.10.0 (WS3): forced layout direction for the whole shell.
  LayoutDirectionPref get layoutDirection => _layoutDirection;

  /// Launcher finish preference ('dark' | 'light'); default dark (D24).
  /// The applied state lives in the Android component manager; this is only
  /// the remembered selection so the dropdown can show it.
  String get launcherIcon => _launcherIcon;

  AppPalette get darkPalette => paletteById(_darkId, Brightness.dark);
  AppPalette get lightPalette => paletteById(_lightId, Brightness.light);

  ThemeMode get materialThemeMode => switch (_mode) {
        ThemeModePref.system => ThemeMode.system,
        ThemeModePref.light => ThemeMode.light,
        ThemeModePref.dark => ThemeMode.dark,
      };

  Future<void> setMode(ThemeModePref value) async {
    if (value == _mode) return;
    _mode = value;
    await _persist(_kMode, value.index);
    notifyListeners();
  }

  Future<void> setDarkPalette(String id) async {
    if (id == _darkId || kDarkPalettes.every((p) => p.id != id)) return;
    _darkId = id;
    await _persist(_kDark, id);
    notifyListeners();
  }

  Future<void> setLightPalette(String id) async {
    if (id == _lightId || kLightPalettes.every((p) => p.id != id)) return;
    _lightId = id;
    await _persist(_kLight, id);
    notifyListeners();
  }

  Future<void> setLauncherIcon(String variant) async {
    final next = variant == 'light' ? 'light' : 'dark';
    if (next == _launcherIcon) return;
    _launcherIcon = next;
    await _store.writeString(_kLauncher, next);
    notifyListeners();
  }

  /// v1.10.0 (WS3): persist + broadcast the layout-direction pick.
  Future<void> setLayoutDirection(LayoutDirectionPref value) async {
    if (value == _layoutDirection) return;
    _layoutDirection = value;
    await _store.writeInt(_kLayoutDirection, value.index);
    notifyListeners();
  }

  Future<void> _persist(String key, Object value) async {
    if (value is int) {
      await _store.writeInt(key, value);
    } else if (value is String) {
      await _store.writeString(key, value);
    }
  }
}
