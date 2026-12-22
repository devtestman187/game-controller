// Cases no bot race reaches, worked by hand from today's rules: two cars over
// the last line on one tick, and a rabbit hit across the lap wrap. The GDScript
// port runs the same cases with the same numbers (newgame/tests/
// test_rally_hand_cases.gd).
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:rally_game/rally_game.dart';

const double _dt = 1 / 30;

// Puts a car `behind` tiles before the line, `lateral` tiles right of the
// centerline, heading along the road, with one lap already run.
void _place(RallySim sim, String id, double behind, double lateral) {
  final at = sim.track.length - behind;
  final p = sim.track.pointAt(at);
  final t = sim.track.tangentAt(at);
  sim.cars[id]!
    ..x = p.dx - t.dy * lateral
    ..y = p.dy + t.dx * lateral
    ..heading = math.atan2(t.dy, t.dx)
    ..lapsCompleted = 1;
}

// Both cars take two steps of 1.4 / 30 = 0.047 tiles: the first leaves them
// short of the line, the second carries both over it.
RallySim _tie({required int secondBolts}) {
  final sim = RallySim(track: RallyTrack.loopA, playerIds: ['p1', 'p2'], laps: 2);
  _place(sim, 'p1', 0.07, -0.4);
  _place(sim, 'p2', 0.06, 0.4);
  sim.cars['p2']!.bolts = secondBolts;
  for (var i = 0; i < 2; i++) {
    sim.step(_dt, {'p1': Steer.none, 'p2': Steer.none});
  }
  return sim;
}

// A loop A without items whose rabbit crosses 0.1 tiles after the line, and one
// car `behind` tiles before the line, updated while the first crossing is on.
(RallyCar, RallyCarItems) _rabbit({required double behind, required bool shield}) {
  final a = RallyTrack.loopA;
  final track = RallyTrack(id: 'wrap', waypoints: a.waypoints, items: const [], corners: const [], rabbitProgress: 0.1);
  final p = track.pointAt(track.length - behind);
  final car = RallyCar(id: 'p1', x: p.dx, y: p.dy, heading: 0)..hasShield = shield;
  final world = RallyItems(track: track, rabbit: RallyRabbit(firstStartSeconds: 0), cars: {'p1': car});
  final items = world.of('p1')..update(_dt, 0.1, backHalf: false);
  return (car, items);
}

void main() {
  test('two cars over the last line on one tick: the lower slot is first', () {
    final sim = _tie(secondBolts: 0);
    expect(sim.finishTicks, {'p1': 2, 'p2': 2});
    expect(sim.finishTimes['p1'], closeTo(2 / 30, 1e-12));
    expect(sim.finishTimes['p2'], closeTo(2 / 30, 1e-12));
    expect(sim.placeOrder(), ['p1', 'p2']);
    expect([for (final p in sim.ranking()) p.place], [1, 2]);
    expect(sim.raceOver, isTrue);
  });

  test('two cars over the last line on one tick: more bolts are first', () {
    final sim = _tie(secondBolts: 1);
    expect(sim.finishTicks, {'p1': 2, 'p2': 2});
    expect(sim.placeOrder(), ['p2', 'p1']);
  });

  test('the rabbit just past the line hits a car just before it', () {
    // 0.2 tiles apart across the wrap, inside the 0.4 half length.
    final (car, items) = _rabbit(behind: 0.1, shield: false);
    expect(items.slowFactor, 0.75);
    expect(items.slowRemaining, 0.6);
    expect(car.speedScale, 0.75);
  });

  test('a shield takes that hit across the line', () {
    final (car, items) = _rabbit(behind: 0.1, shield: true);
    expect(car.hasShield, isFalse);
    expect(items.slowFactor, 1);
    expect(items.slowRemaining, 0);
    expect(car.speedScale, 1);
  });

  test('a car farther than the half length across the line is not hit', () {
    // 0.35 before the line and 0.1 after it: 0.45 apart.
    final (car, items) = _rabbit(behind: 0.35, shield: true);
    expect(car.hasShield, isTrue);
    expect(items.slowRemaining, 0);
  });
}
