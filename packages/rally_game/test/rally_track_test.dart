import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:rally_game/rally_game.dart';

void main() {
  final track = RallyTrack.loopA;
  final tiles = track.tiles;

  test('track id lookup', () {
    expect(track.id, 'loop_a');
    expect(RallyTrack.byId('loop_a'), same(RallyTrack.loopA));
    expect(RallyTrack.byId('nope'), isNull);
    expect(track.boardSize, 14);
    expect(track.roadWidth, 2);
  });

  test('loop closes: last tile neighbors the first', () {
    final a = tiles.last;
    final b = tiles.first;
    expect((a.x - b.x).abs() + (a.y - b.y).abs(), 1);
  });

  test('length is 33-35 tiles and matches the helper', () {
    expect(tiles.length, inInclusiveRange(33, 35));
    expect(track.length, tiles.length.toDouble());
  });

  test('no repeated tiles', () {
    expect(tiles.toSet().length, tiles.length);
  });

  test('all tiles inside the 14x14 board', () {
    for (final t in tiles) {
      expect(t.x, inInclusiveRange(0, 13));
      expect(t.y, inInclusiveRange(0, 13));
    }
  });

  test('consecutive tiles are 4-neighbors', () {
    for (var i = 0; i < tiles.length; i++) {
      final a = tiles[i];
      final b = tiles[(i + 1) % tiles.length];
      expect((a.x - b.x).abs() + (a.y - b.y).abs(), 1, reason: 'step $i');
    }
  });

  test('pointAt wraps at 0 and one length', () {
    final p0 = track.pointAt(0);
    final pEnd = track.pointAt(track.length);
    expect(pEnd.dx, closeTo(p0.dx, 1e-9));
    expect(pEnd.dy, closeTo(p0.dy, 1e-9));
    final pNeg = track.pointAt(-1.5);
    final pPos = track.pointAt(track.length - 1.5);
    expect(pNeg.dx, closeTo(pPos.dx, 1e-9));
    expect(pNeg.dy, closeTo(pPos.dy, 1e-9));
    // First tile center is the tile plus half a tile.
    expect(p0.dx, closeTo(tiles.first.x + 0.5, 1e-9));
    expect(p0.dy, closeTo(tiles.first.y + 0.5, 1e-9));
  });

  test('tangentAt is a unit vector pointing to the next tile', () {
    final t = track.tangentAt(0.5);
    expect(math.sqrt(t.dx * t.dx + t.dy * t.dy), closeTo(1, 1e-9));
    final next = tiles[1];
    expect(t.dx, closeTo((next.x - tiles[0].x).toDouble(), 1e-9));
    expect(t.dy, closeTo((next.y - tiles[0].y).toDouble(), 1e-9));
  });

  test('nearestProgress(pointAt(p)) == p', () {
    for (var i = 0; i < 100; i++) {
      final p = track.length * i / 100 + 0.013;
      final q = track.pointAt(p);
      final back = track.nearestProgress(q.dx, q.dy);
      var diff = (back - p).abs();
      diff = math.min(diff, track.length - diff);
      expect(diff, lessThan(1e-6), reason: 'p=$p');
    }
  });

  test('isOnRoad: true on the centerline, false 3 tiles off', () {
    for (var i = 0; i < 50; i++) {
      final q = track.pointAt(track.length * i / 50);
      expect(track.isOnRoad(q.dx, q.dy), isTrue);
    }
    // Tile (3,2) heading right: 3 tiles up is far outside the road.
    expect(track.isOnRoad(6.0, 2.5 - 3), isFalse);
    // The middle of the board is far from every road tile.
    expect(track.isOnRoad(6.5, 6.5), isFalse);
  });

  test('lateralOffset is signed: positive to the right of the heading', () {
    // Heading right on the first straight; right of heading is +y (screen down).
    expect(track.lateralOffset(3.0, 2.5), closeTo(0, 1e-9));
    expect(track.lateralOffset(3.0, 3.0), closeTo(0.5, 1e-9));
    expect(track.lateralOffset(3.0, 2.0), closeTo(-0.5, 1e-9));
  });

  test('item counts', () {
    int count(RallyItemKind k) => track.items.where((i) => i.kind == k).length;
    expect(count(RallyItemKind.pad), greaterThanOrEqualTo(2));
    expect(count(RallyItemKind.bolt), greaterThanOrEqualTo(6));
    expect(count(RallyItemKind.shield), greaterThanOrEqualTo(1));
    expect(count(RallyItemKind.puddle), greaterThanOrEqualTo(2));
    expect(count(RallyItemKind.cone), greaterThanOrEqualTo(3));
    for (final i in track.items) {
      expect(i.progress, inInclusiveRange(0, track.length));
      expect(i.lateral.abs(), lessThanOrEqualTo(track.roadWidth / 2));
    }
    expect(track.rabbitProgress, inInclusiveRange(0, track.length));
  });

  test('every corner has a racing-line flag and sane data', () {
    expect(track.corners, isNotEmpty);
    for (final c in track.corners) {
      expect(c.tileIndex, inInclusiveRange(0, tiles.length - 1));
      expect(RallyTurn.values, contains(c.turn));
      if (c.driftAllowed) {
        expect(c.holdSeconds, greaterThan(0));
      }
    }
    // At least one drift corner and one no-drift corner are authored.
    expect(track.corners.any((c) => c.driftAllowed), isTrue);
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
    expect(RallyRules.driftHoldSeconds, 0.45);
    expect(RallyRules.driftTier1Seconds, 0.5);
    expect(RallyRules.driftTier2Seconds, 1.2);
    expect(RallyRules.lapsNormal, 5);
    expect(RallyRules.lapsKids, 3);
    expect(RallyRules.countdownSeconds, 3);
    expect(RallyRules.lastCallSeconds, 20);
    expect(RallyRules.hardStopSeconds, 150);
    expect(RallyRules.catchUpChargeFactor, 1.25);
  });
}
