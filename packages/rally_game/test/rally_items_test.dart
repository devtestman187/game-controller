import 'package:flutter_test/flutter_test.dart';
import 'package:rally_game/rally_game.dart';

import 'rally_test_util.dart';

RallySim oneCar(RallyTrack track) => RallySim(track: track, playerIds: ['a'], help: SteeringHelp.off);

/// Puts the car on the item and runs one short step.
void visit(RallySim sim, double progress, [double lateral = 0, String id = 'a']) {
  place(sim.cars[id]!, sim.track, progress, lateral);
  sim.step(0.01, {});
}

void main() {
  group('bolts', () {
    final track = trackWith([const RallyItemSpec(RallyItemKind.bolt, 5)]);

    test('a car takes a bolt once per lap and again after lapStarted', () {
      final sim = oneCar(track);
      final car = sim.cars['a']!;
      visit(sim, 5);
      expect([car.bolts, car.boltsThisLap], [1, 1]);
      visit(sim, 5);
      expect([car.bolts, car.boltsThisLap], [1, 1]);
      expect(sim.items.of('a').takenItems, {0});
      sim.items.of('a').lapStarted();
      expect(sim.items.of('a').takenItems, isEmpty);
      expect(car.boltsThisLap, 0);
      visit(sim, 5);
      expect([car.bolts, car.boltsThisLap], [2, 1]);
    });

    test('a second car takes the same bolt on its own', () {
      final sim = RallySim(track: track, playerIds: ['a', 'b'], help: SteeringHelp.off);
      visit(sim, 5);
      expect(sim.cars['a']!.bolts, 1);
      expect(sim.cars['b']!.bolts, 0);
      visit(sim, 5, 0, 'b');
      expect(sim.cars['b']!.bolts, 1);
      expect(sim.items.of('b').takenItems, {0});
    });

    test('every third bolt gives a 0.8 s boost, and only the third', () {
      final six = trackWith([for (var i = 0; i < 6; i++) RallyItemSpec(RallyItemKind.bolt, 2.0 + i)]);
      final sim = oneCar(six);
      final car = sim.cars['a']!;
      visit(sim, 2);
      visit(sim, 3);
      expect(car.bolts, 2);
      expect(car.boostRemaining, 0);
      visit(sim, 4);
      expect(car.bolts, 3);
      expect(car.boostRemaining, closeTo(0.8, 1e-9));
      visit(sim, 5);
      visit(sim, 6);
      expect(car.boostRemaining, lessThan(0.8));
      visit(sim, 7);
      expect(car.bolts, 6);
      expect(car.boostRemaining, closeTo(0.8, 1e-9));
    });
  });

  group('pads', () {
    final track = trackWith([const RallyItemSpec(RallyItemKind.pad, 5)]);

    test('a pad gives a 1.5 s boost once per visit', () {
      final sim = oneCar(track);
      final car = sim.cars['a']!;
      visit(sim, 5);
      expect(car.boostRemaining, closeTo(1.5, 1e-9));
      visit(sim, 5);
      expect(car.boostRemaining, closeTo(1.49, 1e-9));
    });

    test('a pad after a drift boost does not stack: the longer wins', () {
      final sim = oneCar(track);
      final car = sim.cars['a']!..grantBoost(1.2);
      visit(sim, 5);
      expect(car.boostRemaining, closeTo(1.5, 1e-9));
      sim.step(0.01, {});
      expect(car.speed, closeTo(1.4 * 1.5, 1e-9));
    });

    test('a drift boost after a pad does not stack either', () {
      final sim = oneCar(track);
      final car = sim.cars['a']!;
      visit(sim, 5);
      car.grantBoost(1.2);
      expect(car.boostRemaining, closeTo(1.5, 1e-9));
      sim.step(0.01, {});
      expect(car.speed, closeTo(1.4 * 1.5, 1e-9));
    });

    test('a longer boost than the pad is kept', () {
      final sim = oneCar(track);
      final car = sim.cars['a']!..grantBoost(2);
      visit(sim, 5);
      expect(car.boostRemaining, closeTo(1.99, 1e-9));
    });
  });

  group('shield', () {
    final track = trackWith([
      const RallyItemSpec(RallyItemKind.shield, 3),
      const RallyItemSpec(RallyItemKind.shield, 4),
      const RallyItemSpec(RallyItemKind.puddle, 5),
      const RallyItemSpec(RallyItemKind.puddle, 6),
      const RallyItemSpec(RallyItemKind.cone, 7),
      const RallyItemSpec(RallyItemKind.cone, 8),
    ]);

    test('a shield absorbs one puddle, then the next one hurts', () {
      final sim = oneCar(track);
      final car = sim.cars['a']!;
      visit(sim, 3);
      expect(car.hasShield, isTrue);
      visit(sim, 5);
      expect(car.hasShield, isFalse);
      expect(car.speedScale, 1);
      visit(sim, 6);
      expect(car.speedScale, closeTo(0.6, 1e-9));
    });

    test('a shield absorbs one cone', () {
      final sim = oneCar(track);
      final car = sim.cars['a']!;
      visit(sim, 3);
      visit(sim, 7);
      expect(car.hasShield, isFalse);
      expect(car.speedScale, 1);
      visit(sim, 8);
      expect(car.speedScale, closeTo(0.75, 1e-9));
    });

    test('a car holds at most one shield; the second stays on the road', () {
      final sim = oneCar(track);
      final car = sim.cars['a']!;
      visit(sim, 3);
      visit(sim, 4);
      expect(car.hasShield, isTrue);
      expect(sim.items.of('a').takenItems, {0});
      visit(sim, 5);
      expect(car.hasShield, isFalse);
      visit(sim, 4);
      expect(car.hasShield, isTrue);
      expect(sim.items.of('a').takenItems, {0, 1});
    });

    test('a shield does not absorb a wall bump', () {
      final sim = oneCar(track);
      final car = sim.cars['a']!;
      visit(sim, 3);
      // Point at the right wall (a quarter turn right) while at its edge.
      place(car, track, 5, 0.99, 1.5707963267948966);
      sim.step(0.01, {});
      expect(car.bumped, isTrue);
      expect(car.hasShield, isTrue);
    });
  });

  group('puddle and cone', () {
    test('a puddle slows by 40% for 1 s', () {
      final sim = oneCar(trackWith([const RallyItemSpec(RallyItemKind.puddle, 5)]));
      final car = sim.cars['a']!;
      visit(sim, 5);
      expect(car.speedScale, closeTo(0.6, 1e-9));
      expect(sim.items.of('a').slowRemaining, closeTo(1, 1e-9));
      sim.step(0.01, {});
      expect(car.speed, closeTo(1.4 * 0.6, 1e-9));
      for (var i = 0; i < 49; i++) {
        sim.step(0.01, {});
      }
      expect(car.speedScale, closeTo(0.6, 1e-9));
      for (var i = 0; i < 55; i++) {
        sim.step(0.01, {});
      }
      expect(car.speedScale, 1);
    });

    test('a puddle costs half, 20%, while drifting', () {
      final base = trackWith(const []);
      // Probe run on a track with no items: find where the car is half a second into a drift.
      final probe = oneCar(base);
      var driftSteps = -1;
      for (var i = 0; i < 300 && driftSteps < 30; i++) {
        probe.step(1 / 60, {'a': Steer.right});
        if (probe.cars['a']!.drifting) driftSteps++;
      }
      final c = probe.cars['a']!;
      expect(c.drifting, isTrue);
      final puddle = RallyItemSpec(RallyItemKind.puddle, base.nearestProgress(c.x, c.y), base.lateralOffset(c.x, c.y));
      final sim = oneCar(trackWith([puddle]));
      final car = sim.cars['a']!;
      var hit = false;
      for (var i = 0; i < 300 && !hit; i++) {
        sim.step(1 / 60, {'a': Steer.right});
        hit = car.speedScale < 1;
      }
      expect(hit, isTrue);
      expect(car.drifting, isTrue);
      expect(car.speedScale, closeTo(0.8, 1e-9));
    });

    test('a cone slows by 25% for 0.6 s and is taken for the lap', () {
      final sim = oneCar(trackWith([const RallyItemSpec(RallyItemKind.cone, 5)]));
      final car = sim.cars['a']!;
      visit(sim, 5);
      expect(car.speedScale, closeTo(0.75, 1e-9));
      expect(sim.items.of('a').slowRemaining, closeTo(0.6, 1e-9));
      visit(sim, 5);
      expect(sim.items.of('a').slowRemaining, closeTo(0.59, 1e-9));
      for (var i = 0; i < 62; i++) {
        sim.step(0.01, {});
      }
      expect(car.speedScale, 1);
      sim.items.of('a').lapStarted();
      visit(sim, 5);
      expect(car.speedScale, closeTo(0.75, 1e-9));
    });

    test('slow effects never stack: the strongest factor and the longest time win', () {
      final sim = oneCar(trackWith(const []));
      final s = sim.items.of('a');
      s.applySlow(0.6, 0.5);
      s.applySlow(0.9, 2);
      expect(s.slowFactor, closeTo(0.6, 1e-9));
      expect(s.slowRemaining, closeTo(2, 1e-9));
      s.applySlow(0.75, 1);
      expect(s.slowFactor, closeTo(0.6, 1e-9));
      expect(s.slowRemaining, closeTo(2, 1e-9));
    });
  });

  group('rabbit', () {
    test('warning starts 1.5 s before each crossing', () {
      final rabbit = RallyRabbit(firstStartSeconds: 5);
      expect([rabbit.startOf(0), rabbit.startOf(1), rabbit.startOf(2)], [5, 17, 29]);
      expect(rabbit.warningAt(3.49), isFalse);
      expect(rabbit.warningAt(3.5), isTrue);
      expect(rabbit.warningRemainingAt(4), closeTo(1, 1e-9));
      expect(rabbit.warningAt(4.99), isTrue);
      expect(rabbit.warningAt(5), isFalse);
      expect(rabbit.activeAt(5), isTrue);
      expect(rabbit.activeAt(5.79), isTrue);
      expect(rabbit.activeAt(5.81), isFalse);
      expect(rabbit.warningAt(15.5), isTrue);
      expect(rabbit.activeAt(17.1), isTrue);
    });

    test('crossing times follow the seed', () {
      RallyRabbit rabbitOf(int round) => RallySim(track: RallyTrack.loopA, playerIds: ['a'], round: round).items.rabbit;
      expect(rabbitOf(0).startOf(0), closeTo(7.071854451669286, 1e-9));
      expect(rabbitOf(0).startOf(1), closeTo(7.071854451669286 + 12, 1e-9));
      expect(rabbitOf(0).startOf(0), rabbitOf(0).startOf(0));
      expect(rabbitOf(1).startOf(0), closeTo(11.103527967627295, 1e-9));
    });

    // Runs the sim to the crossing, keeping the car on the rabbit's spot.
    RallyCar crossRabbit(RallySim sim, {required bool shield}) {
      final car = sim.cars['a']!..hasShield = shield;
      final end = sim.items.rabbit.startOf(0) + 0.5;
      while (sim.time < end) {
        place(car, sim.track, sim.track.rabbitProgress);
        sim.step(0.05, {});
      }
      return car;
    }

    test('the rabbit slows a car by 25% for 0.6 s', () {
      final sim = oneCar(trackWith(const []));
      final car = crossRabbit(sim, shield: false);
      expect(car.speedScale, closeTo(0.75, 1e-9));
      expect(sim.items.of('a').slowFactor, closeTo(0.75, 1e-9));
    });

    test('a shield absorbs the rabbit', () {
      final sim = oneCar(trackWith(const []));
      final car = crossRabbit(sim, shield: true);
      expect(car.speedScale, 1);
      expect(car.hasShield, isFalse);
    });

    test('a car away from the rabbit is unaffected, and the view shows the warning', () {
      final sim = oneCar(trackWith(const []));
      final start = sim.items.rabbit.startOf(0);
      while (sim.time < start - 1.4) {
        place(sim.cars['a']!, sim.track, 5);
        sim.step(0.05, {});
      }
      expect(sim.view.rabbitWarning, isTrue);
      expect(sim.view.rabbitActive, isFalse);
      expect(sim.view.rabbitWarningRemaining, closeTo(start - sim.time, 1e-9));
      while (sim.time < start + 0.3) {
        place(sim.cars['a']!, sim.track, 5);
        sim.step(0.05, {});
      }
      expect(sim.view.rabbitActive, isTrue);
      expect(sim.view.rabbitProgress, 33.3);
      expect(sim.cars['a']!.speedScale, 1);
    });
  });

  group('car size', () {
    RallySim sized(RallyTrack track, double size, {List<String> ids = const ['a']}) =>
        RallySim(track: track, playerIds: ids, help: SteeringHelp.off, carSize: size);

    test('at 0.5 a cone at 0.3 is not hit and at 0.15 it is', () {
      final track = trackWith([const RallyItemSpec(RallyItemKind.cone, 5)]);
      final far = sized(track, 0.5);
      visit(far, 5, 0.3);
      expect(far.cars['a']!.speedScale, 1);
      final near = sized(track, 0.5);
      visit(near, 5, 0.15);
      expect(near.cars['a']!.speedScale, closeTo(0.75, 1e-9));
    });

    test('at 1.0 a cone at 0.3 is still hit', () {
      final sim = sized(trackWith([const RallyItemSpec(RallyItemKind.cone, 5)]), 1);
      visit(sim, 5, 0.3);
      expect(sim.cars['a']!.speedScale, closeTo(0.75, 1e-9));
    });

    test('at 0.5 the back-half shield reach is 0.4', () {
      final track = trackWith([const RallyItemSpec(RallyItemKind.shield, 5)]);
      RallySim backHalfSim(double size) {
        final sim = sized(track, size, ids: ['a', 'b']);
        // One step with a far ahead and b away from the shield, so b is in the back half.
        place(sim.cars['a']!, track, 8);
        place(sim.cars['b']!, track, 4);
        sim.step(0.01, {});
        expect(sim.backHalfIds(), ['b']);
        return sim;
      }

      final far = backHalfSim(0.5);
      visit(far, 5, 0.45, 'b');
      expect(far.cars['b']!.hasShield, isFalse);
      final near = backHalfSim(0.5);
      visit(near, 5, 0.35, 'b');
      expect(near.cars['b']!.hasShield, isTrue);
      final full = backHalfSim(1);
      visit(full, 5, 0.75, 'b');
      expect(full.cars['b']!.hasShield, isTrue);
    });

    test('at 0.5 the rabbit half-length is 0.2 along the road', () {
      RallyCar crossAt(double size, double offset) {
        final sim = sized(trackWith(const []), size);
        final car = sim.cars['a']!;
        final end = sim.items.rabbit.startOf(0) + 0.5;
        while (sim.time < end) {
          place(car, sim.track, sim.track.rabbitProgress + offset);
          sim.step(0.05, {});
        }
        return car;
      }

      expect(crossAt(0.5, 0.3).speedScale, 1);
      expect(crossAt(0.5, 0.1).speedScale, closeTo(0.75, 1e-9));
      expect(crossAt(1, 0.3).speedScale, closeTo(0.75, 1e-9));
    });

    test('the view carries the car size, and 1.0 by default', () {
      final track = trackWith(const []);
      expect(sized(track, 0.6).view.carSize, 0.6);
      expect(oneCar(track).view.carSize, 1.0);
    });
  });

  test('the view shows bolts, shield, effects and taken items for each car', () {
    final sim = oneCar(
      trackWith([const RallyItemSpec(RallyItemKind.bolt, 5), const RallyItemSpec(RallyItemKind.shield, 6)]),
    );
    visit(sim, 5);
    visit(sim, 6);
    final v = sim.view.cars.single;
    expect([v.bolts, v.boltsThisLap, v.hasShield], [1, 1, true]);
    expect(v.takenItems, [0, 1]);
    expect(v.slowFactor, 1);
    expect(() => v.takenItems.add(9), throwsUnsupportedError);
  });
}
