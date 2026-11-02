/// Node Ring model tests — spec Rev 07 section 11 acceptance items that are
/// provable at the model level, plus the D25 FILTERED membership rules.
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:syncthing_flow/ui/ring_model.dart';

class Member {
  Member(this.id, {this.transferring = false, this.connected = true});
  final int id;
  final bool transferring;
  final bool connected;
}

void main() {
  group('RingGeom', () {
    test('bead radius by census matches the spec table', () {
      expect(RingGeom.beadR(1), 6.5);
      expect(RingGeom.beadR(6), 6.5);
      expect(RingGeom.beadR(7).toStringAsFixed(2), '5.73');
      expect(RingGeom.beadR(8).toStringAsFixed(2), '5.05');
      // Below the cap the radius never dips under the floor.
      expect(RingGeom.beadR(3), 6.5);
    });

    test('dirDeg: 0 deg is up (12 o\u2019clock), 90 deg is right (clockwise)',
        () {
      expect(RingGeom.dirDeg(0).dx, moreOrLessEquals(0, epsilon: 1e-9));
      expect(RingGeom.dirDeg(0).dy, -1);
      expect(RingGeom.dirDeg(90).dx, 1);
      expect(RingGeom.dirDeg(90).dy, moreOrLessEquals(0, epsilon: 1e-9));
      expect(RingGeom.dirDeg(180).dy, 1);
    });

    test('shortestDelta takes the short way round', () {
      expect(RingGeom.shortestDelta(350, 10), 20);
      expect(RingGeom.shortestDelta(10, 350), -20);
      expect(RingGeom.shortestDelta(0, 179), 179);
      expect(RingGeom.shortestDelta(0, 181), -179);
    });
  });

  group('resolveVisible — D25 membership', () {
    test('census mode: at or below 8 every device has a bead, order kept',
        () {
      final registry = [Member(1), Member(2), Member(3)];
      final visible = RingModel.resolveVisible(
        registry,
        8,
        transferring: (m) => m.transferring,
        connected: (m) => m.connected,
      );
      expect(visible.map((m) => m.id), [1, 2, 3]);
    });

    test('filtered mode: priority allocation transferring > connected > off',
        () {
      final registry = [
        Member(1, connected: false),
        Member(2),
        Member(3, transferring: true),
        Member(4, connected: false),
        Member(5),
        Member(6, connected: false),
        Member(7),
        Member(8),
        Member(9, connected: false),
      ];
      final visible = RingModel.resolveVisible(
        registry,
        8,
        transferring: (m) => m.transferring,
        connected: (m) => m.connected,
      );
      expect(visible.length, 8);
      // Transferring first, then connected in registry order, then
      // disconnected filling the remaining slots in registry order.
      expect(visible.map((m) => m.id).toSet(), {3, 2, 5, 7, 8, 1, 4, 6});
      final ids = visible.map((m) => m.id).toList();
      expect(ids.first, 3); // transferring leads
      // Disconnected evictee is the LAST in registry order among equals (9).
      expect(ids.contains(9), isFalse);
    });

    test('exactly at the cap nobody is omitted', () {
      final registry = List.generate(8, (i) => Member(i + 1));
      final visible = RingModel.resolveVisible(
        registry,
        8,
        transferring: (m) => m.transferring,
        connected: (m) => m.connected,
      );
      expect(visible.length, 8);
    });

    test('more than 8 transferring devices: cap still holds (first 8 by '
        'registry order stay visible)', () {
      final registry = List.generate(10, (i) => Member(i + 1, transferring: true));
      final visible = RingModel.resolveVisible(
        registry,
        8,
        transferring: (m) => m.transferring,
        connected: (m) => m.connected,
      );
      expect(visible.length, 8);
      expect(visible.map((m) => m.id).take(8).toList(), [1, 2, 3, 4, 5, 6, 7, 8]);
    });
  });

  group('RingModel lifecycle', () {
    test('spawn envelope reaches full presence after 0.42 s', () {
      final m = RingModel()..engineOn = true;
      m.updateFrom(engineOn: true, visibleIds: ['a'], statuses: {'a': RingNodeStatus.idle});
      for (var i = 0; i < 60; i++) {
        m.tick(1 / 120);
      }
      expect(m.nodes.single.presence, moreOrLessEquals(1, epsilon: 0.01));
    });

    test('despawn removes the node after the 0.28 s envelope', () {
      final m = RingModel()..engineOn = true;
      m.updateFrom(engineOn: true, visibleIds: ['a', 'b'], statuses: {
        'a': RingNodeStatus.idle,
        'b': RingNodeStatus.idle,
      });
      for (var i = 0; i < 60; i++) {
        m.tick(1 / 120);
      }
      expect(m.nodes.length, 2);
      m.updateFrom(engineOn: true, visibleIds: ['a'], statuses: {'a': RingNodeStatus.idle});
      for (var i = 0; i < 60; i++) {
        m.tick(1 / 120);
      }
      expect(m.nodes.map((n) => n.id), ['a']);
    });

    test('re-flow eases angles toward index targets without spinning backwards',
        () {
      final m = RingModel()..engineOn = true;
      m.updateFrom(
        engineOn: true,
        visibleIds: ['a', 'b', 'c', 'd'],
        statuses: {
          'a': RingNodeStatus.idle,
          'b': RingNodeStatus.idle,
          'c': RingNodeStatus.idle,
          'd': RingNodeStatus.idle,
        },
      );
      for (var i = 0; i < 300; i++) {
        m.tick(1 / 120);
      }
      final a = m.nodes.firstWhere((n) => n.id == 'a');
      final c = m.nodes.firstWhere((n) => n.id == 'c');
      expect(a.angle % 360, moreOrLessEquals(0, epsilon: 0.5));
      expect(c.angle % 360, moreOrLessEquals(180, epsilon: 0.5));
      // Membership change: 4 -> 2. 'a' keeps position 0 (registry order).
      m.updateFrom(
        engineOn: true,
        visibleIds: ['a', 'c'],
        statuses: {
          'a': RingNodeStatus.idle,
          'c': RingNodeStatus.idle,
        },
      );
      for (var i = 0; i < 400; i++) {
        m.tick(1 / 120);
      }
      expect(a.angle % 360, moreOrLessEquals(0, epsilon: 0.5));
      expect(c.angle % 360, moreOrLessEquals(180, epsilon: 0.5));
    });

    test('STOPPED: hub radius fixed, presence contribution zero', () {
      final m = RingModel();
      m.updateFrom(engineOn: false, visibleIds: ['a'], statuses: {'a': RingNodeStatus.off});
      for (var i = 0; i < 120; i++) {
        m.tick(1 / 120);
      }
      expect(m.engineOn, isFalse);
      expect(m.hubRadius, RingGeom.hubR);
      final node = m.nodes.single;
      expect(node.status, RingNodeStatus.off);
      expect(node.armEase, lessThan(0.01));
    });

    test('transfer completion fires exactly one bead ping', () {
      final m = RingModel()..engineOn = true;
      m.updateFrom(engineOn: true, visibleIds: ['a'], statuses: {'a': RingNodeStatus.down});
      for (var i = 0; i < 30; i++) {
        m.tick(1 / 120);
      }
      expect(m.pings.where((p) => p.atBeadIndex != null), isEmpty);
      m.updateFrom(engineOn: true, visibleIds: ['a'], statuses: {'a': RingNodeStatus.idle});
      m.tick(1 / 120);
      expect(m.pings.where((p) => p.atBeadIndex != null).length, 1);
      for (var i = 0; i < 120; i++) {
        m.tick(1 / 120);
      }
      // Pings expire; completion did not add more.
      expect(m.pings, isEmpty);
    });

    test('no ping when a transfer starts', () {
      final m = RingModel()..engineOn = true;
      m.updateFrom(engineOn: true, visibleIds: ['a'], statuses: {'a': RingNodeStatus.idle});
      for (var i = 0; i < 30; i++) {
        m.tick(1 / 120);
      }
      m.updateFrom(engineOn: true, visibleIds: ['a'], statuses: {'a': RingNodeStatus.up});
      m.tick(1 / 120);
      expect(m.pings, isEmpty);
    });

    test('scan completion pings the hub exactly once, then ring fades', () {
      final m = RingModel()..engineOn = true;
      m.updateFrom(engineOn: true, visibleIds: [], scanProgress: 0.5);
      for (var i = 0; i < 30; i++) {
        m.tick(1 / 120);
      }
      expect(m.pings.where((p) => p.atBeadIndex == null), isEmpty);
      m.updateFrom(engineOn: true, visibleIds: [], scanProgress: 1.0);
      m.tick(1 / 120);
      expect(m.pings.where((p) => p.atBeadIndex == null).length, 1);
    });

    test('dash phase advances at a constant rate while busy and stops when '
        'idle', () {
      final m = RingModel()..engineOn = true;
      m.updateFrom(engineOn: true, visibleIds: ['a'], statuses: {'a': RingNodeStatus.up});
      for (var i = 0; i < 24; i++) {
        m.tick(1 / 120);
      }
      final midBusy = m.nodes.single.dashPhase;
      for (var i = 0; i < 12; i++) {
        m.tick(1 / 120);
      }
      final whileBusy = m.nodes.single.dashPhase;
      expect(whileBusy, greaterThan(midBusy)); // constant flow while busy
      m.updateFrom(engineOn: true, visibleIds: ['a'], statuses: {'a': RingNodeStatus.idle});
      final frozen = m.nodes.single.dashPhase;
      for (var i = 0; i < 24; i++) {
        m.tick(1 / 120);
      }
      expect(m.nodes.single.dashPhase, frozen); // frozen when idle
      expect(whileBusy, frozen); // freeze happens at the moment of idle
    });

    test('dashWalkStart: the pattern translates ALONG the flow direction '
        '(v1.8.0 direction fix, pinned v1.8.1)', () {
      // d(start)/d(phase) must be positive: as phase grows, the whole dash
      // train moves toward +s — origin → bead for an 'up' arm (hub-origin,
      // outward vector), bead → hub for a 'down' arm. The pre-v1.8.0
      // anchor (−phase) had a NEGATIVE derivative, which visually swapped
      // upload/download (pre-v1.8.0 defect). This test fails on that
      // old formula.
      var prev = RingGeom.dashWalkStart(0.0);
      for (var i = 1; i <= 40; i++) {
        final s = RingGeom.dashWalkStart(i * 0.1);
        expect(s, greaterThan(prev - 1e-9),
            reason: 'anchor must never move backwards along the arm '
                '(phase ${(i * 0.1).toStringAsFixed(1)})');
        prev = s;
      }
    });

    test('dashWalkStart: the origin stays covered on every phase and the '
        'wrap never overshoots the period', () {
      for (var i = 0; i < 4 * 56; i++) {
        final s = RingGeom.dashWalkStart(i * 0.05);
        expect(s, lessThanOrEqualTo(0.0),
            reason: 'walk must start at or before the flow origin');
        expect(s, greaterThanOrEqualTo(-RingGeom.dashPeriod),
            reason: 'start never trails more than one period behind');
        // The first FULL segment begins at s + dashPeriod and must reach
        // to or past the origin so the origin area is never empty (at the
        // exact wrap phase s == -dashPeriod, the post-wrap segment begins
        // at exactly 0 — covered).
        expect(s + RingGeom.dashPeriod, greaterThanOrEqualTo(0.0));
      }
    });

    test('dashWalkStart repeats exactly every dash period (invisible wrap)',
        () {
      final a = RingGeom.dashWalkStart(1.234);
      final b =
          RingGeom.dashWalkStart(1.234 + RingGeom.dashPeriod);
      expect((a - b).abs(), closeTo(0, 1e-9));
    });

    test('dt is clamped: a long frame cannot teleport the clock', () {
      final m = RingModel()..engineOn = true;
      m.updateFrom(engineOn: true, visibleIds: ['a'], statuses: {'a': RingNodeStatus.up});
      m.tick(10); // huge frame
      expect(m.t, lessThanOrEqualTo(0.05 + 1e-9));
    });

    test('arm ease engages while busy and releases to idle', () {
      final m = RingModel()..engineOn = true;
      m.updateFrom(engineOn: true, visibleIds: ['a'], statuses: {'a': RingNodeStatus.up});
      for (var i = 0; i < 200; i++) {
        m.tick(1 / 120);
      }
      expect(m.nodes.single.armEase, moreOrLessEquals(1, epsilon: 0.02));
      m.updateFrom(engineOn: true, visibleIds: ['a'], statuses: {'a': RingNodeStatus.idle});
      for (var i = 0; i < 200; i++) {
        m.tick(1 / 120);
      }
      expect(m.nodes.single.armEase, lessThan(0.02));
    });
  });
}
