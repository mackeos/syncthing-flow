/// Node Ring — the living mark (painter + widget).
///
/// Drawing implements NODE RING spec Rev 07: paint order rail → arms → beads
/// → progress arcs → hub → scan ring → pings; arms run hub-center to
/// bead-center beneath both solids; manual dash walking (Flutter has no
/// dashed strokes); flat fills only, round caps, no gradients/shadows/glows.
/// paint() performs zero allocations beyond the canvases Flutter hands it.
library;

import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import 'ring_model.dart';
import 'theme.dart';

/// Canvas logical space is 100×100 (spec §2).
const double _kRingSpace = 100;

/// The living mark. Give it exactly one square extent via [size] or an
/// [AspectRatio] parent. Feed state through [model] (mute the previous
/// model's ticker by rebuilding with a new model).
class RingMark extends StatefulWidget {
  const RingMark({
    super.key,
    required this.model,
    required this.palette,
    this.size,
    this.animate = true,
  });

  final RingModel model;
  final RingPalette palette;

  /// Logical square size; when null the widget expands to available space.
  final double? size;

  /// Master animation switch (tests / reduced-motion preview).
  final bool animate;

  @override
  State<RingMark> createState() => _RingMarkState();
}

class _RingMarkState extends State<RingMark>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  Duration _last = Duration.zero;

  /// Repaint signal driving the CustomPaint layer. The ticker advances the
  /// model every frame and fires this; the render object repaints ONLY this
  /// layer (the painter forwards listeners to it), so the living mark runs at
  /// full frame rate regardless of how often the surrounding screen rebuilds.
  /// This fixes the v1.5.0 jank: repaints used to happen only when a parent
  /// (dashboard poll) rebuilt the subtree, so the mark visibly jumped at the
  /// poll cadence instead of animating continuously.
  final _RepaintSignal _repaint = _RepaintSignal();

  late RingMarkPainter _painter;

  @override
  void initState() {
    super.initState();
    _painter = _makePainter();
    _ticker = createTicker(_onTick);
    if (widget.animate) {
      _ticker.start();
    }
  }

  RingMarkPainter _makePainter() =>
      RingMarkPainter(model: widget.model, palette: widget.palette, repaint: _repaint);

  @override
  void didUpdateWidget(covariant RingMark oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.model != widget.model || oldWidget.palette != widget.palette) {
      _painter = _makePainter();
    }
    if (widget.animate != oldWidget.animate) {
      if (widget.animate && !_ticker.isActive) {
        _last = Duration.zero;
        _ticker.start();
      } else if (!widget.animate && _ticker.isActive) {
        _ticker.stop();
      }
    }
  }

  void _onTick(Duration elapsed) {
    final dt = _last == Duration.zero
        ? 0.0
        : (elapsed - _last).inMicroseconds / 1e6;
    _last = elapsed;
    widget.model.tick(dt);
    _repaint.fire();
  }

  @override
  void dispose() {
    _ticker.dispose();
    _repaint.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Reduced motion: freeze the clock, keep the current state visible
    // (spec §8: static state with colors intact, stopped stays stopped).
    final reduced = MediaQuery.disableAnimationsOf(context);
    if (reduced && _ticker.isActive) {
      _ticker.stop();
    }
    if (!reduced && widget.animate && !_ticker.isActive) {
      _last = Duration.zero;
      _ticker.start();
    }
    // RepaintBoundary: the mark repaints every frame; keep that churn off
    // the surrounding layer tree so it never invalidates the whole screen.
    final box = RepaintBoundary(
      child: CustomPaint(
        painter: _painter,
        size: Size.square(widget.size ?? double.infinity),
      ),
    );
    return widget.size == null ? AspectRatio(aspectRatio: 1, child: box) : box;
  }
}

/// Listenable the painter forwards repaint requests to. Public notify is
/// deliberate: the ticker (not the widget tree) drives this painter.
class _RepaintSignal extends ChangeNotifier {
  void fire() => notifyListeners();
}

class RingMarkPainter extends CustomPainter {
  RingMarkPainter({
    required this.model,
    required this.palette,
    super.repaint,
  });

  final RingModel model;
  final RingPalette palette;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.shortestSide <= 0) return;
    canvas.save();
    // v1.8.0: the mark reads ~29% larger. The GEOMETRY
    // grows 1.18x inside the same logical 100x100 canvas — painted extent
    // 47.8 < 50 units, so it can never overflow — and the widget box grows
    // 82% -> 90% of screen width (status_screen.dart). Scale about the
    // canvas CENTER so the hub stays exactly centered.
    const paintScale = 1.18;
    canvas.translate(size.width / 2, size.height / 2);
    canvas.scale(
      size.width / _kRingSpace * paintScale,
      size.height / _kRingSpace * paintScale,
    );
    canvas.translate(-_kRingSpace / 2, -_kRingSpace / 2);

    final c = const Offset(50, 50);
    final off = !model.engineOn;
    final hubInk = off ? palette.offGray : palette.hub;
    final railInk = off ? palette.offGray : palette.rail;

    // 1 — rail
    final railPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = RingGeom.railSw
      ..color = railInk;
    canvas.drawCircle(c, RingGeom.railR, railPaint);

    // 2 — arms (under hub and beads), manual dash walk (spec §8)
    final live = model.nodes.where((n) => !n.departing).toList();
    for (var i = 0; i < live.length; i++) {
      final node = live[i];
      if (node.armEase <= 0.01 || !node.connected) continue;
      final beadCenter =
          c + RingGeom.dirDeg(node.angle) * RingGeom.railR;
      final drawLen = RingGeom.railR * RingGeom.easeOutCubic(node.armEase);
      final origin = node.status == RingNodeStatus.up ? c : beadCenter;
      final direction = (node.status == RingNodeStatus.up
              ? RingGeom.dirDeg(node.angle)
              : -RingGeom.dirDeg(node.angle))
          .normalized;
      final paint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = RingGeom.armSw
        ..strokeCap = StrokeCap.round
        ..color = palette.arm.withValues(alpha: 0.95 * node.armEase);
      _drawDashes(canvas, origin, direction, drawLen, node.dashPhase, paint);
    }

    // 3 — beads (+ 4 — progress arcs under the same pass order: arcs after beads)
    for (var i = 0; i < live.length; i++) {
      final node = live[i];
      if (node.presence <= 0) continue;
      final center = c + RingGeom.dirDeg(node.angle) * RingGeom.railR;

      final baseR = node.radius;
      double scale = node.presence;
      if (node.connected && !off) {
        // 6.1 breath
        scale *= 1 + 0.07 * math.sin(1.8 * model.t - 1.15 * i);
      }
      // 6.2 transfer swell
      scale *= 1 + 0.12 * node.armEase;
      final r = baseR * scale;
      if (r <= 0) continue;

      final ink = switch (node.status) {
        RingNodeStatus.off => palette.offGray,
        RingNodeStatus.idle => palette.rest,
        RingNodeStatus.up || RingNodeStatus.down => palette.busy,
      };
      final beadPaint = Paint()
        ..style = PaintingStyle.fill
        ..color = off ? palette.offGray : ink;
      canvas.drawCircle(center, r, beadPaint);

      // 4 — progress arc (6.6, v1.8.0 semantics): a REAL progress
      // arc — sweep is the SMOOTHED displayProgress (poll leaps are eased
      // into a continuous fill by the model). The arc RIDES the breath:
      // its radius follows the bead's animated radius [r] plus a constant
      // gap, so the space between arc and bead never closes no matter how
      // the bead breathes or swells (v1.8.0), and the
      // arc visibly breathes WITH the bead. Round caps. A saturated
      // (full-circle) value draws NOTHING: that meaningless full ring around
      // a bead is exactly the defect this rule prevents. Zero or unknown
      // progress also draws nothing — dashes carry the motion until an
      // honest number exists.
      if (node.busy &&
          node.armEase > 0.01 &&
          node.displayProgress > 0.0005) {
        final sweep = node.displayProgress.clamp(0.0, 1.0);
        if (sweep < 0.9995) {
          final arcPaint = Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = RingGeom.arcSw
            ..strokeCap = StrokeCap.round
            ..color = palette.accent.withValues(alpha: 0.9 * node.armEase);
          canvas.drawArc(
            Rect.fromCircle(center: center, radius: r + RingGeom.arcGap),
            -math.pi / 2,
            2 * math.pi * sweep,
            false,
            arcPaint,
          );
        }
      }
    }

    // 5 — hub
    final hubR = model.hubRadius;
    canvas.drawCircle(
        c, hubR, Paint()..style = PaintingStyle.fill..color = hubInk);

    // 6 — scan ring (6.7)
    if (model.scanOpacity > 0.01 && model.scanProgress != null) {
      final scanPaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = RingGeom.scanSw
        ..strokeCap = StrokeCap.round
        ..color =
            palette.accent.withValues(alpha: 0.95 * model.scanOpacity);
      canvas.drawArc(
        Rect.fromCircle(center: c, radius: RingGeom.scanR),
        -math.pi / 2,
        2 * math.pi * model.scanProgress!.clamp(0.0, 1.0),
        false,
        scanPaint,
      );
    }

    // 7 — pings (6.8)
    for (final ping in model.pings) {
      final k = ((model.t - ping.t0) /
              (ping.atBeadIndex == null ? 0.7 : 0.65))
          .clamp(0.0, 1.0);
      if (ping.atBeadIndex == null) {
        // Hub ping on scan completion.
        final rr = ui.lerpDouble(9, 29, k)!;
        final paint = Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.8
          ..color = palette.accent.withValues(alpha: 0.4 * (1 - k));
        canvas.drawCircle(c, rr, paint);
      } else {
        final idx = ping.atBeadIndex!;
        if (idx >= live.length) continue;
        final node = live[idx];
        final center = c + RingGeom.dirDeg(node.angle) * RingGeom.railR;
        final rr = ui.lerpDouble(node.radius, node.radius + 20, k)!;
        final paint = Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5
          ..color = palette.accent
              .withValues(alpha: 0.5 * math.pow(1 - k, 1.4).toDouble());
        canvas.drawCircle(center, rr, paint);
      }
    }

    canvas.restore();
  }

  /// Manual dashed stroke: walk s from the flow-origin, drawing [dashSeg]-long
  /// segments and skipping [dashGap], phase offset from [phase].
  ///
  /// v1.8.0 direction fix (defect: upload/download flows were visually
  /// INVERTED): anchoring the walk at s = -phase translates the whole dash
  /// train OPPOSITE [direction] as [phase] grows. Anchoring at
  /// (phase mod period) - period instead translates it ALONG [direction]
  /// (the extra period keeps the origin covered on every frame; the wrap at
  /// one period is invisible because dashes repeat every period). With the
  /// RingBinding status mapping this finally renders upload hub → bead and
  /// download bead → hub as intended.
  void _drawDashes(Canvas canvas, Offset origin, Offset direction,
      double length, double phase, Paint paint) {
    // v1.8.1: the anchor formula lives in RingGeom.dashWalkStart so the
    // flow direction is unit-pinned (plan item 8). Behavior is
    // identical to the v1.8.0 inline expression.
    var s = RingGeom.dashWalkStart(phase); // flow origin offset
    while (s < length) {
      final segStart = math.max(0.0, s);
      final segEnd = math.min(s + RingGeom.dashSeg, length);
      if (segEnd > segStart) {
        canvas.drawLine(
          origin + direction * segStart,
          origin + direction * segEnd,
          paint,
        );
      }
      s += RingGeom.dashPeriod;
    }
  }

  @override
  bool shouldRepaint(covariant RingMarkPainter oldDelegate) => true;
}

extension on Offset {
  Offset get normalized {
    final len = distance;
    return len == 0 ? Offset.zero : this / len;
  }
}
