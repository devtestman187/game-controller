// ignore_for_file: avoid_print
// The print lines are the summaries a reviewer reads in the raw test output.
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:rally_game/rally_game.dart';

import 'rally_bots.dart';
import 'rally_test_util.dart';

// Drifting has to pay: a clean drift through a 90-degree corner earns a boost,
// and a driver who drifts beats the same driver who never does.
const seeds = 10;

RaceResult soloRace(RallyBot bot, int seed) =>
    runBotRace(RallySim(track: RallyTrack.loopA, playerIds: ['a'], round: seed), {'a': bot});

/// Holds [steer] from [lead] tiles before the entry of the corner whose apex is
/// at [apex] (the bend starts about 1.4 tiles before it) until the nose points
/// along the next road leg. Returns the drift seconds reached by then, or null
/// when the car bumped a wall on the way.
double? _driftThroughCorner(RallyTrack track, double apex, double lead) {
  final car = RallyCar(id: 'a', x: 0, y: 0, heading: 0);
  place(car, track, apex - 1.4 - lead);
  final out = track.tangentAt(apex + 1.6);
  final target = math.atan2(out.dy, out.dx);
  const dt = 1 / 30;
  for (var i = 0; i < 150; i++) {
    var error = (target - car.heading) % (2 * math.pi);
    if (error > math.pi) error -= 2 * math.pi;
    if (error < 0.05) return car.driftSeconds;
    car.step(dt, Steer.right, track);
    if (car.bumped) return null;
  }
  return null;
}

/// Like [_driftThroughCorner] at car speed [speed], in 1/60 s steps: the best
/// drift tier a bump-free held drift reaches, or null when the car bumped.
int? _tierThroughCorner(RallyTrack track, double apex, double lead, double speed) {
  final car = RallyCar(id: 'a', x: 0, y: 0, heading: 0, cruiseFactor: speed);
  place(car, track, apex - 1.4 - lead);
  final out = track.tangentAt(apex + 1.6);
  final target = math.atan2(out.dy, out.dx);
  const dt = 1 / 60;
  var best = 0;
  for (var i = 0; i < 600; i++) {
    var error = (target - car.heading) % (2 * math.pi);
    if (error > math.pi) error -= 2 * math.pi;
    if (error < 0.05) return best;
    car.step(dt, Steer.right, track);
    if (car.bumped) return null;
    best = math.max(best, car.driftTier);
  }
  return null;
}

/// The best tier over start points 0-2.5 tiles before the entry (0.05 apart).
int _bestTier(double apex, double speed) {
  var best = -1;
  for (var lead = 0.0; lead <= 2.5; lead += 0.05) {
    final t = _tierThroughCorner(RallyTrack.loopA, apex, lead, speed);
    if (t != null && t > best) best = t;
  }
  return best;
}

void main() {
  test('a bump-free held drift through corner 1.57 reaches level 2 at 1x and at 5x', () {
    for (final speed in [1.0, 5.0]) {
      expect(_bestTier(1.57, speed), 2, reason: '$speed x');
    }
  });

  test('a held drift through the hairpin (12.2) stays on the road and reaches level 2 at 1x and at 5x', () {
    for (final speed in [1.0, 5.0]) {
      expect(_bestTier(12.2, speed), 2, reason: '$speed x');
    }
  });

  test('a bump-free drift through a 90-degree corner reaches tier 1', () {
    final track = RallyTrack.loopA;
    // The right-hand bend and the top-left bend of loop A are the 90-degree
    // bends a drift is allowed in (the hairpin is the gentle one).
    final longestByCorner = <String>[];
    for (final corner in [15.95, 1.57]) {
      var longest = 0.0;
      for (var lead = 0.0; lead <= 2.5; lead += 0.05) {
        final seconds = _driftThroughCorner(track, corner, lead);
        if (seconds != null && seconds > longest) longest = seconds;
      }
      expect(longest, greaterThanOrEqualTo(RallyRules.driftTier1Seconds), reason: 'corner $corner');
      longestByCorner.add('corner $corner ${longest.toStringAsFixed(2)} s');
    }
    print('longest bump-free drift per 90-degree corner: ${longestByCorner.join(', ')}');
  });

  test('the expert beats the same bot with no drifts by at least 2 s over 5 laps', () {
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

  test('the expert earns at least 2 boosts a lap and none of them follows a wall bump', () {
    // The hold, the charge and a little margin before the release.
    const window = RallyRules.driftHoldSeconds + RallyRules.driftTier1Seconds + 0.3;
    final perLap = <double>[];
    for (var seed = 0; seed < seeds; seed++) {
      final r = soloRace(RallyBot.expert(seed), seed);
      final boosts = r.boostTimes['a']!;
      expect(boosts.length, greaterThanOrEqualTo(2 * RallyRules.lapsNormal), reason: 'seed $seed');
      for (final t in boosts) {
        final hit = r.bumpTimes['a']!.any((b) => b > t - window && b <= t);
        expect(hit, isFalse, reason: 'seed $seed: boost at $t follows a bump');
      }
      perLap.add(boosts.length / RallyRules.lapsNormal);
    }
    print('expert boosts per lap (min/median/max): ${spread(perLap)}');
  });

  test('a holder who never lets go of the steer through a corner finishes Kids laps without stalling', () {
    final drifts = <double>[];
    final tier1 = <double>[];
    final bumpsPerLap = <double>[];
    for (var seed = 0; seed < seeds; seed++) {
      final sim = RallySim(
        track: RallyTrack.loopA,
        playerIds: ['a'],
        round: seed,
        laps: RallyRules.lapsKids,
        help: SteeringHelp.strong,
      );
      final r = runBotRace(sim, {'a': RallyBot.holder(seed)});
      expect(r.finishTimes['a'], isNotNull, reason: 'seed $seed');
      expect(r.longestStall['a'], lessThanOrEqualTo(2), reason: 'seed $seed');
      drifts.add(r.driftCounts['a']!.toDouble());
      tier1.add(r.tier1Counts['a']!.toDouble());
      bumpsPerLap.add(r.bumps['a']! / RallyRules.lapsKids);
    }
    print(
      'holder, Kids, 10 seeds (min/median/max): drifts ${spread(drifts)}, '
      'tier-1 ${spread(tier1)}, wall bumps per lap ${spread(bumpsPerLap)}',
    );
  });
}
