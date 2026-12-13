import 'dart:ui' show Canvas, Offset, Paint, Path, Rect, Size;

import 'package:flutter_test/flutter_test.dart';
import 'package:rally_game/rally_game.dart';

/// A canvas that records every draw call: its name and a signature of its geometry.
class _Rec implements Canvas {
  final List<String> names = [];
  final List<String> signatures = [];
  final List<double> ys = [];

  @override
  dynamic noSuchMethod(Invocation invocation) {
    final name = invocation.memberName.toString();
    if (!name.contains('draw')) return null;
    names.add(name);
    final parts = <String>[name];
    double? y;
    for (final a in invocation.positionalArguments) {
      if (a is Offset) {
        parts.add('${a.dx.toStringAsFixed(3)},${a.dy.toStringAsFixed(3)}');
        y ??= a.dy;
      } else if (a is Path) {
        final b = a.getBounds();
        parts.add(
          '${b.left.toStringAsFixed(3)},${b.top.toStringAsFixed(3)},${b.right.toStringAsFixed(3)},${b.bottom.toStringAsFixed(3)}',
        );
        y ??= b.center.dy;
      } else if (a is Rect) {
        parts.add(a.toString());
        y ??= a.center.dy;
      } else if (a is double) {
        parts.add(a.toStringAsFixed(3));
      } else if (a is! Paint) {
        parts.add('$a');
      }
    }
    signatures.add(parts.join('|'));
    ys.add(y ?? 0);
    return null;
  }
}

final _stage = RallyStage.fit(const Size(1920, 1080));

_Rec _paint(
  List<RallySceneryItem> items, {
  double time = 0,
  RallyDetail detail = RallyDetail.normal,
  double? minSum,
  double? maxSum,
}) {
  final rec = _Rec();
  paintRallyScenery(rec, _stage, items, time: time, detail: detail, minSum: minSum, maxSum: maxSum);
  return rec;
}

void main() {
  final track = RallyTrack.loopA;
  final items = rallyScenery(track);
  final road = {for (final t in track.roadCells) (t.x, t.y)};

  group('placement list', () {
    test('has 12 to 24 items', () {
      expect(items.length, inInclusiveRange(12, 24));
      expect(items.length, 19, reason: 'none of the authored 19 is dropped by the road');
    });

    test('every item is inside the 14x14 board', () {
      for (final i in items) {
        expect(i.tx, inInclusiveRange(0, 13));
        expect(i.ty, inInclusiveRange(0, 13));
      }
    });

    test('no item stands on a road tile', () {
      for (final i in items) {
        expect(road.contains((i.tx, i.ty)), isFalse, reason: '${i.kind} at ${i.tx},${i.ty}');
      }
    });

    test('every item stands off the road: more than half the road width plus 0.3 tile from the centerline', () {
      // 1.0 half-width (a 2 tile road) plus 0.3 clearance, written out as a literal.
      const clear = 1.3;
      for (final i in items) {
        final d = track.distanceToCenterline(i.tx + 0.5, i.ty + 0.5);
        expect(d, greaterThanOrEqualTo(clear), reason: '${i.kind} at ${i.tx},${i.ty} is ${d.toStringAsFixed(2)} away');
      }
    });

    test('the road is 2 tiles wide, so the clearance above is 1.3', () {
      expect(track.roadWidth, 2);
    });

    test('no two items share a tile', () {
      expect({for (final i in items) (i.tx, i.ty)}.length, items.length);
    });

    test('uses all four kinds', () {
      expect({for (final i in items) i.kind}, RallySceneryKind.values.toSet());
    });

    test('is deterministic', () {
      final again = rallyScenery(RallyTrack.loopA);
      expect(again.length, items.length);
      for (var k = 0; k < items.length; k++) {
        expect(again[k].kind, items[k].kind);
        expect(again[k].tx, items[k].tx);
        expect(again[k].ty, items[k].ty);
        expect(again[k].variant, items[k].variant);
      }
    });

    test('another track never gets an item on its own road', () {
      final other = RallyTrack(
        id: 'other',
        // A square ring through the middle of the board: a different road.
        waypoints: const [
          RallyVec(4, 4),
          RallyVec(7, 3.5),
          RallyVec(10, 4),
          RallyVec(10.5, 7),
          RallyVec(10, 10),
          RallyVec(7, 10.5),
          RallyVec(4, 10),
          RallyVec(3.5, 7),
        ],
        items: const [],
        corners: const [],
        rabbitProgress: 0,
      );
      final list = rallyScenery(other);
      final blocked = {for (final t in other.roadCells) (t.x, t.y)};
      expect(blocked, isNotEmpty);
      expect(list, isNotEmpty);
      for (final i in list) {
        expect(blocked.contains((i.tx, i.ty)), isFalse);
      }
    });
  });

  group('painting', () {
    test('draws back to front by tx + ty', () {
      const back = RallySceneryItem(RallySceneryKind.flower, 3, 2);
      const front = RallySceneryItem(RallySceneryKind.flower, 9, 9);
      const middle = RallySceneryItem(RallySceneryKind.flower, 5, 6);
      final rec = _paint([front, back, middle]);
      expect(rec.ys.length, 3);
      expect(rec.ys[0], lessThan(rec.ys[1]));
      expect(rec.ys[1], lessThan(rec.ys[2]));
    });

    test('whole layer stays within 70 draws at normal detail', () {
      final rec = _paint(items);
      expect(rec.names.length, inInclusiveRange(1, 70));
    });

    test('low detail draws at most 30 and fewer than normal', () {
      final normal = _paint(items).names.length;
      final low = _paint(items, detail: RallyDetail.low).names.length;
      expect(low, lessThanOrEqualTo(30));
      expect(low, lessThan(normal));
    });

    test('low detail draws no critters and no glow', () {
      const critter = RallySceneryItem(RallySceneryKind.critter, 5, 5);
      const lamp = RallySceneryItem(RallySceneryKind.lamp, 4, 1);
      expect(_paint([critter], detail: RallyDetail.low).names, isEmpty);
      expect(_paint([critter]).names, isNotEmpty);
      final normalLamp = _paint([lamp]).names.length;
      final lowLamp = _paint([lamp], detail: RallyDetail.low).names.length;
      expect(lowLamp, normalLamp - 1);
    });

    test('minSum and maxSum split the layer so each item paints once', () {
      final all = _paint(items).signatures;
      final head = _paint(items, maxSum: 12).signatures;
      final tail = _paint(items, minSum: 12).signatures;
      expect(head, isNotEmpty);
      expect(tail, isNotEmpty);
      expect([...head, ...tail], all);
    });

    test('maxSum is exclusive and minSum is inclusive', () {
      const a = RallySceneryItem(RallySceneryKind.flower, 4, 4);
      expect(_paint([a], minSum: 8).names.length, 1);
      expect(_paint([a], maxSum: 8).names, isEmpty);
      expect(_paint([a], minSum: 8.5).names, isEmpty);
      expect(_paint([a], maxSum: 8.5).names.length, 1);
    });

    test('sway moves things with time at normal detail', () {
      expect(_paint(items).signatures, isNot(_paint(items, time: 0.7).signatures));
    });

    test('low detail does not change with time', () {
      expect(
        _paint(items, detail: RallyDetail.low).signatures,
        _paint(items, time: 0.7, detail: RallyDetail.low).signatures,
      );
    });
  });
}
