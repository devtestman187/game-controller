import 'package:flutter_test/flutter_test.dart';
import 'package:rally_game/rally_game.dart';

import 'rally_bots.dart';
import 'rally_test_util.dart';

/// The game's fixed step.
const dt = 1 / 60;

/// Every speed of the Car speed setting: 1x to 5x in quarter steps.
const speeds = <double>[
  1, 1.25, 1.5, 1.75, 2, 2.25, 2.5, 2.75, 3, //
  3.25, 3.5, 3.75, 4, 4.25, 4.5, 4.75, 5,
];

/// Every track the game has (only loop_a so far).
final tracks = <RallyTrack>[RallyTrack.loopA];

/// Cruise speed of the game at speed 1, in tiles a second (a literal, not read from the code).
const baseCruise = 1.4;

void main() {
  group('car speed: a hands-off strong-help car finishes 3 laps', () {
    for (final track in tracks) {
      for (final speed in speeds) {
        test('${track.id} at ${speed}x', () {
          final sim = RallySim(
            track: track,
            playerIds: const ['a'],
            laps: 3,
            help: SteeringHelp.strong,
            speed: speed,
            timerScale: 10,
          );
          var guard = 0;
          while (!sim.raceOver && guard++ < 120000) {
            sim.step(dt, const {});
          }
          expect(sim.cars['a']!.finished, isTrue, reason: 'raceTime ${sim.raceTime}');
        });
      }
    }
  });

  group('a hands-off CPU car with light help finishes 3 laps', () {
    for (final speed in speeds) {
      test('${speed}x', () {
        final sim = RallySim(
          track: RallyTrack.loopA,
          slots: const [RallySlot('c', SlotKind.cpu)],
          laps: 3,
          // The default help is light, as the night's CPU drivers have.
          speed: speed,
          timerScale: 10,
        );
        var guard = 0;
        while (!sim.raceOver && guard++ < 120000) {
          sim.step(dt, const {});
        }
        expect(sim.cars['c']!.finished, isTrue, reason: 'raceTime ${sim.raceTime}');
      });
    }
  });

  group('car speed: a CPU car with boosts and items finishes 3 laps', () {
    for (final track in tracks) {
      for (final speed in speeds) {
        test('${track.id} at ${speed}x', () {
          final sim = RallySim(
            track: track,
            slots: const [RallySlot('c', SlotKind.cpu)],
            laps: 3,
            speed: speed,
            timerScale: 10,
          );
          final bot = RallyBot.expert(3);
          var boosts = 0;
          var guard = 0;
          while (!sim.raceOver && guard++ < 120000) {
            sim.step(dt, {'c': bot.steerFor('c', sim.view)});
            final events = sim.lastEvents['c'] ?? const [];
            if (events.contains(RallyCarEvent.padBoost) || events.contains(RallyCarEvent.releaseBoost)) boosts++;
          }
          expect(sim.cars['c']!.finished, isTrue, reason: 'raceTime ${sim.raceTime}');
          expect(boosts, greaterThan(0), reason: 'the car earned boosts (pads or drift releases)');
        });
      }
    }
  });

  group('car speed: the speed itself', () {
    for (final speed in speeds) {
      test('cruise at ${speed}x is ${baseCruise * speed} tiles a second', () {
        final sim = RallySim(track: RallyTrack.loopA, playerIds: const ['a'], help: SteeringHelp.off, speed: speed);
        sim.step(dt, const {});
        expect(sim.cars['a']!.speed, closeTo(baseCruise * speed, 1e-9));
      });
    }

    test('an item slow still slows at 2x (a 0.6 factor)', () {
      double cruiseSpeed({required bool slowed}) {
        final sim = RallySim(track: RallyTrack.loopA, playerIds: const ['a'], help: SteeringHelp.off, speed: 2);
        if (slowed) sim.items.of('a').applySlow(0.6, 1);
        sim.step(dt, const {});
        sim.step(dt, const {});
        return sim.cars['a']!.speed;
      }

      expect(cruiseSpeed(slowed: false), closeTo(2.8, 1e-9));
      expect(cruiseSpeed(slowed: true), closeTo(2.8 * 0.6, 1e-9));
    });

    for (final speed in speeds) {
      test('a drift still starts at ${speed}x', () {
        final sim = RallySim(track: RallyTrack.loopA, playerIds: const ['a'], help: SteeringHelp.off, speed: speed);
        final car = sim.cars['a']!;
        // Half a tile right of the middle, as the drift timing tests do, then hold left for 0.6 s. A drifting car
        // turns in a wide circle that can reach a wall (from step 24 at 3.5x), so after every step the car is put
        // back at its start spot; the heading and drift state are left alone.
        place(car, RallyTrack.loopA, 5, 0.5);
        final startX = car.x;
        final startY = car.y;
        for (var i = 0; i < 36; i++) {
          sim.step(dt, const {'a': Steer.left});
          car.x = startX;
          car.y = startY;
        }
        expect(car.drifting, isTrue);
      });
    }
  });

  group('car speed: a faster race finishes sooner', () {
    double lapTime(double speed) {
      final sim = RallySim(
        track: RallyTrack.loopA,
        playerIds: const ['a'],
        laps: 1,
        help: SteeringHelp.strong,
        speed: speed,
      );
      var guard = 0;
      while (!sim.raceOver && guard++ < 120000) {
        sim.step(dt, const {});
      }
      return sim.finishTimes['a']!;
    }

    test('2x takes about half the time of 1x (within 15 percent; boosts and slows stay in seconds)', () {
      final ratio = lapTime(1) / lapTime(2);
      expect(ratio, inInclusiveRange(2 * 0.85, 2 * 1.15));
    });

    test('each whole speed is faster than the one before', () {
      var last = double.infinity;
      for (final speed in const [1.0, 2.0, 3.0, 4.0, 5.0]) {
        final t = lapTime(speed);
        expect(t, lessThan(last), reason: '${speed}x');
        last = t;
      }
    });
  });
}
