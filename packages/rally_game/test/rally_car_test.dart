import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:rally_game/rally_game.dart';

const double dt = 1 / 60;

// Same loop, but a road so wide that no test car ever touches a wall.
final RallyTrack wide = RallyTrack(
  id: 'wide',
  waypoints: RallyTrack.loopA.waypoints,
  items: const [],
  corners: const [],
  rabbitProgress: 0,
  roadWidth: 100,
);

RallyCar newCar() => RallyCar(id: 'p', x: 5.5, y: 2.5, heading: 0);

void run(RallyCar c, Steer s, double seconds, [RallyTrack? track]) {
  final n = (seconds / dt).round();
  for (var i = 0; i < n; i++) {
    c.step(dt, s, track ?? wide);
  }
}

/// Holds right until the drift starts; returns the car.
RallyCar drifting() {
  final c = newCar();
  var guard = 0;
  while (!c.drifting && guard++ < 300) {
    c.step(dt, Steer.right, wide);
  }
  expect(c.drifting, isTrue);
  return c;
}

void main() {
  test('no input drives straight at 1.4 tiles/s for 1 s', () {
    final c = newCar();
    run(c, Steer.none, 1);
    expect(c.x, closeTo(5.5 + 1.4, 1e-6));
    expect(c.y, closeTo(2.5, 1e-9));
    expect(c.speed, closeTo(1.4, 1e-9));
  });

  test('slices of dt equal one big step on a straight line', () {
    final a = newCar();
    final b = newCar();
    for (var i = 0; i < 60; i++) {
      a.step(1 / 60, Steer.none, wide);
    }
    b.step(1.0, Steer.none, wide);
    expect(a.x, closeTo(b.x, 1e-6));
    expect(a.y, closeTo(b.y, 1e-6));
    final c = newCar();
    for (var i = 0; i < 4; i++) {
      c.step(0.25, Steer.none, wide);
    }
    expect(c.x, closeTo(b.x, 1e-6));
  });

  test('steer ramp: 60% at once, 100% after 0.3 s, linear between', () {
    const rate = RallyRules.steerRateRadPerSecond;
    final c = newCar();
    expect(c.steerFactor(Steer.right), closeTo(0.6, 1e-9));
    c.step(dt, Steer.right, wide);
    expect(c.heading, closeTo(0.6 * rate * dt, 1e-9));
    // After 0.15 s of holding.
    final d = newCar();
    run(d, Steer.right, 0.15);
    expect(d.steerFactor(Steer.right), closeTo(0.8, 1e-6));
    // After 0.3 s of holding.
    final e = newCar();
    run(e, Steer.right, 0.3);
    expect(e.steerFactor(Steer.right), closeTo(1.0, 1e-6));
    run(e, Steer.right, 0.05);
    expect(e.steerFactor(Steer.right), closeTo(1.0, 1e-9));
  });

  test('steer ramp resets on release and on a direction change', () {
    final c = newCar();
    run(c, Steer.right, 0.3);
    c.step(dt, Steer.none, wide);
    expect(c.steerFactor(Steer.right), closeTo(0.6, 1e-9));
    run(c, Steer.right, 0.3);
    expect(c.steerFactor(Steer.right), closeTo(1.0, 1e-6));
    expect(c.steerFactor(Steer.left), closeTo(0.6, 1e-9));
    c.step(dt, Steer.left, wide);
    expect(c.steerFactor(Steer.left), closeTo(0.6 + 0.4 * dt / 0.3, 1e-6));
  });

  test('left steering turns the other way', () {
    final c = newCar();
    run(c, Steer.left, 0.2);
    expect(c.heading, lessThan(0));
  });

  test('drift does not start before 0.3 s and starts right after', () {
    final c = newCar();
    run(c, Steer.right, 0.28);
    expect(c.drifting, isFalse);
    run(c, Steer.right, 0.04);
    expect(c.drifting, isTrue);
  });

  test('a hold that is broken restarts the 0.3 s', () {
    final c = newCar();
    run(c, Steer.right, 0.25);
    c.step(dt, Steer.none, wide);
    run(c, Steer.right, 0.2);
    expect(c.drifting, isFalse);
  });

  test('no drift at speed <= 60% of cruise', () {
    final c = newCar();
    c.speedScale = 0.6;
    run(c, Steer.right, 1.0);
    expect(c.speed, closeTo(1.4 * 0.6, 1e-9));
    expect(c.drifting, isFalse);
    c.speedScale = 0.7;
    c.step(dt, Steer.right, wide);
    expect(c.drifting, isTrue);
  });

  test('drift tightens the arc and offsets the nose by 25 degrees', () {
    final a = newCar();
    run(a, Steer.right, 1.0);
    final b = newCar();
    b.heading = 0;
    // Same hold without the drift tier: compare turn per step once drifting.
    final d = drifting();
    final before = d.heading;
    d.step(dt, Steer.right, wide);
    expect(d.heading - before, closeTo(RallyRules.steerRateRadPerSecond * RallyRules.driftTurnRateFactor * dt, 1e-9));
    expect(d.driftNoseOffset, closeTo(25 * math.pi / 180, 1e-9));
    final l = newCar();
    var g = 0;
    while (!l.drifting && g++ < 300) {
      l.step(dt, Steer.left, wide);
    }
    expect(l.driftNoseOffset, closeTo(-25 * math.pi / 180, 1e-9));
    expect(newCar().driftNoseOffset, 0);
    expect(b.drifting, isFalse);
  });

  test('tier 1 at 0.3 s and tier 2 at 1.2 s of drift time', () {
    final c = drifting();
    expect(c.driftTier, 0);
    run(c, Steer.right, 0.27);
    expect(c.driftTier, 0);
    run(c, Steer.right, 0.06);
    expect(c.driftTier, 1);
    run(c, Steer.right, 0.84);
    expect(c.driftTier, 1);
    run(c, Steer.right, 0.06);
    expect(c.driftTier, 2);
  });

  test('release after tier 1 grants 0.6 s at +50%', () {
    final c = drifting();
    run(c, Steer.right, 0.6);
    expect(c.driftTier, 1);
    c.step(dt, Steer.none, wide);
    expect(c.drifting, isFalse);
    expect(c.boostRemaining, closeTo(0.6, 1e-9));
    expect(c.speed, closeTo(1.4 * 1.5, 1e-9));
    run(c, Steer.none, 0.55);
    expect(c.speed, closeTo(2.1, 1e-9));
    run(c, Steer.none, 0.1);
    expect(c.speed, closeTo(1.4, 1e-9));
  });

  test('release after tier 2 grants 1.2 s at +50%', () {
    final c = drifting();
    run(c, Steer.right, 1.3);
    expect(c.driftTier, 2);
    c.step(dt, Steer.left, wide);
    expect(c.drifting, isFalse);
    expect(c.boostRemaining, closeTo(1.2, 1e-9));
    run(c, Steer.none, 1.15);
    expect(c.speed, closeTo(2.1, 1e-9));
    run(c, Steer.none, 0.1);
    expect(c.speed, closeTo(1.4, 1e-9));
  });

  test('release before tier 1 gives no boost', () {
    final c = drifting();
    run(c, Steer.right, 0.25);
    expect(c.driftTier, 0);
    c.step(dt, Steer.none, wide);
    expect(c.drifting, isFalse);
    expect(c.boostRemaining, 0);
    expect(c.speed, closeTo(1.4, 1e-9));
  });

  test('two grants do not stack: the longer wins', () {
    final c = newCar();
    c.grantBoost(1.5);
    c.grantBoost(0.6);
    expect(c.boostRemaining, 1.5);
    c.grantBoost(2.0);
    expect(c.boostRemaining, 2.0);
    c.step(dt, Steer.none, wide);
    expect(c.speed, closeTo(2.1, 1e-9));
  });

  test('a wall bump cancels the drift, with no boost after release', () {
    final narrow = RallyTrack.loopA;
    final c = drifting();
    run(c, Steer.right, 0.7);
    expect(c.driftTier, 1);
    // Throw the car 1.1 tiles right of the top straight's centerline; the road
    // is 2 tiles wide, so it is 0.1 past the right-hand edge.
    final p = narrow.nearestProgress(5.5, 2.5);
    final mid = narrow.pointAt(p);
    final t = narrow.tangentAt(p);
    c.x = mid.dx - t.dy * 1.1;
    c.y = mid.dy + t.dx * 1.1;
    c.step(dt, Steer.right, narrow);
    expect(c.bumped, isTrue);
    expect(c.drifting, isFalse);
    expect(narrow.isOnRoad(c.x, c.y), isTrue);
    expect(narrow.lateralOffset(c.x, c.y), closeTo(1.0, 0.05));
    c.step(dt, Steer.none, narrow);
    expect(c.boostRemaining, 0);
  });

  test('a wall bump costs 15% speed, which recovers', () {
    final narrow = RallyTrack.loopA;
    final c = newCar();
    c.y = 3.6;
    c.step(dt, Steer.none, narrow);
    expect(c.bumped, isTrue);
    expect(c.speed, closeTo(1.4 * 0.85, 1e-9));
    c.y = 2.5;
    run(c, Steer.none, RallyRules.wallSlowSeconds + 0.1, narrow);
    expect(c.bumped, isFalse);
    expect(c.speed, closeTo(1.4, 1e-9));
  });
}
