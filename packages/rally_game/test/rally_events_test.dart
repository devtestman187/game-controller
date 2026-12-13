import 'package:flutter_test/flutter_test.dart';
import 'package:rally_game/rally_game.dart';

import 'rally_test_util.dart';

const double dt = 1 / 60;

// The same loop with a road so wide that no test car touches a wall.
final RallyTrack wide = RallyTrack(
  id: 'wide',
  waypoints: RallyTrack.loopA.waypoints,
  items: const [],
  corners: const [],
  rabbitProgress: 0,
  roadWidth: 100,
);

/// Holds right until the drift starts; returns the car on the step it starts.
RallyCar startDrift() {
  final c = RallyCar(id: 'p', x: 5.5, y: 2.5, heading: 0);
  var guard = 0;
  while (!c.drifting && guard++ < 300) {
    c.step(dt, Steer.right, wide);
  }
  expect(c.drifting, isTrue);
  return c;
}

void main() {
  group('drift charge', () {
    test('driftCharge is 0 on the step the drift starts', () {
      final c = RallyCar(id: 'p', x: 5.5, y: 2.5, heading: 0);
      var guard = 0;
      while (!c.drifting && guard++ < 300) {
        c.step(dt, Steer.right, wide);
      }
      expect(c.drifting, isTrue);
      expect(c.driftCharge, 0);
    });

    test('driftCharge is 1 at tier 2 (1.2 s of drift)', () {
      final c = startDrift();
      var guard = 0;
      while (c.driftTier < 2 && guard++ < 300) {
        c.step(dt, Steer.right, wide);
      }
      expect(c.driftTier, 2);
      expect(c.driftCharge, closeTo(1.0, 1e-9));
    });

    test('the sim view carries driftCharge of a phone car', () {
      final sim = RallySim(track: wide, playerIds: ['a'], help: SteeringHelp.off);
      var guard = 0;
      while (sim.view.cars.single.driftTier < 2 && guard++ < 300) {
        sim.step(dt, {'a': Steer.right});
      }
      expect(sim.view.cars.single.driftCharge, closeTo(1.0, 1e-9));
    });
  });

  group('sim events', () {
    test('driftTier1 fires once, when the drift reaches 0.3 s', () {
      final c = startDrift();
      var fired = 0;
      double? secondsAtFire;
      for (var i = 0; i < 120; i++) {
        final before = c.driftSeconds;
        final ev = c.step(dt, Steer.right, wide);
        if (ev.contains(RallyCarEvent.driftTier1)) {
          fired++;
          expect(before, lessThan(0.3));
          secondsAtFire = c.driftSeconds;
        }
      }
      expect(fired, 1);
      expect(secondsAtFire, closeTo(0.3, dt));
    });

    test('driftTier2 fires once, when the drift reaches 1.2 s', () {
      final c = startDrift();
      var fired = 0;
      double? secondsAtFire;
      for (var i = 0; i < 180; i++) {
        final before = c.driftSeconds;
        final ev = c.step(dt, Steer.right, wide);
        if (ev.contains(RallyCarEvent.driftTier2)) {
          fired++;
          expect(before, lessThan(1.2));
          secondsAtFire = c.driftSeconds;
        }
      }
      expect(fired, 1);
      expect(secondsAtFire, closeTo(1.2, dt));
    });

    test('releaseBoost fires on the release step after tier 1', () {
      final c = startDrift();
      var guard = 0;
      while (c.driftTier < 1 && guard++ < 300) {
        c.step(dt, Steer.right, wide);
      }
      expect(c.driftTier, 1);
      final ev = c.step(dt, Steer.none, wide);
      expect(ev, [RallyCarEvent.releaseBoost]);
      expect(c.boostRemaining, greaterThan(0));
    });

    test('a release before tier 1 gives no releaseBoost', () {
      final c = startDrift();
      final ev = c.step(dt, Steer.none, wide);
      expect(ev, isEmpty);
      expect(c.boostRemaining, 0);
    });

    test('wallBump is listed on exactly the steps where the car is bumped', () {
      // A road 1 tile wide; the car starts 3 tiles to the side of the centre
      // line, so it is off the road from the first step.
      final narrow = RallyTrack(
        id: 'narrow',
        waypoints: RallyTrack.loopA.waypoints,
        items: const [],
        corners: const [],
        rabbitProgress: 0,
        roadWidth: 1,
      );
      final p = narrow.pointAt(0);
      final t = narrow.tangentAt(0);
      final c = RallyCar(id: 'p', x: p.dx - t.dy * 3, y: p.dy + t.dx * 3, heading: 0);
      var sawBump = false;
      for (var i = 0; i < 60; i++) {
        final ev = c.step(dt, Steer.none, narrow, SteeringHelp.off);
        expect(ev.contains(RallyCarEvent.wallBump), c.bumped);
        if (c.bumped) sawBump = true;
      }
      expect(sawBump, isTrue);
    });

    test('padBoost is listed by the sim once per visit to a pad', () {
      final track = trackWith([const RallyItemSpec(RallyItemKind.pad, 5)]);
      final sim = RallySim(track: track, playerIds: ['a'], help: SteeringHelp.off);
      place(sim.cars['a']!, sim.track, 5);
      sim.step(0.01, {});
      expect(sim.lastEvents['a'], contains(RallyCarEvent.padBoost));
      sim.step(0.01, {});
      expect(sim.lastEvents['a'], isNot(contains(RallyCarEvent.padBoost)));
    });
  });
}
