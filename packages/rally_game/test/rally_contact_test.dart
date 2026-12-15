import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:rally_game/rally_game.dart';

import 'rally_test_util.dart';

double gap(RallyCar a, RallyCar b) => math.sqrt((a.x - b.x) * (a.x - b.x) + (a.y - b.y) * (a.y - b.y));

void main() {
  final track = trackWith(const []);

  RallySim overlapping(double lateralA, double lateralB) {
    final sim = RallySim(track: track, playerIds: ['a', 'b'], help: SteeringHelp.off);
    place(sim.cars['a']!, track, 4, lateralA);
    place(sim.cars['b']!, track, 4, lateralB);
    return sim;
  }

  test('overlapping cars are pushed apart gently', () {
    final sim = overlapping(-0.05, 0.05);
    final a = sim.cars['a']!;
    final b = sim.cars['b']!;
    expect(gap(a, b), closeTo(0.1, 1e-9));
    sim.step(1 / 60, {});
    // Half of the 0.2 overlap is removed per step.
    expect(gap(a, b), closeTo(0.2, 1e-6));
    for (var i = 0; i < 90; i++) {
      sim.step(1 / 60, {});
    }
    expect(gap(a, b), greaterThan(2 * RallyRules.carRadiusTiles - 0.005));
  });

  test('at car size 0.5 two cars settle 0.15 apart', () {
    final sim = RallySim(track: track, playerIds: ['a', 'b'], help: SteeringHelp.off, carSize: 0.5);
    place(sim.cars['a']!, track, 4, -0.02);
    place(sim.cars['b']!, track, 4, 0.02);
    for (var i = 0; i < 120; i++) {
      sim.step(1 / 60, {});
    }
    final settled = gap(sim.cars['a']!, sim.cars['b']!);
    expect(settled, greaterThan(0.145));
    expect(settled, lessThan(0.155));
  });

  test('at car size 0.5 cars 0.2 apart are left alone', () {
    final sim = RallySim(track: track, playerIds: ['a', 'b'], help: SteeringHelp.off, carSize: 0.5);
    place(sim.cars['a']!, track, 4, -0.1);
    place(sim.cars['b']!, track, 4, 0.1);
    sim.step(1 / 60, {});
    expect(gap(sim.cars['a']!, sim.cars['b']!), closeTo(0.2, 1e-9));
  });

  test('contact never changes a heading or a speed', () {
    final sim = overlapping(-0.05, 0.05);
    final a = sim.cars['a']!;
    final b = sim.cars['b']!;
    final headingA = a.heading;
    final headingB = b.heading;
    for (var i = 0; i < 60; i++) {
      sim.step(1 / 60, {});
      expect(a.heading, headingA);
      expect(b.heading, headingB);
      expect(a.speed, closeTo(RallyRules.cruiseTilesPerSecond, 1e-9));
      expect(b.speed, closeTo(RallyRules.cruiseTilesPerSecond, 1e-9));
    }
  });

  test('two cars on the very same spot separate without spinning', () {
    final sim = overlapping(0, 0);
    final a = sim.cars['a']!;
    final b = sim.cars['b']!;
    final headingA = a.heading;
    sim.step(1 / 60, {});
    expect(gap(a, b), greaterThan(0));
    expect(a.heading, headingA);
  });

  test('cars that do not touch are left alone', () {
    final sim = overlapping(-0.4, 0.4);
    final a = sim.cars['a']!;
    final b = sim.cars['b']!;
    final before = gap(a, b);
    sim.step(1 / 60, {});
    expect(gap(a, b), closeTo(before, 1e-9));
  });
}
