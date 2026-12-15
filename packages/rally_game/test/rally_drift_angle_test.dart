import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:rally_game/rally_game.dart';

// A drift shows the same shape at every car speed: the turn before the drift
// starts, and before each level, is the same number of degrees at 1x and 5x.
const _dt = 1 / 60;
const _speeds = [1.0, 2.0, 3.25, 5.0];

class _Angles {
  _Angles(this.start, this.tier1, this.tier2);
  final double start;
  final double tier1;
  final double tier2;
}

// Holds one steer on a lone car that is put back at the start point every step
// (so no wall is ever met) and records the turned angle in degrees.
_Angles _measure(double speed, DriftTiming timing) {
  final track = RallyTrack.loopA;
  final c = track.pointAt(5.0);
  final car = RallyCar(id: 'a', x: c.dx, y: c.dy, heading: 0, cruiseFactor: speed)..driftTiming = timing;
  double? s, t1, t2;
  for (var i = 0; i < 1200 && t2 == null; i++) {
    car.x = c.dx;
    car.y = c.dy;
    car.step(_dt, Steer.left, track, SteeringHelp.off);
    final deg = car.heading.abs() * 180 / math.pi;
    if (s == null && car.drifting) s = deg;
    if (t1 == null && car.driftTier >= 1) t1 = deg;
    if (t2 == null && car.driftTier >= 2) t2 = deg;
  }
  expect(t2, isNotNull, reason: '$speed x ${timing.name} never reached level 2');
  return _Angles(s!, t1!, t2!);
}

void main() {
  // The fixed 1/60 s step turns a drifting car about 3.8 degrees per step at 5x, so a level change can show up to
  // one step late.
  test('each drift angle at 2x, 3.25x and 5x is within 6 degrees of the 1x angle, for every timing', () {
    for (final timing in DriftTiming.values) {
      final base = _measure(1.0, timing);
      for (final speed in _speeds.skip(1)) {
        final a = _measure(speed, timing);
        final why = '$speed x ${timing.name}';
        expect((a.start - base.start).abs(), lessThanOrEqualTo(6), reason: 'start $why');
        expect((a.tier1 - base.tier1).abs(), lessThanOrEqualTo(6), reason: 'level 1 $why');
        expect((a.tier2 - base.tier2).abs(), lessThanOrEqualTo(6), reason: 'level 2 $why');
      }
    }
  });

  test('Normal at 1x reaches level 1 within 60 degrees and level 2 below 90 degrees', () {
    final a = _measure(1.0, DriftTiming.normal);
    expect(a.tier1, lessThanOrEqualTo(60));
    expect(a.tier2, lessThan(90));
  });
}
