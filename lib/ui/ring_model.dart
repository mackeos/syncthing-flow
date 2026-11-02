/// Node Ring — data model, motion integration and membership (pure Dart).
///
/// Implements the NODE RING specification Rev 07 (sections 5.2–6.10)
/// plus the FILTERED overflow mode (decision D25). No Flutter
/// imports: this file is exhaustively unit-testable. Drawing lives in
/// ring_mark.dart (RingMarkPainter / RingMark widget).
///
/// Angle convention: 0 deg = 12 o'clock (top), positive = clockwise.
library;

import 'dart:math' as math;
import 'dart:ui' show Offset;

class RingGeom {
  static const double railR = 30, railSw = 6, hubR = 8;
  static const double beadRMax = 6.5, armSw = 2;
  static const double arcGap = 1.7, arcSw = 2.0;
  static const double scanR = 10.8, scanSw = 1.8;
  static const double dashSeg = 2.2, dashGap = 3.4;
  static const double dashPeriod = 5.6, dashSpeed = 8;
  static const int maxBeads = 8;

  /// Bead radius by census N (spec section 3).
  static double beadR(int n) => n < 2
      ? beadRMax
      : math.min(
          beadRMax, math.max(4.6, 2 * railR * math.sin(math.pi / n) * 0.22));

  /// Top-based clockwise direction as a unit vector.
  static Offset dirDeg(double a) {
    final r = a * math.pi / 180;
    return Offset(math.sin(r), -math.cos(r));
  }

  static double easeOutCubic(double t) => 1 - math.pow(1 - t, 3).toDouble();

  /// Start offset s (units along the arm) of the manual dash walk for a
  /// given [phase] — the v1.8.0 direction fix, extracted in v1.8.1 so the
  /// flow direction is unit-pinned (plan item 8: a test that pins the
  /// visual flow direction).
  ///
  /// The painter walks segments at s, s + dashPeriod, s + 2·dashPeriod, …
  /// along the arm's flow vector. Because d(start)/d(phase) = +1, growing
  /// [phase] translates the whole train ALONG the flow direction: an 'up'
  /// arm (origin at the hub, vector outward) crawls hub → bead, a 'down'
  /// arm crawls bead → hub. The pre-v1.8.0 anchor (−phase) had d/d(phase)
  /// = −1 and visually swapped both directions. The extra −dashPeriod
  /// keeps the origin (s = 0) covered on every frame; the wrap at one
  /// period is invisible because dashes repeat every dashPeriod.
  static double dashWalkStart(double phase) =>
      (phase % dashPeriod) - dashPeriod;

  /// Shortest signed delta between two angles in degrees (−180..180].
  static double shortestDelta(double from, double to) {
    var d = (to - from) % 360;
    if (d > 180) d -= 360;
    if (d <= -180) d += 360;
    return d;
  }
}

enum RingNodeStatus { off, idle, up, down }

/// One registry entry riding the rail.
class RingNode {
  RingNode({
    required this.id,
    required this.angle,
    required this.targetAngle,
    this.status = RingNodeStatus.off,
    this.progress = 0,
  });

  final Object id;

  /// Degrees, top-based clockwise; eased toward [targetAngle] (6.9).
  double angle;
  double targetAngle;

  RingNodeStatus status;

  /// 0..1 while up / down.
  double progress;

  /// Eased mirror of [progress] that the painter draws (v1.8.0): poll
  /// snapshots deliver progress in ~3 s leaps, and painting the raw value
  /// made the arc jump between polls. [RingModel.tick] walks this toward
  /// [progress] every frame so the arc FILLS smoothly; backward moves and
  /// completion (>= 0.9995) snap so a finished transfer never lingers and a
  /// restarted cycle never crawls backwards.
  double displayProgress = 0;

  /// Eased toward RingGeom.beadR(N) (6.9).
  double radius = 0;

  /// 0..1 — arm draw-in & busy crossfade (6.4).
  double armEase = 0;

  /// Wraps mod dashPeriod (6.5).
  double dashPhase = 0;

  /// Spawn / despawn envelope 0..1 (6.10); 1 = fully present.
  double presence = 0;

  /// Set when the node must leave; the model despawns then removes it.
  bool departing = false;

  bool get connected => status != RingNodeStatus.off;
  bool get busy => status == RingNodeStatus.up || status == RingNodeStatus.down;
}

/// A completion ping (6.8): expanding stroke ring.
class RingPing {
  RingPing.bead(this.atBeadIndex, this.t0);
  RingPing.hub(this.t0) : atBeadIndex = null;

  final int? atBeadIndex;
  final double t0;
}

class RingModel {
  RingModel({this.maxBeads = RingGeom.maxBeads});

  /// Slot cap (spec: 8). Overridable for tests.
  final int maxBeads;

  bool engineOn = false;

  /// null = not scanning; 0..1 fills the hub ring (spec 5.4).
  double? scanProgress;

  /// The visible ring, in slot order (positions follow this order, 6.9).
  final List<RingNode> nodes = [];

  /// The single clock, seconds.
  double t = 0;

  final List<RingPing> pings = [];

  double _hubPresence = 0; // 6.3
  double _scanOpacity = 0; // 6.7
  double? _lastScanProgress;

  double get hubPresence => _hubPresence;
  double get scanOpacity => _scanOpacity;

  double get hubRadius {
    if (!engineOn) return RingGeom.hubR;
    return RingGeom.hubR *
        (1 +
            0.06 * math.sin(1.6 * t) +
            _hubPresence * (0.06 + 0.03 * math.sin(5.5 * t)));
  }

  // ---------------------------------------------------------------------------
  // Registry / membership (D25)
  // ---------------------------------------------------------------------------

  /// Pure membership rule (D25): census ≤ maxBeads shows everyone; above the
  /// cap, slots are allocated in priority order — transferring devices first,
  /// then connected idle, then disconnected — registry order within a tier.
  /// Called ONLY on membership triggers (add/remove/connect/disconnect/
  /// omitted-starts-transfer); traffic alone never reshuffles the ring.
  static List<T> resolveVisible<T>(List<T> registry, int max,
      {required bool Function(T) transferring,
      required bool Function(T) connected}) {
    if (registry.length <= max) return List.of(registry);
    final ranked = List.of(registry)
      ..sort((a, b) {
        int tier(bool tr, bool co) => tr ? 2 : (co ? 1 : 0);
        final d = tier(transferring(b), connected(b))
            .compareTo(tier(transferring(a), connected(a)));
        if (d != 0) return d;
        return registry.indexOf(a).compareTo(registry.indexOf(b));
      });
    return ranked.take(max).toList();
  }

  /// Reconciles the visible ring with the desired member set, in order.
  /// Appearances spawn in (6.10); removals despawn out before dropping.
  void syncRegistry(List<Object> visibleIds,
      {Map<Object, RingNodeStatus> statuses = const {},
      Map<Object, double> progresses = const {}}) {
    final byId = {for (final n in nodes) n.id: n};
    final next = <RingNode>[];
    // Members: reuse existing nodes in slot order; spawn brand-new ones.
    for (final id in visibleIds) {
      final existing = byId[id];
      if (existing != null) {
        existing.departing = false;
        next.add(existing);
      } else {
        next.add(RingNode(
          id: id,
          angle: 0,
          targetAngle: 0,
          status: statuses[id] ?? RingNodeStatus.off,
          progress: (progresses[id] ?? 0).clamp(0.0, 1.0),
        ));
      }
    }
    for (final n in nodes) {
      if (!visibleIds.contains(n.id)) {
        n.departing = true;
        // Departing nodes stay appended so their despawn plays out.
        if (!next.contains(n)) next.add(n);
      }
    }
    nodes
      ..clear()
      ..addAll(next);
    _retarget(statuses, progresses);
  }

  void _retarget(Map<Object, RingNodeStatus> statuses,
      Map<Object, double> progresses) {
    final live = nodes.where((n) => !n.departing).toList();
    final n = live.length;
    for (var i = 0; i < live.length; i++) {
      final node = live[i];
      node.targetAngle = i * 360 / (n == 0 ? 1 : n);
      final status = statuses[node.id];
      if (status != null) {
        if (node.status != RingNodeStatus.off &&
            node.status != status &&
            node.busy &&
            !status.busyStatus) {
          // Transfer completion: one ping (6.8).
          pings.add(RingPing.bead(i, t));
        }
        node.status = status;
      }
      final progress = progresses[node.id];
      if (progress != null) node.progress = progress.clamp(0.0, 1.0);
      if (node.radius == 0) node.radius = RingGeom.beadR(n);
    }
  }

  /// Convenience: full reconcile from the registry snapshot.
  void updateFrom({
    required bool engineOn,
    required List<Object> visibleIds,
    Map<Object, RingNodeStatus> statuses = const {},
    Map<Object, double> progresses = const {},
    double? scanProgress,
  }) {
    this.engineOn = engineOn;
    this.scanProgress = scanProgress;
    syncRegistry(visibleIds, statuses: statuses, progresses: progresses);
  }

  // ---------------------------------------------------------------------------
  // Clock
  // ---------------------------------------------------------------------------

  /// Advances the single clock. [dt] clamped to at most 0.05 s (spec §8).
  void tick(double dt) {
    t += dt.clamp(0.0, 0.05);
    final step = dt.clamp(0.0, 0.05);

    final live = nodes.where((n) => !n.departing).toList();
    final census = math.max(1, live.length);

    for (final node in nodes) {
      // 6.9 re-flow
      final delta = RingGeom.shortestDelta(node.angle, node.targetAngle);
      node.angle += delta * math.min(1, step * 3.4);
      final targetRadius =
          node.departing ? 0.0 : RingGeom.beadR(math.max(1, live.length));
      node.radius += (targetRadius - node.radius) * math.min(1, step * 4);

      // 6.4 arm ease
      final armTarget = (node.busy && engineOn && !node.departing) ? 1.0 : 0.0;
      node.armEase +=
          (armTarget - node.armEase) * math.min(1, step * 3.2);

      // 6.5 dash flow — constant 8 units/s, never modulated.
      if (node.busy && engineOn) {
        node.dashPhase =
            (node.dashPhase + RingGeom.dashSpeed * step) % RingGeom.dashPeriod;
      }

      // v1.8.0 smooth arc fill: ease displayProgress toward progress.
      // Forward = exponential ease (rate 3 -> ~95% in ~1 s, calm). Backward
      // or completion = snap (no backwards crawl, no lingering near-full
      // ring after the transfer ended).
      final target = node.progress;
      if (target <= node.displayProgress || target >= 0.9995) {
        node.displayProgress = target;
      } else {
        node.displayProgress +=
            (target - node.displayProgress) * math.min(1, step * 3.0);
      }

      // 6.10 spawn / despawn envelope
      final presenceTarget = node.departing ? 0.0 : 1.0;
      if (node.presence < presenceTarget) {
        final raw = (node.presence + step / 0.42).clamp(0.0, 1.0);
        node.presence = RingGeom.easeOutCubic(raw);
      } else if (node.presence > presenceTarget) {
        node.presence = (node.presence - step / 0.28).clamp(0.0, 1.0);
      }
    }

    // Remove fully-despawned nodes.
    nodes.removeWhere((n) => n.departing && n.presence <= 0);

    // 6.3 hub presence
    final anyBusy = engineOn && live.any((n) => n.busy);
    final presenceTarget = anyBusy ? 1.0 : 0.0;
    _hubPresence +=
        (presenceTarget - _hubPresence) * math.min(1, step * 3);

    // 6.7 scan ring opacity: eases in (rate 5), out (rate 3)
    final scanning = engineOn && scanProgress != null;
    final scanTarget = scanning ? 1.0 : 0.0;
    final rate = scanning ? 5.0 : 3.0;
    _scanOpacity += (scanTarget - _scanOpacity) * math.min(1, step * rate);

    // Scan completion ping: fired once when progress reaches 1.
    if (scanProgress != null &&
        _lastScanProgress != null &&
        _lastScanProgress! < 1 &&
        scanProgress! >= 1 &&
        engineOn) {
      pings.add(RingPing.hub(t));
    }
    _lastScanProgress = scanProgress;

    // 6.8 pings expire.
    pings.removeWhere((p) =>
        (p.atBeadIndex == null && t - p.t0 >= 0.7) ||
        (p.atBeadIndex != null && t - p.t0 >= 0.65));

    // Census-driven bead radius adaptation.
    for (var i = 0; i < live.length; i++) {
      live[i].targetAngle = i * 360 / census;
    }
  }
}

extension on RingNodeStatus {
  bool get busyStatus => this == RingNodeStatus.up || this == RingNodeStatus.down;
}
