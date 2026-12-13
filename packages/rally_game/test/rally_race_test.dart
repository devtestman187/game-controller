import 'package:flutter_test/flutter_test.dart';
import 'package:rally_game/rally_game.dart';

import 'rally_test_util.dart';

const dt = 1 / 30;

// Steps until [done] or [maxSeconds] of sim time pass; returns true when done.
bool runUntil(RallySim sim, bool Function() done, {double maxSeconds = 400, Set<String> skip = const {}}) {
  final end = sim.time + maxSeconds;
  while (!done() && sim.time < end) {
    sim.step(dt, followAll(sim, skip: skip));
  }
  return done();
}

void main() {
  final track = RallyTrack.loopA;

  group('countdown', () {
    test('cars stay frozen and steering is ignored for 3 s, then the race starts', () {
      final sim = RallySim(track: track, playerIds: ['a', 'b'], countdown: true);
      expect(sim.phase, RallyPhase.countdown);
      final ax = sim.cars['a']!.x;
      final ay = sim.cars['a']!.y;
      final heading = sim.cars['a']!.heading;
      for (var i = 0; i < 29; i++) {
        sim.step(0.1, {'a': Steer.right, 'b': Steer.left});
      }
      expect(sim.phase, RallyPhase.countdown);
      expect(sim.view.countdownRemaining, closeTo(0.1, 1e-9));
      expect(sim.cars['a']!.x, ax);
      expect(sim.cars['a']!.y, ay);
      expect(sim.cars['a']!.heading, heading);
      sim.step(0.1, {'a': Steer.right});
      expect(sim.phase, RallyPhase.racing);
      expect(sim.view.countdownRemaining, 0);
      sim.step(0.1, const {});
      // Cruise is 1.4 tiles/s: one tenth of a second moves 0.14 tiles up the road.
      expect(sim.cars['a']!.y, closeTo(ay - 0.14, 1e-9));
    });

    test('without a countdown the race starts at once', () {
      final sim = RallySim(track: track, playerIds: ['a']);
      expect(sim.phase, RallyPhase.racing);
    });
  });

  group('laps', () {
    test('defaults: 5 laps, and the kids setting is 3', () {
      expect(RallySim(track: track, playerIds: ['a']).laps, 5);
      expect(RallySim.kidsLaps, 3);
      expect(RallySim(track: track, playerIds: ['a'], laps: RallySim.kidsLaps).laps, 3);
      expect(RallySim(track: track, playerIds: ['a']).view.laps, 5);
    });

    test('a line-follower counts one lap at a time and finishes at the lap count', () {
      final sim = RallySim(track: track, playerIds: ['a'], laps: 2);
      var last = 0;
      final lapTimes = <double>[];
      var guard = 0;
      while (!sim.cars['a']!.finished && guard++ < 20000) {
        sim.step(dt, followAll(sim));
        final laps = sim.cars['a']!.lapsCompleted;
        expect(laps - last, lessThanOrEqualTo(1));
        if (laps > last) {
          lapTimes.add(sim.time);
          // A new lap: the lap's bolts, shields and cones are back.
          expect(sim.cars['a']!.boltsThisLap, 0);
          expect(sim.view.cars.first.takenItems, isEmpty);
        }
        last = laps;
      }
      expect(sim.cars['a']!.lapsCompleted, 2);
      expect(sim.cars['a']!.finished, isTrue);
      expect(lapTimes.length, 2);
      expect(sim.view.cars.first.finished, isTrue);
      expect(sim.view.cars.first.lap, 2);
      // One lap is 33 to 35 tiles: at 1.4 to 2.1 tiles/s that is 17 to 26 s.
      expect(lapTimes.first, inInclusiveRange(15, 30));
      expect(lapTimes.last - lapTimes.first, inInclusiveRange(15, 30));
    });

    test('jittering back and forth across the line never counts a second lap', () {
      final sim = RallySim(track: track, playerIds: ['a']);
      expect(runUntil(sim, () => sim.cars['a']!.lapsCompleted == 1), isTrue);
      final car = sim.cars['a']!;
      for (var i = 0; i < 6; i++) {
        place(car, track, i.isEven ? track.length - 0.1 : 0.1);
        sim.step(dt, const {});
        expect(car.lapsCompleted, 1);
      }
    });

    test('kids setting: a car finishes at 3 laps', () {
      final sim = RallySim(track: track, playerIds: ['a'], laps: RallySim.kidsLaps);
      expect(runUntil(sim, () => sim.cars['a']!.finished), isTrue);
      expect(sim.cars['a']!.lapsCompleted, 3);
      expect(sim.finishTicks['a'], isNotNull);
    });

    test('a finished car stops (it is frozen where it finished)', () {
      final sim = RallySim(track: track, playerIds: ['a', 'b'], laps: 1, help: SteeringHelp.off);
      expect(runUntil(sim, () => sim.cars['a']!.finished, skip: {'b'}), isTrue);
      final x = sim.cars['a']!.x;
      final y = sim.cars['a']!.y;
      sim.step(dt, {'a': Steer.left});
      expect(sim.cars['a']!.x, x);
      expect(sim.cars['a']!.y, y);
    });
  });

  group('last call and the end', () {
    test('the first finish starts a 20 s last call that ends the race', () {
      final sim = RallySim(track: track, playerIds: ['a', 'b'], laps: 1, help: SteeringHelp.off);
      expect(sim.view.lastCallRemaining, 0);
      expect(runUntil(sim, () => sim.cars['a']!.finished, skip: {'b'}), isTrue);
      expect(sim.phase, RallyPhase.racing);
      expect(sim.view.lastCallRemaining, 20);
      expect(sim.raceOver, isFalse);
      for (var i = 0; i < 570; i++) {
        sim.step(dt, const {});
      }
      expect(sim.view.lastCallRemaining, closeTo(1, 1e-6));
      expect(sim.raceOver, isFalse);
      for (var i = 0; i < 29; i++) {
        sim.step(dt, const {});
      }
      expect(sim.raceOver, isFalse);
      sim.step(dt, const {});
      sim.step(dt, const {});
      expect(sim.raceOver, isTrue);
      expect(sim.phase, RallyPhase.finished);
      expect(sim.view.raceOver, isTrue);
      expect(sim.view.lastCallRemaining, 0);
      // Unfinished 'b' is ranked after the finisher.
      expect(sim.ranking().map((p) => p.id).toList(), ['a', 'b']);
    });

    test('hard stop at 150 s of racing, after the countdown', () {
      final sim = RallySim(track: track, playerIds: ['a'], help: SteeringHelp.off, countdown: true);
      var guard = 0;
      while (!sim.raceOver && guard++ < 10000) {
        sim.step(dt, const {});
      }
      expect(sim.raceOver, isTrue);
      expect(sim.raceTime, closeTo(150, 0.05));
      expect(sim.time, closeTo(153, 0.05));
    });

    test('hard stop scales: timer scale 1.5 ends at 225 s', () {
      final sim = RallySim(track: track, playerIds: ['a'], help: SteeringHelp.off, timerScale: 1.5);
      var guard = 0;
      while (sim.raceTime < 224 && guard++ < 10000) {
        sim.step(dt, const {});
      }
      expect(sim.raceOver, isFalse);
      while (!sim.raceOver && guard++ < 10000) {
        sim.step(dt, const {});
      }
      expect(sim.raceTime, closeTo(225, 0.05));
    });

    test('after the race ends nothing moves any more', () {
      final sim = RallySim(track: track, playerIds: ['a'], help: SteeringHelp.off);
      while (!sim.raceOver) {
        sim.step(dt, const {});
      }
      final t = sim.time;
      sim.step(dt, const {});
      expect(sim.time, t);
    });
  });

  group('dropped phones', () {
    test('a dropped car ignores steering, drives on under Strong help, and finishes with a place', () {
      final sim = RallySim(
        track: track,
        slots: const [RallySlot('a', SlotKind.phone), RallySlot('b', SlotKind.phone)],
        laps: 1,
      );
      sim.markDropped('a');
      expect(sim.view.cars.first.dropped, isTrue);
      expect(sim.view.cars.last.dropped, isFalse);
      var guard = 0;
      while (!sim.cars['a']!.finished && guard++ < 20000) {
        final steer = followAll(sim, skip: {'a'});
        sim.step(dt, {...steer, 'a': Steer.left});
      }
      expect(sim.cars['a']!.finished, isTrue);
      final places = sim.ranking();
      expect(places.map((p) => p.place).toList()..sort(), [1, 2]);
      expect(sim.ranking().firstWhere((p) => p.id == 'a').finishedTick, isNotNull);
      expect(sim.view.cars.first.kind, SlotKind.phone);
    });
  });

  test('same race twice: identical final ranking and view', () {
    RallySim run() {
      final sim = RallySim(track: track, playerIds: ['a', 'b', 'c']);
      var guard = 0;
      while (!sim.raceOver && guard++ < 10000) {
        sim.step(dt, followAll(sim, skip: {'c'}));
      }
      return sim;
    }

    final one = run();
    final two = run();
    expect(one.raceOver, isTrue);
    expect(one.tick, two.tick);
    expect(
      one.ranking().map((p) => '${p.id}:${p.place}:${p.finishedTick}').toList(),
      two.ranking().map((p) => '${p.id}:${p.place}:${p.finishedTick}').toList(),
    );
    expect(one.view, two.view);
  });
}
