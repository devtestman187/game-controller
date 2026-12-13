import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:rally_game/rally_game.dart';

double _dist(RallyVec a, RallyVec b) => math.sqrt(math.pow(a.dx - b.dx, 2) + math.pow(a.dy - b.dy, 2)).toDouble();

// Angle between two unit headings, radians, always 0..pi.
double _angle(RallyVec a, RallyVec b) {
  final cross = a.dx * b.dy - a.dy * b.dx;
  final dot = a.dx * b.dx + a.dy * b.dy;
  return math.atan2(cross.abs(), dot);
}

// Signed heading change from a to b, radians (positive turns right on screen).
double _signedTurn(RallyVec a, RallyVec b) => math.atan2(a.dx * b.dy - a.dy * b.dx, a.dx * b.dx + a.dy * b.dy);

void main() {
  final track = RallyTrack.loopA;
  final len = track.length;

  test('track id lookup', () {
    expect(track.id, 'loop_a');
    expect(RallyTrack.byId('loop_a'), same(RallyTrack.loopA));
    expect(RallyTrack.byId('nope'), isNull);
    expect(track.boardSize, 14);
    expect(track.roadWidth, 2);
  });

  test('loop closes: the spline passes every waypoint and wraps without a gap', () {
    expect(track.waypoints.length, greaterThanOrEqualTo(8));
    for (final w in track.waypoints) {
      expect(track.distanceToCenterline(w.dx, w.dy), lessThan(1e-6), reason: '$w');
    }
    final a = track.pointAt(len - 1e-6);
    final b = track.pointAt(0);
    expect(_dist(a, b), lessThan(1e-4));
    // No jump anywhere: neighbors 0.05 apart in arc length are 0.05 apart in space.
    for (var s = 0.0; s < len; s += 0.05) {
      expect(_dist(track.pointAt(s), track.pointAt(s + 0.05)), inInclusiveRange(0.04, 0.05 + 1e-9), reason: 's=$s');
    }
  });

  test('the first waypoint is the start of progress', () {
    final p0 = track.pointAt(0);
    expect(p0.dx, closeTo(track.waypoints.first.dx, 1e-9));
    expect(p0.dy, closeTo(track.waypoints.first.dy, 1e-9));
  });

  test('centerline length is 34-40 tiles', () {
    expect(len, inInclusiveRange(34, 40));
  });

  test('minimum centerline radius is at least 1.6 tiles', () {
    var minR = double.infinity;
    for (var s = 0.0; s < len; s += 0.05) {
      final a = track.pointAt(s - 0.3);
      final b = track.pointAt(s);
      final c = track.pointAt(s + 0.3);
      final cross = ((b.dx - a.dx) * (c.dy - a.dy) - (b.dy - a.dy) * (c.dx - a.dx)).abs();
      if (cross < 1e-12) continue;
      final r = _dist(a, b) * _dist(b, c) * _dist(c, a) / (2 * cross);
      minR = math.min(minR, r);
    }
    expect(minR, greaterThanOrEqualTo(1.6));
  });

  test('tangentAt is a unit vector that turns smoothly (no per-segment jumps)', () {
    // At the 1.6 radius floor the heading turns at most 0.05 / 1.6 = 0.031 rad per 0.05 tile.
    for (var s = 0.0; s < len; s += 0.05) {
      final t = track.tangentAt(s);
      expect(math.sqrt(t.dx * t.dx + t.dy * t.dy), closeTo(1, 1e-9));
      expect(_angle(t, track.tangentAt(s + 0.05)), lessThan(0.05), reason: 's=$s');
    }
  });

  test('tangentAt points the way the road goes', () {
    for (var s = 0.0; s < len; s += 0.4) {
      final a = track.pointAt(s - 0.05);
      final b = track.pointAt(s + 0.05);
      final d = _dist(a, b);
      final dir = RallyVec((b.dx - a.dx) / d, (b.dy - a.dy) / d);
      expect(_angle(dir, track.tangentAt(s)), lessThan(0.05), reason: 's=$s');
    }
    // The cars wait on the left straight behind the start line: heading north.
    final t0 = track.tangentAt(len - 1);
    expect(t0.dx, closeTo(0, 1e-6));
    expect(t0.dy, closeTo(-1, 1e-6));
    // The top straight (just after the top-left bend) runs east.
    final t1 = track.tangentAt(3.9);
    expect(t1.dx, closeTo(1, 1e-3));
    expect(t1.dy, closeTo(0, 0.05));
  });

  test('pointAt wraps at 0 and one length', () {
    final p0 = track.pointAt(0);
    final pEnd = track.pointAt(len);
    expect(pEnd.dx, closeTo(p0.dx, 1e-9));
    expect(pEnd.dy, closeTo(p0.dy, 1e-9));
    final pNeg = track.pointAt(-1.5);
    final pPos = track.pointAt(len - 1.5);
    expect(pNeg.dx, closeTo(pPos.dx, 1e-9));
    expect(pNeg.dy, closeTo(pPos.dy, 1e-9));
  });

  test('nearestProgress(pointAt(p)) == p all the way around', () {
    for (var i = 0; i < 400; i++) {
      final p = len * i / 400 + 0.013;
      final q = track.pointAt(p);
      final back = track.nearestProgress(q.dx, q.dy);
      var diff = (back - p).abs();
      diff = math.min(diff, len - diff);
      expect(diff, lessThan(1e-6), reason: 'p=$p');
    }
  });

  test('progress is arc length and strictly increases along the loop', () {
    var last = -1.0;
    for (var s = 0.0; s < len - 0.1; s += 0.1) {
      final q = track.pointAt(s);
      final back = track.nearestProgress(q.dx, q.dy);
      expect(back, greaterThan(last), reason: 's=$s');
      last = back;
    }
    // Arc length: 0.1 of progress covers (just under) 0.1 tile of space.
    for (var s = 0.0; s < len; s += 0.5) {
      expect(_dist(track.pointAt(s), track.pointAt(s + 0.1)), closeTo(0.1, 0.002));
    }
  });

  test('the whole ribbon stays inside the 14x14 board', () {
    final half = track.roadWidth / 2;
    for (var s = 0.0; s < len; s += 0.05) {
      final p = track.pointAt(s);
      final t = track.tangentAt(s);
      for (final side in const [-1.0, 1.0]) {
        final x = p.dx + -t.dy * half * side;
        final y = p.dy + t.dx * half * side;
        expect(x, inInclusiveRange(0, 14), reason: 's=$s');
        expect(y, inInclusiveRange(0, 14), reason: 's=$s');
      }
    }
    for (final w in track.waypoints) {
      expect(w.dx, inInclusiveRange(half, 14 - half));
      expect(w.dy, inInclusiveRange(half, 14 - half));
    }
  });

  test('isOnRoad: true on the centerline, false 3 tiles off', () {
    for (var i = 0; i < 50; i++) {
      final q = track.pointAt(len * i / 50);
      expect(track.isOnRoad(q.dx, q.dy), isTrue);
    }
    // The start heads east along y = 1.7: three tiles above is off the board's road.
    expect(track.isOnRoad(4.0, 1.7 - 3), isFalse);
    // The middle of the board is far from every road.
    expect(track.isOnRoad(6.5, 6.5), isFalse);
  });

  test('lateralOffset is signed: positive to the right of the heading', () {
    // On the first straight the heading is east; right of east is +y (screen down).
    // (The spline's straight is flat to within about 0.01 tile.)
    expect(track.lateralOffset(4.0, 1.7), closeTo(0, 0.02));
    expect(track.lateralOffset(4.0, 2.2), closeTo(0.5, 0.02));
    expect(track.lateralOffset(4.0, 1.2), closeTo(-0.5, 0.02));
  });

  test('roadCells: the board cells the ribbon covers', () {
    final cells = track.roadCells;
    expect(cells.length, inInclusiveRange(40, 110));
    expect(cells.toSet().length, cells.length);
    for (final c in cells) {
      expect(track.isOnRoad(c.x + 0.5, c.y + 0.5), isTrue, reason: '$c');
    }
    // The first straight runs along y = 1.7, so cells (4,1) and (4,2) are road.
    expect(cells, contains(const RallyTile(4, 1)));
    expect(cells, contains(const RallyTile(4, 2)));
    expect(cells, isNot(contains(const RallyTile(6, 6))));
  });

  test('item counts and kinds', () {
    int count(RallyItemKind k) => track.items.where((i) => i.kind == k).length;
    expect(count(RallyItemKind.pad), 2);
    expect(count(RallyItemKind.bolt), 6);
    expect(count(RallyItemKind.shield), 1);
    expect(count(RallyItemKind.puddle), 2);
    expect(count(RallyItemKind.cone), 3);
    expect(track.items.length, 14);
  });

  test('every item sits on the road, inside the board', () {
    for (final i in track.items) {
      expect(i.progress, inInclusiveRange(0, len));
      expect(i.lateral.abs(), lessThanOrEqualTo(track.roadWidth / 2));
      final p = track.pointAt(i.progress);
      final t = track.tangentAt(i.progress);
      // Right of the heading is (-ty, tx).
      final x = p.dx + -t.dy * i.lateral;
      final y = p.dy + t.dx * i.lateral;
      expect(track.isOnRoad(x, y), isTrue, reason: '${i.kind} ${i.progress}');
      expect(x, inInclusiveRange(0, 14));
      expect(y, inInclusiveRange(0, 14));
      expect(track.lateralOffset(x, y), closeTo(i.lateral, 1e-3));
    }
  });

  test('the rabbit crosses on a straight', () {
    expect(track.rabbitProgress, inInclusiveRange(0, len));
    final a = track.tangentAt(track.rabbitProgress - 1);
    final b = track.tangentAt(track.rabbitProgress + 1);
    expect(_angle(a, b), lessThan(0.05));
  });

  test('every corner has a racing-line flag and sane data', () {
    expect(track.corners.length, 4);
    for (final c in track.corners) {
      expect(c.progress, inInclusiveRange(0, len));
      expect(RallyTurn.values, contains(c.turn));
      if (c.driftAllowed) {
        expect(c.holdSeconds, greaterThan(0));
      }
    }
    // At least one drift corner and one no-drift corner are authored.
    expect(track.corners.any((c) => c.driftAllowed), isTrue);
    expect(track.corners.any((c) => !c.driftAllowed), isTrue);
    // Ascending along the loop.
    for (var i = 1; i < track.corners.length; i++) {
      expect(track.corners[i].progress, greaterThan(track.corners[i - 1].progress));
    }
  });

  test('the four corners sit at the four largest turns', () {
    // Heading change over a 3-tile window around each progress, in degrees.
    double turnAt(double s) => _signedTurn(track.tangentAt(s - 1.5), track.tangentAt(s + 1.5)).abs() * 180 / math.pi;
    final samples = <double, double>{for (var s = 0.0; s < len; s += 0.25) s: turnAt(s)};
    double ringDist(double a, double b) {
      final d = (a - b).abs();
      return math.min(d, len - d);
    }

    // Pick the biggest turn, suppress 3 tiles either side, repeat four times.
    final peaks = <double>[];
    final left = Map<double, double>.of(samples);
    for (var k = 0; k < 4; k++) {
      final best = left.entries.reduce((a, b) => a.value >= b.value ? a : b);
      peaks.add(best.key);
      left.removeWhere((s, _) => ringDist(s, best.key) < 3);
    }
    final used = <int>{};
    for (final c in track.corners) {
      final near = [
        for (var i = 0; i < peaks.length; i++)
          if (ringDist(peaks[i], c.progress) <= 1.5) i,
      ];
      expect(near, isNotEmpty, reason: 'corner at ${c.progress} vs peaks $peaks');
      expect(used.contains(near.first), isFalse, reason: 'two corners at one turn');
      used.add(near.first);
    }
    // Each turn is a real corner: at least 60 degrees in the window.
    for (final p in peaks) {
      expect(samples[p]!, greaterThan(60));
    }
  });

  test('the left side keeps the mockup S-bend: right, left, right, two sign changes', () {
    // The S runs from the bottom straight's end to the foot of the left straight.
    final start = track.nearestProgress(4.8, 12.0);
    final end = track.nearestProgress(1.75, 8.2);
    expect(end, greaterThan(start));
    // Heading change over a 1-tile window, degrees (positive turns right on screen).
    double turnAt(double s) => _signedTurn(track.tangentAt(s - 0.5), track.tangentAt(s + 0.5)) * 180 / math.pi;
    final signs = <int>[];
    for (var s = start; s <= end; s += 0.1) {
      final t = turnAt(s);
      if (t.abs() < 8) continue; // a straight-ish stretch, no sign
      final sign = t > 0 ? 1 : -1;
      if (signs.isEmpty || signs.last != sign) signs.add(sign);
    }
    expect(signs, [1, -1, 1], reason: 'right bend, left bend, right bend');
    final changes = [for (var i = 1; i < signs.length; i++) signs[i] != signs[i - 1]].where((c) => c).length;
    expect(changes, 2);
  });

  test('the S-bend follows the mockup road midline within 0.4 tile', () {
    // Points on the approved mockup's road midline, left side (tile units).
    const mockMidline = [
      RallyVec(4.72, 11.47),
      RallyVec(4.38, 10.98),
      RallyVec(4.15, 10.43),
      RallyVec(4.01, 10.17),
      RallyVec(3.82, 9.93),
      RallyVec(3.57, 9.75),
      RallyVec(2.32, 9.46),
      RallyVec(2.14, 9.27),
    ];
    for (final q in mockMidline) {
      expect(track.distanceToCenterline(q.dx, q.dy), lessThan(0.4), reason: '$q');
    }
  });

  test('a gentle corner exists and is marked', () {
    final gentle = track.corners.where((c) => c.gentle).toList();
    expect(gentle, isNotEmpty);
    expect(gentle.every((c) => c.driftAllowed), isTrue);
    expect(track.corners.where((c) => !c.gentle), isNotEmpty);
  });

  test('Steer maps dx to sign', () {
    expect(Steer.left.sign, -1);
    expect(Steer.none.sign, 0);
    expect(Steer.right.sign, 1);
    expect(Steer.fromDx(-1), Steer.left);
    expect(Steer.fromDx(0), Steer.none);
    expect(Steer.fromDx(1), Steer.right);
    expect(Steer.fromDx(-5), Steer.left);
    expect(Steer.fromDx(7), Steer.right);
  });

  test('rules hold the plan numbers', () {
    expect(RallyRules.cruiseTilesPerSecond, 1.4);
    expect(RallyRules.boostSpeedFactor, 1.5);
    expect(RallyRules.driftHoldSeconds, 0.3);
    expect(RallyRules.driftTier1Seconds, 0.3);
    expect(RallyRules.driftTier2Seconds, 1.2);
    expect(RallyRules.lapsNormal, 5);
    expect(RallyRules.lapsKids, 3);
    expect(RallyRules.countdownSeconds, 3);
    expect(RallyRules.lastCallSeconds, 20);
    expect(RallyRules.hardStopSeconds, 150);
    expect(RallyRules.catchUpChargeFactor, 1.25);
  });
}
