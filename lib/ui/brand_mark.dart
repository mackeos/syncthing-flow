/// Static brand rendering of the Node Ring (v1.10.0).
///
/// Same geometry as the living mark (RingGeom: railR 30 / hubR 8 / beadR 6.5
/// on a 100×100 canvas, six beads at 60° intervals, three spokes at
/// 60/120/240° — the launcher-foreground silhouette) with the launcher's
/// two-tone bead rule:
///
///   * the three beads at spoke ends ("connected trio") share the HUB ink,
///     so hub, spokes and their beads read as one connected piece
///     (v1.10.0 defect: the connected spokes/beads must share the hub's
///     color, matching the launcher icon);
///   * the three free beads between the spokes use [RingPalette.freeBead]
///     (launcher-pinned #0DBCE3 for the Flow family).
///
/// Spoke angles: the launcher foreground XML (ic_launcher_foreground_*.xml)
/// is the GEOMETRY canon — its spoke endpoints decode to 60/120/240° on the
/// compass convention (0° = 12 o'clock, clockwise). v1.9.0 and earlier painted
/// 0/120/240° (the notification-icon silhouette); fixed in v1.10.0 and
/// pinned by test/brand_glyph_pin_test.dart against BOTH android XMLs so the
/// three hand-maintained geometry copies can never drift apart again.
///
/// Arm ink (v1.12.0 defect): the glyph's three arms paint with
/// the HUB ink ([armInk]) in every palette, so hub, arms and the connected
/// bead trio read as one connected piece in light themes too — the light
/// palettes previously carried `arm = rail` (a deep tint that visually
/// detached the arms from the hub they connect). Deliberately scoped to THIS
/// static glyph only: the living mark keeps `RingPalette.arm` (its arms are
/// animated traffic dashes), and the launcher XMLs keep their canon inks.
///
/// Deliberately NOT the animated widget: this is the calm, static identity
/// used for the About hero and for signing empty states.
library;

import 'package:flutter/material.dart';

import 'ring_model.dart';
import 'theme.dart';

class BrandMark extends StatelessWidget {
  const BrandMark({
    super.key,
    required this.palette,
    this.size = 120,
    this.opacity = 1.0,
  });

  final RingPalette palette;
  final double size;

  /// 1.0 for the About hero; ~0.08 for background watermarks.
  final double opacity;

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: opacity,
      child: SizedBox(
        width: size,
        height: size,
        child: CustomPaint(painter: BrandMarkPainter(palette: palette)),
      ),
    );
  }
}

class BrandMarkPainter extends CustomPainter {
  BrandMarkPainter({required this.palette});

  final RingPalette palette;

  /// Spoke angles in degrees, compass convention (0° = 12 o'clock,
  /// clockwise). MUST stay in sync with the launcher foreground XMLs —
  /// test/brand_glyph_pin_test.dart enforces it.
  static const List<double> spokeAngles = [60.0, 120.0, 240.0];

  /// True when the bead at [angleDeg] (any real angle, normalized mod 360)
  /// sits at the end of a spoke and therefore takes the HUB ink; the other
  /// three positions take [RingPalette.freeBead].
  static bool beadIsConnected(double angleDeg) {
    final a = ((angleDeg % 360) + 360) % 360;
    return spokeAngles.any((s) => (s - a).abs() < 0.001);
  }

  /// Ink for the bead at [angleDeg] — the painter's single color decision,
  /// exposed for the drift-pin test.
  static Color beadInk(RingPalette palette, double angleDeg) =>
      beadIsConnected(angleDeg) ? palette.hub : palette.freeBead;

  /// Ink of the three arms. v1.12.0 defect: always the HUB
  /// ink so the static glyph reads as one connected piece in every palette —
  /// light palettes previously painted arms with the rail tint, detaching
  /// them from the hub and the connected bead trio. Exposed for the
  /// drift-pin test. The living mark (ring_mark.dart) keeps its own
  /// [RingPalette.arm]; the launcher XMLs keep their canon inks.
  static Color armInk(RingPalette palette) => palette.hub;

  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.shortestSide / 100;
    canvas.scale(scale);
    final c = const Offset(50, 50);

    final rail = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = RingGeom.railSw
      ..strokeCap = StrokeCap.round
      ..color = palette.rail;
    canvas.drawCircle(c, RingGeom.railR, rail);

    final connectedBead = Paint()..color = palette.hub;
    final freeBead = Paint()..color = palette.freeBead;
    for (var i = 0; i < 6; i++) {
      final angle = i * 60.0;
      final pos = c + RingGeom.dirDeg(angle) * RingGeom.railR;
      canvas.drawCircle(
          pos, RingGeom.beadRMax, beadIsConnected(angle) ? connectedBead : freeBead);
    }

    final arm = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = RingGeom.armSw
      ..strokeCap = StrokeCap.round
      ..color = armInk(palette);
    for (final angle in spokeAngles) {
      final end = c + RingGeom.dirDeg(angle) * RingGeom.railR;
      canvas.drawLine(c, end, arm);
    }

    canvas.drawCircle(c, RingGeom.hubR, Paint()..color = palette.hub);
  }

  @override
  bool shouldRepaint(BrandMarkPainter oldDelegate) =>
      oldDelegate.palette != palette;
}
