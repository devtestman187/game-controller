import 'package:flutter_test/flutter_test.dart';
import 'package:rally_game/rally_game.dart';

import 'rally_test_util.dart';

// The Drift setting (batch 5, slice 5d). The expected numbers are the owner's:
//   Quick 0.2 s hold and tier 1 at 0.25 s, Normal 0.3 s and 0.3 s, Slow 0.45 s and 0.5 s;
//   tier 2 stays at 1.2 s for every choice.
const double dt = 1 / 60;

/// Seconds of a steady steer hold at which the drift starts, and the drift seconds
/// at which tier 1 and tier 2 come, for a lone car at cruise speed on [timing].
({double driftStart, double tier1, double tier2}) _hold(DriftTiming timing) {
  final sim = RallySim(track: RallyTrack.loopA, playerIds: const ['a'], drift: timing);
  // On a straight, half a tile right of the middle. A drifting car turns in a wide circle (about 1.75 tiles across)
  // that no longer fits the road, so after every step the car is put back at its start spot: no wall bump can end
  // the drift, and the heading and drift state are left alone.
  final car = sim.cars['a']!;
  place(car, RallyTrack.loopA, 5.0, 0.5);
  final startX = car.x;
  final startY = car.y;
  double? driftStart;
  double? tier1;
  double? tier2;
  var held = 0.0;
  for (var i = 0; i < 120 && tier2 == null; i++) {
    sim.step(dt, {'a': Steer.left});
    car.x = startX;
    car.y = startY;
    held += dt;
    if (driftStart == null && car.drifting) driftStart = held;
    if (tier1 == null && car.driftTier >= 1) tier1 = car.driftSeconds;
    if (tier2 == null && car.driftTier >= 2) tier2 = car.driftSeconds;
  }
  return (driftStart: driftStart ?? -1, tier1: tier1 ?? -1, tier2: tier2 ?? -1);
}

void main() {
  final expected = {
    DriftTiming.quick: (hold: 0.2, tier1: 0.25),
    DriftTiming.normal: (hold: 0.3, tier1: 0.3),
    DriftTiming.slow: (hold: 0.45, tier1: 0.5),
  };

  group('the three drift choices', () {
    for (final entry in expected.entries) {
      final timing = entry.key;
      final want = entry.value;
      test('${timing.name}: the drift starts at ${want.hold} s of hold and tier 1 at ${want.tier1} s of drift', () {
        final r = _hold(timing);
        // One 1/60 s step is the most a start or a tier may be late; none may come early.
        expect(r.driftStart, greaterThanOrEqualTo(want.hold - 1e-9), reason: 'not before the hold time');
        expect(r.driftStart, lessThanOrEqualTo(want.hold + 2 * dt), reason: 'at the hold time');
        expect(r.tier1, greaterThanOrEqualTo(want.tier1 - 1e-9), reason: 'tier 1 not early');
        expect(r.tier1, lessThanOrEqualTo(want.tier1 + 2 * dt), reason: 'tier 1 on time');
        expect(r.tier2, greaterThanOrEqualTo(1.2 - 1e-9), reason: 'tier 2 stays at 1.2 s');
        expect(r.tier2, lessThanOrEqualTo(1.2 + 2 * dt), reason: 'tier 2 stays at 1.2 s');
      });
    }

    test('the enum numbers are the owner numbers, and Normal is today numbers', () {
      expect(DriftTiming.values, [DriftTiming.quick, DriftTiming.normal, DriftTiming.slow]);
      expect(DriftTiming.quick.holdSeconds, 0.2);
      expect(DriftTiming.quick.tier1Seconds, 0.25);
      expect(DriftTiming.normal.holdSeconds, 0.3);
      expect(DriftTiming.normal.tier1Seconds, 0.3);
      expect(DriftTiming.slow.holdSeconds, 0.45);
      expect(DriftTiming.slow.tier1Seconds, 0.5);
      expect(RallyRules.driftHoldSeconds, 0.3, reason: 'the rules keep the Normal values');
      expect(RallyRules.driftTier1Seconds, 0.3);
      expect(RallyRules.driftTier2Seconds, 1.2);
    });

    test('a race is Normal unless told otherwise', () {
      expect(RallySim(track: RallyTrack.loopA, playerIds: const ['a']).drift, DriftTiming.normal);
    });
  });
}
