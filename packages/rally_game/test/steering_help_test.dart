import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:rally_game/rally_game.dart';

const double dt = 1 / 60;
final RallyTrack track = RallyTrack.loopA;
final double edge = track.roadWidth / 2;

double angleError(double a, double b) {
  var d = (a - b) % (2 * math.pi);
  if (d > math.pi) d -= 2 * math.pi;
  if (d < -math.pi) d += 2 * math.pi;
  return d.abs();
}

double tangentAngle(double x, double y) {
  final t = track.tangentAt(track.nearestProgress(x, y));
  return math.atan2(t.dy, t.dx);
}

/// A car on the approach to the gentlest corner (loop_a's second corner, the
/// top-right hairpin), 4 tiles before it, pushed [offset] tiles to the right of
/// the centerline (negative: left), heading along the road.
RallyCar approachCar(double offset) {
  final corner = track.corners[1];
  expect(corner.progress, closeTo(12.2, 1e-9));
  expect(corner.gentle, isTrue);
  const progress = 8.2;
  final p = track.pointAt(progress);
  final t = track.tangentAt(progress);
  return RallyCar(id: 'c', x: p.dx - t.dy * offset, y: p.dy + t.dx * offset, heading: math.atan2(t.dy, t.dx));
}

/// Wraps the car in a sim so the steering help goes through the sim API.
RallySim simWith(RallyCar car, SteeringHelp help) {
  final sim = RallySim(track: track, playerIds: const [], help: help);
  sim.cars['c'] = car;
  return sim;
}

void main() {
  test('Light is the default steering help', () {
    expect(RallySim(track: track, playerIds: const ['a']).help, SteeringHelp.light);
  });

  for (final steer in [Steer.left, Steer.right]) {
    group('a 6 s hold of $steer at the gentlest corner', () {
      for (final help in [SteeringHelp.light, SteeringHelp.strong]) {
        test('$help does not leave the car stuck at the wall', () {
          final car = approachCar(0.9 * steer.sign);
          final start = track.nearestProgress(car.x, car.y);
          final sim = simWith(car, help);
          for (var i = 0; i < 360; i++) {
            sim.step(dt, {'c': steer});
          }
          expect(track.distanceToCenterline(car.x, car.y), lessThanOrEqualTo(edge + 0.05));
          final moved = (track.nearestProgress(car.x, car.y) - start + track.length) % track.length;
          expect(moved, greaterThan(1.0));
          expect(moved, lessThan(track.length / 2));
        });
      }

      test('Off simply bumps: slowed, bump recorded, never outside the road edge', () {
        final car = approachCar(0.9 * steer.sign);
        final sim = simWith(car, SteeringHelp.off);
        var bumps = 0;
        var slowest = car.speed;
        for (var i = 0; i < 360; i++) {
          sim.step(dt, {'c': steer});
          if (car.bumped) bumps++;
          slowest = math.min(slowest, car.speed);
          expect(track.distanceToCenterline(car.x, car.y), lessThanOrEqualTo(edge + 1e-6));
        }
        expect(bumps, greaterThan(0));
        expect(slowest, lessThan(RallyRules.cruiseTilesPerSecond));
      });
    });
  }

  // On the left straight (heading north, centerline x = 1.7): at the left road
  // edge, nose 0.5 rad over into the wall.
  const north = -math.pi / 2;
  RallyCar scraper() => RallyCar(id: 'c', x: 1.7 - edge, y: 7.0, heading: north - 0.5);

  double scraperErrorAfter(SteeringHelp help) {
    final car = scraper();
    final sim = simWith(car, help);
    for (var i = 0; i < 60; i++) {
      sim.step(dt, {'c': Steer.none});
    }
    return angleError(car.heading, tangentAngle(car.x, car.y));
  }

  test('Light turns a wall-scraping car back toward the road; Off does not', () {
    expect(scraperErrorAfter(SteeringHelp.off), closeTo(0.5, 1e-9));
    expect(scraperErrorAfter(SteeringHelp.light), lessThan(0.25));
    expect(scraperErrorAfter(SteeringHelp.strong), lessThan(0.25));
  });

  double freeErrorAfter(SteeringHelp help) {
    // Mid-road on the left straight, nose 0.7 rad off the road, no steering held.
    final car = RallyCar(id: 'c', x: 1.7, y: 7.0, heading: north + 0.7);
    final sim = simWith(car, help);
    for (var i = 0; i < 60; i++) {
      sim.step(dt, {'c': Steer.none});
    }
    return angleError(car.heading, tangentAngle(car.x, car.y));
  }

  test('with no steering, only Strong lines the car up with the road', () {
    expect(freeErrorAfter(SteeringHelp.off), closeTo(0.7, 1e-9));
    expect(freeErrorAfter(SteeringHelp.light), closeTo(0.7, 1e-9));
    expect(freeErrorAfter(SteeringHelp.strong), closeTo(0.7 - RallyRules.strongAlignRateRadPerSecond, 0.02));
  });

  test('Strong leaves held steering alone', () {
    final a = RallyCar(id: 'c', x: 4.5, y: 1.7, heading: 0);
    final b = RallyCar(id: 'c', x: 4.5, y: 1.7, heading: 0);
    final sa = simWith(a, SteeringHelp.strong);
    final sb = simWith(b, SteeringHelp.off);
    for (var i = 0; i < 20; i++) {
      sa.step(dt, {'c': Steer.right});
      sb.step(dt, {'c': Steer.right});
    }
    expect(a.heading, closeTo(b.heading, 1e-12));
  });
}
