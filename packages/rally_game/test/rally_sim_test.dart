import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:rally_game/rally_game.dart';

void main() {
  final track = RallyTrack.loopA;

  test('cars spawn behind progress 0, two lanes, ordered by slot', () {
    final sim = RallySim(track: track, playerIds: ['a', 'b', 'c', 'd', 'e']);
    expect(sim.cars.keys.toList(), ['a', 'b', 'c', 'd', 'e']);
    final a = sim.cars['a']!;
    final b = sim.cars['b']!;
    final c = sim.cars['c']!;
    // Slot 0 is the front row, left lane (negative lateral offset).
    // The start line is at (1.7, 3.7); the cars wait on the straight below it,
    // lanes 0.4 either side of the centerline, rows 0.8 apart.
    expect(a.x, closeTo(1.3, 1e-6));
    expect(a.y, closeTo(4.2, 1e-3));
    expect(b.x, closeTo(2.1, 1e-3));
    expect(b.y, closeTo(4.2, 1e-3));
    expect(c.y, closeTo(5.0, 1e-3));
    for (final car in sim.cars.values) {
      expect(track.isOnRoad(car.x, car.y), isTrue);
      expect(car.heading, closeTo(-math.pi / 2, 1e-9));
      expect(car.speed, closeTo(1.4, 1e-9));
    }
    expect(sim.time, 0);
  });

  test('step advances time and drives cars; a missing key means no steering', () {
    final sim = RallySim(track: track, playerIds: ['a', 'b']);
    // 12 steps: 0.2 s, 0.28 tiles of the straight (the start line is 0.5 tiles ahead).
    for (var i = 0; i < 12; i++) {
      sim.step(1 / 60, {'b': Steer.right});
    }
    expect(sim.time, closeTo(0.2, 1e-9));
    final a = sim.cars['a']!;
    final b = sim.cars['b']!;
    expect(a.heading, closeTo(-math.pi / 2, 1e-9));
    expect(a.x, closeTo(1.3, 1e-6));
    expect(a.y, closeTo(4.2 - 0.28, 1e-3));
    expect(b.heading, greaterThan(-math.pi / 2));
  });

  test('the same inputs give the same states', () {
    RallySim make() => RallySim(track: track, playerIds: ['a', 'b']);
    final s1 = make();
    final s2 = make();
    for (var i = 0; i < 120; i++) {
      final m = {'a': i % 40 < 20 ? Steer.left : Steer.right};
      s1.step(1 / 60, m);
      s2.step(1 / 60, m);
    }
    expect(s1.cars['a']!.x, s2.cars['a']!.x);
    expect(s1.cars['a']!.heading, s2.cars['a']!.heading);
  });
}
