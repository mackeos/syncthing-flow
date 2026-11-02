// Brand-glyph drift-pin test (v1.10.0).
//
// The Node Ring brand glyph exists as THREE hand-maintained geometry copies:
//   1. android/app/src/main/res/drawable/ic_launcher_foreground_dark.xml
//   2. android/app/src/main/res/drawable/ic_launcher_foreground_light.xml
//   3. lib/ui/brand_mark.dart (BrandMarkPainter)
// plus the monochrome notification silhouette:
//   4. android/app/src/main/res/drawable/ic_stat_livingmark.xml
//
// v1.9.0 shipped a real drift: the Dart painter and the notification icon
// drew spokes at 0/120/240 deg while the launcher (the canon)
// draws 60/120/240 deg — and the painter colored ALL six beads with
// one ink while the launcher colors the spoke-end trio with the hub ink.
// These tests pin every copy to the launcher so the surfaces cannot drift
// apart again (proposal WS1a/WS1d).
//
// Angle convention: compass — 0 deg = 12 o'clock, positive clockwise.
library;

import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:syncthing_flow/ui/brand_mark.dart';
import 'package:syncthing_flow/ui/ring_model.dart';
import 'package:syncthing_flow/ui/theme.dart';

const _fgDark = 'android/app/src/main/res/drawable/ic_launcher_foreground_dark.xml';
const _fgLight = 'android/app/src/main/res/drawable/ic_launcher_foreground_light.xml';
const _stat = 'android/app/src/main/res/drawable/ic_stat_livingmark.xml';

/// Spoke angles pinned by the launcher icon.
const _canonicalSpokeAngles = [60.0, 120.0, 240.0];

Offset _dirDeg(double deg) {
  final r = deg * math.pi / 180;
  return Offset(math.sin(r), -math.cos(r));
}

class _XmlBits {
  _XmlBits(this.source);
  final String source;

  /// First `android:pathData="..."` (or attr on any element) matches.
  List<String> attrs(String name) {
    final re = RegExp('android:$name="([^"]*)"');
    return re.allMatches(source).map((m) => m.group(1)!).toList();
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('launcher foreground XMLs (the canon)', () {
    for (final entry in {
      _fgDark: const _LauncherExpectations(
        spokeInk: 0xFF069EF9,
        hubInk: 0xFF069EF9,
        connectedBeadInk: 0xFF069EF9,
        freeBeadInk: 0xFF0DBCE3,
        railInk: 0xFF004596,
      ),
      _fgLight: const _LauncherExpectations(
        spokeInk: 0xFF004596,
        hubInk: 0xFF069EF9,
        connectedBeadInk: 0xFF069EF9,
        freeBeadInk: 0xFF0DBCE3,
        railInk: 0xFF004596,
      ),
    }.entries) {
      test('${entry.key} spokes sit at 60/120/240 deg', () {
        final xml = _XmlBits(File(entry.key).readAsStringSync());
        // The spoke path is the stroked path from the hub center.
        final stroked = xml
            .attrs('pathData')
            .where((d) => d.contains('M 50,50 L'))
            .toList();
        expect(stroked, hasLength(1), reason: 'one spoke path expected');
        final ends = stroked.first
            .split('M')
            .skip(1)
            .map((seg) {
              final re = RegExp(r'L\s*(-?[\d.]+),(-?[\d.]+)');
              final m = re.firstMatch(seg)!;
              return Offset(double.parse(m.group(1)!), double.parse(m.group(2)!));
            })
            .toList();
        expect(ends, hasLength(3));
        for (final angle in _canonicalSpokeAngles) {
          final expected = const Offset(50, 50) +
              _dirDeg(angle) * RingGeom.railR; // 100x100 viewport, hub center (50,50)
          final hit = ends.any((p) =>
              (p.dx - expected.dx).abs() < 0.01 &&
              (p.dy - expected.dy).abs() < 0.01);
          expect(hit, isTrue,
              reason: 'launcher has no spoke end at $angle deg '
                  '(expected ~${expected.dx.toStringAsFixed(2)},${expected.dy.toStringAsFixed(2)})');
        }
      });

      test('${entry.key} bead inks follow the two-tone rule', () {
        final xml = _XmlBits(File(entry.key).readAsStringSync());
        // Bead paths: filled circles "M x,y a r,r ..." — M point is (cx-r, cy).
        final beadRe = RegExp(
            r'android:pathData="M (-?[\d.]+),(-?[\d.]+) a ([\d.]+),([\d.]+)[^"]*"[^>]*android:fillColor="#([0-9A-Fa-f]{6})"');
        final beads = <Offset, int>{};
        final hubFill = <int>[];
        for (final m in beadRe.allMatches(xml.source)) {
          final r = double.parse(m.group(3)!);
          final cx = double.parse(m.group(1)!) + r;
          final cy = double.parse(m.group(2)!);
          final ink = 0xFF000000 | int.parse(m.group(5)!, radix: 16);
          if ((r - 6.5).abs() < 0.01) {
            // The six rail beads (beadRMax); the hub circle (r 8) is checked
            // separately below.
            beads[Offset(cx, cy)] = ink;
          } else {
            hubFill.add(ink);
          }
        }
        expect(beads, hasLength(6), reason: 'six beads expected');
        expect(hubFill, everyElement(entry.value.hubInk),
            reason: 'the hub circle (r 8) carries the hub ink');
        final hub = const Offset(50, 50);
        for (final angle in _canonicalSpokeAngles) {
          final pos = hub + _dirDeg(angle) * RingGeom.railR;
          final ink = beads.entries
              .firstWhere((e) =>
                  (e.key.dx - pos.dx).abs() < 0.01 &&
                  (e.key.dy - pos.dy).abs() < 0.01)
              .value;
          expect(ink, entry.value.connectedBeadInk,
              reason: 'bead at spoke end ($angle deg) must share the hub ink');
        }
        for (final angle in [0.0, 180.0, 300.0]) {
          final pos = hub + _dirDeg(angle) * RingGeom.railR;
          final ink = beads.entries
              .firstWhere((e) =>
                  (e.key.dx - pos.dx).abs() < 0.01 &&
                  (e.key.dy - pos.dy).abs() < 0.01)
              .value;
          expect(ink, entry.value.freeBeadInk,
              reason: 'free bead ($angle deg) must use the free-bead ink');
        }
      });

      test('${entry.key} hub/rail/spoke inks', () {
        final xml = _XmlBits(File(entry.key).readAsStringSync());
        String hex6(int argb) =>
            '#${(argb & 0xFFFFFF).toRadixString(16).toUpperCase().padLeft(6, '0')}';
        final fills = xml.attrs('fillColor').map((s) => s.toUpperCase()).toList();
        expect(fills, contains(hex6(entry.value.hubInk)),
            reason: 'hub fill (and connected beads) use the hub ink');
        final strokes = xml.attrs('strokeColor').map((s) => s.toUpperCase()).toList();
        expect(strokes, contains(hex6(entry.value.spokeInk)));
        expect(strokes, contains(hex6(entry.value.railInk)));
      });
    }
  });

  group('notification icon (ic_stat_livingmark.xml)', () {
    test('spokes sit at 60/120/240 deg on the 24x24 canvas', () {
      final xml = _XmlBits(File(_stat).readAsStringSync());
      final spokePath = xml
          .attrs('pathData')
          .singleWhere((d) => d.contains('M 12,12 L'));
      final ends = spokePath
          .split('M')
          .skip(1)
          .map((seg) {
            final m = RegExp(r'L\s*(-?[\d.]+),(-?[\d.]+)').firstMatch(seg)!;
            return Offset(double.parse(m.group(1)!), double.parse(m.group(2)!));
          })
          .toList();
      expect(ends, hasLength(3));
      for (final angle in _canonicalSpokeAngles) {
        final expected = const Offset(12, 12) + _dirDeg(angle) * 8.0;
        expect(
          ends.any((p) =>
              (p.dx - expected.dx).abs() < 0.01 &&
              (p.dy - expected.dy).abs() < 0.01),
          isTrue,
          reason: 'notification icon spoke missing at $angle deg '
              '(expected ~${expected.dx.toStringAsFixed(2)},${expected.dy.toStringAsFixed(2)})',
        );
      }
    });
  });

  group('BrandMarkPainter (Dart brand glyph)', () {
    test('spoke angles are the launcher angles', () {
      expect(BrandMarkPainter.spokeAngles, _canonicalSpokeAngles);
    });

    test('bead membership: spoke ends connected, quarters free', () {
      for (final angle in [60.0, 120.0, 240.0, 420.0, -120.0]) {
        expect(BrandMarkPainter.beadIsConnected(angle), isTrue,
            reason: '$angle deg normalizes onto a spoke end');
      }
      for (final angle in [0.0, 180.0, 300.0, 360.0, -60.0]) {
        expect(BrandMarkPainter.beadIsConnected(angle), isFalse,
            reason: '$angle deg is a free bead position');
      }
    });

    test('bead ink: hub at spoke ends, freeBead elsewhere', () {
      for (final p in [
        RingPalette.flowDark,
        RingPalette.flowLight,
        RingPalette.oledDark,
        RingPalette.abyssDark,
        RingPalette.emberDark,
        RingPalette.atollLight,
        RingPalette.poppyLight,
      ]) {
        for (final angle in [60.0, 120.0, 240.0]) {
          expect(BrandMarkPainter.beadInk(p, angle), p.hub,
              reason: '$p: connected bead must share hub ink');
        }
        for (final angle in [0.0, 180.0, 300.0]) {
          expect(BrandMarkPainter.beadInk(p, angle), p.freeBead,
              reason: '$p: free bead must use the freeBead ink');
        }
      }
    });

    test('Flow family freeBead is launcher-pinned #0DBCE3', () {
      expect(RingPalette.flowDark.freeBead, const Color(0xFF0DBCE3));
      expect(RingPalette.flowLight.freeBead, const Color(0xFF0DBCE3));
      expect(RingPalette.oledDark.freeBead, const Color(0xFF0DBCE3));
    });

    test('painter arm/rail inks match the launcher tokens', () {
      // Dark launcher: spokes #069EF9 = flowDark.arm; light: #004596 = flowLight.arm.
      // These pin the RingPalette.arm VALUES (living-mark tokens) — the
      // launcher XMLs keep their canon spoke inks.
      expect(RingPalette.flowDark.arm, const Color(0xFF069EF9));
      expect(RingPalette.flowLight.arm, const Color(0xFF004596));
      expect(RingPalette.flowDark.rail, const Color(0xFF004596));
      expect(RingPalette.flowLight.rail, const Color(0xFF004596));
    });

    test('static glyph arms share the hub ink in every palette (v1.12.0)', () {
      // Defect (v1.12.0): in light themes the glyph arms used
      // the rail tint and visually detached from the hub + connected bead
      // trio. The static BrandMark now paints arms with the HUB ink in all
      // palettes (the living mark keeps RingPalette.arm; launcher XMLs keep
      // their canon spoke inks — the static glyph deliberately diverges).
      for (final p in [
        RingPalette.flowDark,
        RingPalette.flowLight,
        RingPalette.oledDark,
        RingPalette.abyssDark,
        RingPalette.emberDark,
        RingPalette.atollLight,
        RingPalette.poppyLight,
        RingPalette.paperLight,
      ]) {
        expect(BrandMarkPainter.armInk(p), p.hub,
            reason: '$p: static glyph arms must read as one piece with the hub');
      }
    });

    test('brand geometry equals the living-mark geometry', () {
      // Same canvas tokens (doc contract): rail 30, hub 8, bead 6.5.
      expect(RingGeom.railR, 30);
      expect(RingGeom.hubR, 8);
      expect(RingGeom.beadRMax, 6.5);
    });
  });
}

class _LauncherExpectations {
  const _LauncherExpectations({
    required this.spokeInk,
    required this.hubInk,
    required this.connectedBeadInk,
    required this.freeBeadInk,
    required this.railInk,
  });

  final int spokeInk;
  final int hubInk;
  final int connectedBeadInk;
  final int freeBeadInk;
  final int railInk;
}
