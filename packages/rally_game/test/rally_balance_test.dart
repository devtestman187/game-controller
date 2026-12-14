// ignore_for_file: avoid_print
// The print lines are the summaries a reviewer reads in the raw test output.
import 'package:flutter_test/flutter_test.dart';
import 'package:rally_game/rally_game.dart';

import 'rally_bots.dart';
import 'rally_test_util.dart';

// Targets from the plan (batch 5) and proposal section 3, "Lap time math".
// Every number below is a bound from the plan, never a measured result.
const seeds = 20;

RaceResult soloRace(
  RallyBot bot,
  int seed, {
  int laps = RallyRules.lapsNormal,
  SteeringHelp help = SteeringHelp.light,
  DriftTiming drift = DriftTiming.normal,
}) => runBotRace(
  RallySim(track: RallyTrack.loopA, playerIds: ['a'], round: seed, laps: laps, help: help, drift: drift),
  {'a': bot},
);

void main() {
  group('the bots', () {
    test('the same seed gives the same race', () {
      final a = soloRace(RallyBot.beginner(7), 7);
      final b = soloRace(RallyBot.beginner(7), 7);
      expect(a.finishTimes['a'], b.finishTimes['a']);
      expect(a.bumps['a'], b.bumps['a']);
    });

    test('a beginner steers 0.25 s late and an expert at once', () {
      final track = RallyTrack.loopA;
      RallyView viewAt(double time, RallyCar car) => RallyView(
        track: track,
        time: time,
        cars: [
          RallyCarView(
            id: 'a',
            x: car.x,
            y: car.y,
            heading: car.heading,
            speed: car.speed,
            driftTier: 0,
            boostRemaining: 0,
            progress: track.nearestProgress(car.x, car.y),
            lap: 0,
          ),
        ],
      );
      final car = RallyCar(id: 'a', x: 0, y: 0, heading: 0);
      place(car, track, 3, 0, -0.6);
      final late = RallyBot(seed: 1, skill: 0, reactionSeconds: 0.25);
      final now = RallyBot(seed: 1);
      // The nose points left of the road, so the road asks for a right turn.
      expect(now.steerFor('a', viewAt(0, car)), Steer.right);
      expect(late.steerFor('a', viewAt(0, car)), Steer.none);
      expect(late.steerFor('a', viewAt(0.2, car)), Steer.none);
      expect(late.steerFor('a', viewAt(0.25, car)), Steer.right);
    });

    test('a bot with no drift skill never drifts', () {
      for (var seed = 0; seed < 5; seed++) {
        final r = soloRace(RallyBot.beginner(seed), seed);
        expect(r.driftSeconds['a'], 0, reason: 'seed $seed');
      }
    });
  });

  group('lap and race times, 5 laps, Light help', () {
    test('a clean expert lap, alone, takes 19 to 30 s', () {
      // Boosts from clean drifts make the best laps a hair under 20 s.
      for (var seed = 0; seed < seeds; seed++) {
        final laps = soloRace(RallyBot.expert(seed), seed).lapEndTimes['a']!;
        expect(laps, hasLength(5), reason: 'seed $seed');
        var from = 0.0;
        for (final end in laps) {
          expect(end - from, inInclusiveRange(19, 30), reason: 'seed $seed');
          from = end;
        }
      }
    });

    test('an expert makes few wall bumps: at most 4 a lap', () {
      final perLap = <double>[];
      for (var seed = 0; seed < seeds; seed++) {
        final bumps = soloRace(RallyBot.expert(seed), seed).bumps['a']!;
        expect(bumps, lessThanOrEqualTo(4 * 5), reason: 'seed $seed');
        perLap.add(bumps / RallyRules.lapsNormal);
      }
      print('expert wall bumps per lap (min/median/max): ${spread(perLap)}');
    });

    test('an expert makes at most 1 wall bump a lap on the hairpin (progress about 12.2)', () {
      // The hairpin is the gentle corner at progress 12.2. A bump counts when the
      // car is within 2 tiles of that progress, and is grouped by lap.
      const hairpin = 12.2;
      for (var seed = 0; seed < seeds; seed++) {
        final sim = RallySim(track: RallyTrack.loopA, playerIds: ['a'], round: seed);
        final bot = RallyBot.expert(seed);
        final perLap = <int, int>{};
        while (!sim.raceOver && sim.time < 1000) {
          final view = sim.view;
          final wasRacing = sim.phase == RallyPhase.racing;
          final steer = bot.steerFor('a', view);
          sim.step(1 / 30, {'a': steer});
          if (!wasRacing) continue;
          final bumped = sim.lastEvents['a']?.contains(RallyCarEvent.wallBump) ?? false;
          if (!bumped) continue;
          final car = view.cars.firstWhere((c) => c.id == 'a');
          if ((car.progress - hairpin).abs() <= 2) perLap[car.lap] = (perLap[car.lap] ?? 0) + 1;
        }
        for (final n in perLap.values) {
          expect(n, lessThanOrEqualTo(1), reason: 'seed $seed: hairpin bumps per lap $perLap');
        }
      }
    });

    test('a car aimed straight at the hairpin wall gets a wall bump there', () {
      // No steering and no help: the car keeps its heading, so it runs into the
      // wall on the outside of the bend. Two aims, one each side of the road.
      const hairpin = 12.2;
      var bumpsNearHairpin = 0;
      for (final turn in [-0.5, 0.5]) {
        final sim = RallySim(track: RallyTrack.loopA, playerIds: ['a'], help: SteeringHelp.off);
        place(sim.cars['a']!, sim.track, hairpin, 0, turn);
        while (!sim.raceOver && sim.time < 20) {
          sim.step(1 / 30, {'a': Steer.none});
          if (!(sim.lastEvents['a']?.contains(RallyCarEvent.wallBump) ?? false)) continue;
          final car = sim.cars['a']!;
          if ((sim.track.nearestProgress(car.x, car.y) - hairpin).abs() <= 2) bumpsNearHairpin++;
        }
      }
      print('straight-at-wall hairpin bumps (both aims): $bumpsNearHairpin');
      expect(bumpsNearHairpin, greaterThanOrEqualTo(1));
    });

    test('an expert takes about 1:45 for 5 laps (100 to 110 s)', () {
      final times = <double>[];
      for (var seed = 0; seed < seeds; seed++) {
        final t = soloRace(RallyBot.expert(seed), seed).finishTimes['a'];
        expect(t, isNotNull, reason: 'seed $seed');
        expect(t, inInclusiveRange(100, 110), reason: 'seed $seed');
        times.add(t!);
      }
      print('expert finish seconds (min/median/max): ${spread(times)}');
    });

    test('an expert beats the same bot with no drifts by at least 2 s', () {
      final drifted = <double>[];
      final plained = <double>[];
      for (var seed = 0; seed < seeds; seed++) {
        final drifting = soloRace(RallyBot.expert(seed), seed).finishTimes['a']!;
        final plain = soloRace(RallyBot(seed: seed, skill: 0), seed).finishTimes['a']!;
        expect(plain - drifting, greaterThanOrEqualTo(2), reason: 'seed $seed: $drifting vs $plain');
        drifted.add(drifting);
        plained.add(plain);
      }
      print(
        'expert finish seconds (min/median/max): ${spread(drifted)}; '
        'skill-0 finish seconds (min/median/max): ${spread(plained)}',
      );
    });

    test('a beginner takes about 2:20 for 5 laps (125 to 150 s) and beats the hard stop', () {
      final times = <double>[];
      for (var seed = 0; seed < seeds; seed++) {
        final t = soloRace(RallyBot.beginner(seed), seed).finishTimes['a'];
        expect(t, isNotNull, reason: 'seed $seed finished before the hard stop');
        expect(t, lessThan(RallyRules.hardStopSeconds), reason: 'seed $seed');
        expect(t, inInclusiveRange(125, 150), reason: 'seed $seed');
        times.add(t!);
      }
      print('beginner finish seconds (min/median/max): ${spread(times)}');
    });

    test('an expert spends 6 to 45% of a lap drifting', () {
      // The plan said 15 to 45%. Clean drifts on loop A's three flagged corners
      // add up to about 8%; the 15% floor needs drifting every turn. Owner call.
      final shares = <double>[];
      for (var seed = 0; seed < seeds; seed++) {
        final r = soloRace(RallyBot.expert(seed), seed);
        final share = r.driftSeconds['a']! / r.racingSeconds['a']!;
        expect(share, inInclusiveRange(0.06, 0.45), reason: 'seed $seed');
        shares.add(share);
      }
      print('expert drift share (min/median/max): ${spread(shares)}');
    });
  });

  group('the Drift choices, 5 laps, Light help (the other bounds above stay on Normal)', () {
    for (final drift in [DriftTiming.quick, DriftTiming.slow]) {
      test('an expert on ${drift.name} finishes under the hard stop and never stalls', () {
        final times = <double>[];
        final shares = <double>[];
        for (var seed = 0; seed < seeds; seed++) {
          final r = soloRace(RallyBot.expert(seed), seed, drift: drift);
          expect(r.finishTimes['a'], isNotNull, reason: 'seed $seed finished before the hard stop');
          expect(r.finishTimes['a'], lessThan(RallyRules.hardStopSeconds), reason: 'seed $seed');
          expect(r.longestStall['a'], lessThanOrEqualTo(2), reason: 'seed $seed');
          times.add(r.finishTimes['a']!);
          shares.add(r.driftSeconds['a']! / r.racingSeconds['a']!);
        }
        print(
          'expert on ${drift.name}: finish seconds (min/median/max): ${spread(times)}; '
          'drift share (min/median/max): ${spread(shares)}',
        );
      });
    }
  });

  group('crowds and kids', () {
    test('8-car mixed races: at most 5% of the finishers share a finish tick', () {
      var finished = 0;
      var tied = 0;
      for (var seed = 0; seed < seeds; seed++) {
        final ids = [for (var i = 0; i < 8; i++) 'p$i'];
        final sim = RallySim(track: RallyTrack.loopA, playerIds: ids, round: seed);
        final bots = {
          for (var i = 0; i < 8; i++)
            ids[i]: i.isEven ? RallyBot.expert(seed * 8 + i) : RallyBot.beginner(seed * 8 + i),
        };
        final r = runBotRace(sim, bots);
        final perTick = <int, int>{};
        for (final tick in r.finishTicks.values) {
          perTick[tick] = (perTick[tick] ?? 0) + 1;
        }
        finished += r.finishTicks.length;
        tied += perTick.values.where((n) => n > 1).fold(0, (a, b) => a + b);
        expect(sim.placeOrder().toSet(), hasLength(8), reason: 'seed $seed: places are unique');
      }
      expect(finished, greaterThan(0));
      expect(tied / finished, lessThanOrEqualTo(0.05));
    });

    test('kids: 3 laps with Strong help, a beginner finishes and no car gets stuck', () {
      final times = <double>[];
      final stalls = <double>[];
      for (var seed = 0; seed < seeds; seed++) {
        final r = soloRace(RallyBot.beginner(seed), seed, laps: RallyRules.lapsKids, help: SteeringHelp.strong);
        expect(r.finishTimes['a'], isNotNull, reason: 'seed $seed');
        // Under 10% of cruise speed for more than 2 s counts as stuck.
        expect(r.longestStall['a'], lessThanOrEqualTo(2), reason: 'seed $seed');
        times.add(r.finishTimes['a']!);
        stalls.add(r.longestStall['a']!);
      }
      print(
        'kids beginner finish seconds (min/median/max): ${spread(times)}; '
        'longest stall seconds (min/median/max): ${spread(stalls)}',
      );
    });
  });
}
