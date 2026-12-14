import 'dart:ui' show BlendMode, Canvas, Offset, Paint, Path, PictureRecorder, Rect, Size;

import 'package:flutter_test/flutter_test.dart';
import 'package:rally_game/rally_game.dart';

import 'rally_paint_recorder.dart';

/// A canvas that records every draw call: its name and a signature of its geometry.
class _Rec implements Canvas {
  final List<String> names = [];
  final List<String> signatures = [];
  final List<double> ys = [];
  final List<(String, List<Object?>)> calls = [];

  @override
  dynamic noSuchMethod(Invocation invocation) {
    final name = invocation.memberName.toString();
    if (!name.contains('draw')) return null;
    names.add(name);
    calls.add((name, invocation.positionalArguments));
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
    test('has 12 to 25 items', () {
      expect(items.length, inInclusiveRange(12, 25));
      expect(items.length, 25, reason: 'none of the authored 25 is dropped by the road');
    });

    test('every item is inside the 14x14 board with a 0.5 tile margin', () {
      // The item's tile centre is tx + 0.5; a 0.5 margin keeps the whole tile off the board's rim,
      // so a tree never pokes out past a corner of the diamond.
      for (final i in items) {
        final cx = i.tx + 0.5;
        final cy = i.ty + 0.5;
        expect(cx, inInclusiveRange(1.0, 13.0), reason: '${i.kind} at ${i.tx},${i.ty}');
        expect(cy, inInclusiveRange(1.0, 13.0), reason: '${i.kind} at ${i.tx},${i.ty}');
      }
    });

    test('the verge is full enough: at least 4 lamps, 8 trees, 11 bushes and 2 critters', () {
      int count(RallySceneryKind k) => items.where((i) => i.kind == k).length;
      expect(count(RallySceneryKind.lamp), greaterThanOrEqualTo(4));
      expect(count(RallySceneryKind.tree), greaterThanOrEqualTo(8));
      expect(count(RallySceneryKind.flower), greaterThanOrEqualTo(11));
      expect(count(RallySceneryKind.critter), greaterThanOrEqualTo(2));
    });

    test('at least 6 bushes stand in the infield of the S-bend', () {
      bool infield(RallySceneryItem i) => i.tx >= 3 && i.tx <= 9 && i.ty >= 4 && i.ty <= 9;
      final bushes = items.where((i) => i.kind == RallySceneryKind.flower);
      expect(bushes.where(infield).length, greaterThanOrEqualTo(6));
    });

    test('trees and bushes spread over the infield and the outer ring', () {
      // Infield: tiles 3 to 9 across and 4 to 9 down is inside the S-bend; the rest is the outer ring.
      bool infield(RallySceneryItem i) => i.tx >= 3 && i.tx <= 9 && i.ty >= 4 && i.ty <= 9;
      final plants = items.where((i) => i.kind == RallySceneryKind.tree || i.kind == RallySceneryKind.flower);
      expect(plants.where(infield).length, greaterThanOrEqualTo(6));
      expect(plants.where((i) => !infield(i)).length, greaterThanOrEqualTo(6));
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
      expect(rec.ys.length, 6, reason: 'a bush is a fill and an outline');
      expect(rec.ys[0], lessThan(rec.ys[2]));
      expect(rec.ys[2], lessThan(rec.ys[4]));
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

    test('low detail draws no critters', () {
      const critter = RallySceneryItem(RallySceneryKind.critter, 5, 5);
      expect(_paint([critter], detail: RallyDetail.low).names, isEmpty);
      expect(_paint([critter]).names, isNotEmpty);
    });

    // City Rush's shapes: round ball trees on dark posts, half-dome bushes, ring-headed lamps with a glow.
    test('a tree is a round crown over a dark post, with an ink outline at normal detail', () {
      const tree = RallySceneryItem(RallySceneryKind.tree, 5, 6);
      final rec = _paint([tree]);
      final foot = _stage.project(5.5, 6.5);
      final tile = _stage.tileWidth;
      expect(rec.names, ['Symbol("drawLine")', 'Symbol("drawCircle")', 'Symbol("drawCircle")']);
      final post = rec.calls[0].$2;
      expect((post[0] as Offset).dy, closeTo(foot.dy, 0.01), reason: 'the post starts on the ground');
      final crown = rec.calls[1].$2;
      final centre = crown[0] as Offset;
      final radius = crown[1] as double;
      expect(centre.dy, lessThan(foot.dy - 0.4 * tile), reason: 'the crown sits well above the ground');
      expect(radius, inInclusiveRange(0.15 * tile, 0.3 * tile));
      expect(rec.calls[2].$2[1], closeTo(radius, 0.001), reason: 'the outline circles the crown');
      final low = _paint([tree], detail: RallyDetail.low);
      expect(low.names, ['Symbol("drawLine")', 'Symbol("drawCircle")']);
    });

    test('a bush is a half dome on the ground with an ink outline at normal detail', () {
      const bush = RallySceneryItem(RallySceneryKind.flower, 4, 4);
      final rec = _paint([bush]);
      final foot = _stage.project(4.5, 4.5);
      expect(rec.names, ['Symbol("drawPath")', 'Symbol("drawPath")']);
      final bounds = (rec.calls[0].$2[0] as Path).getBounds();
      expect(bounds.bottom, closeTo(foot.dy, 0.01), reason: 'the flat side is on the ground');
      expect(bounds.width, greaterThan(1.5 * bounds.height), reason: 'a half dome is wider than tall');
      expect(bounds.width, inInclusiveRange(0.2 * _stage.tileWidth, 0.5 * _stage.tileWidth));
      expect(_paint([bush], detail: RallyDetail.low).names, ['Symbol("drawPath")']);
    });

    test('a lamp is a dark post, a ring head, a gold centre and a glow', () {
      const lamp = RallySceneryItem(RallySceneryKind.lamp, 4, 1);
      final rec = _paint([lamp]);
      expect(rec.names, [
        'Symbol("drawCircle")', // the glow
        'Symbol("drawLine")', // the post
        'Symbol("drawCircle")', // the head
        'Symbol("drawCircle")', // the ring
        'Symbol("drawCircle")', // the gold centre
      ]);
      final low = _paint([lamp], detail: RallyDetail.low);
      expect(low.names, ['Symbol("drawLine")', 'Symbol("drawCircle")', 'Symbol("drawCircle")']);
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
      expect(_paint([a], minSum: 8).names.length, 2);
      expect(_paint([a], maxSum: 8).names, isEmpty);
      expect(_paint([a], minSum: 8.5).names, isEmpty);
      expect(_paint([a], maxSum: 8.5).names.length, 2);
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

  group('night glow', () {
    // City Rush's night flower set as literals (pink, cyan, gold, violet) and the trunk rim brown.
    const night = [0xFFFF7AC8, 0xFF7DF9FF, 0xFFFFE66D, 0xFFB388FF];
    const rimBrown = 0xFFC58A5A;
    const tree = RallySceneryItem(RallySceneryKind.tree, 5, 6);
    const bush = RallySceneryItem(RallySceneryKind.flower, 4, 4);

    RecordingCanvas glow(
      List<RallySceneryItem> list, {
      double time = 0,
      RallyDetail detail = RallyDetail.normal,
      double? minSum,
      double? maxSum,
    }) {
      final canvas = RecordingCanvas();
      paintRallySceneryGlow(canvas, _stage, list, time: time, detail: detail, minSum: minSum, maxSum: maxSum);
      return canvas;
    }

    test('a tree gets a sun-side trunk rim and four glowing flowers in the four night colors', () {
      final canvas = glow([tree]);
      expect(canvas.draws.length, 5);
      expect(canvas.draws[0].kind, RecKind.line);
      expect(canvas.draws[0].color, rimBrown);
      final flowers = canvas.draws.skip(1).toList();
      expect(flowers.map((d) => d.kind), everyElement(RecKind.circle));
      expect(flowers.map((d) => d.color).toSet(), night.toSet());
    });

    test('the trunk rim lies on the left (the sun side) of the post and runs up to the crown', () {
      final post = _Rec();
      paintRallyScenery(post, _stage, [tree]);
      final base = post.calls[0].$2[0] as Offset;
      final top = post.calls[0].$2[1] as Offset;
      final rim = glow([tree]).draws[0].bounds;
      expect(rim.center.dx, lessThan((base.dx + top.dx) / 2), reason: 'left of the post');
      expect(rim.bottom, closeTo(base.dy, 1.0));
      expect(rim.top, closeTo(top.dy, 1.0));
    });

    test('the flowers sit on the crown and stay on it as it sways', () {
      for (final time in [0.0, 0.6, 1.3, 2.9]) {
        final crown = _Rec();
        paintRallyScenery(crown, _stage, [tree], time: time);
        final centre = crown.calls[1].$2[0] as Offset;
        final radius = crown.calls[1].$2[1] as double;
        final flowers = glow([tree], time: time).draws.skip(1);
        for (final f in flowers) {
          final inner = (f.bounds.center - centre).distance + f.bounds.width / 2;
          expect(inner, lessThanOrEqualTo(radius), reason: 'time $time: a flower lies within the leaves');
        }
      }
    });

    test('a bush gets three glowing berries, each one circle with its halo, inside its dome', () {
      final canvas = glow([bush]);
      expect(canvas.draws.length, 3);
      expect(canvas.draws.map((d) => d.kind), everyElement(RecKind.circle));
      expect(night, contains(canvas.draws.first.color));
      final dome = _Rec();
      paintRallyScenery(dome, _stage, [bush]);
      final box = (dome.calls[0].$2[0] as Path).getBounds();
      for (final d in canvas.draws) {
        expect(d.bounds.left, greaterThanOrEqualTo(box.left - 0.01));
        expect(d.bounds.right, lessThanOrEqualTo(box.right + 0.01));
        expect(d.bounds.top, greaterThanOrEqualTo(box.top - 0.01));
        expect(d.bounds.bottom, lessThanOrEqualTo(box.bottom + 0.01));
      }
    });

    test('a flower or berry and its halo are one draw, as wide as the halo', () {
      final spots = rallyGlowSpots(_stage, tree);
      final drawn = glow([tree]).draws.skip(1).toList();
      expect(drawn.length, 4);
      for (var k = 0; k < 4; k++) {
        expect(drawn[k].bounds.width, closeTo(2 * spots[k].halo, 0.01), reason: 'flower $k');
      }
      final berries = rallyGlowSpots(_stage, bush);
      final bushDraws = glow([bush]).draws;
      for (var k = 0; k < 3; k++) {
        expect(bushDraws[k].bounds.width, closeTo(2 * berries[k].halo, 0.01), reason: 'berry $k');
      }
    });

    test('every halo lies inside its tree crown or its bush dome', () {
      final crown = _Rec();
      paintRallyScenery(crown, _stage, [tree]);
      final centre = crown.calls[1].$2[0] as Offset;
      final radius = crown.calls[1].$2[1] as double;
      // The scenery at time 0 sits at rallySway(0, seed), with the seed of tile 5,6 and variant 0.
      for (final s in rallyGlowSpots(_stage, tree, sway: rallySway(0, 5 * 31 + 6 * 7))) {
        expect((s.at - centre).distance + s.halo, lessThanOrEqualTo(radius + 0.01));
      }
      final dome = _Rec();
      paintRallyScenery(dome, _stage, [bush]);
      final box = (dome.calls[0].$2[0] as Path).getBounds();
      for (final s in rallyGlowSpots(_stage, bush)) {
        final ring = Rect.fromCircle(center: s.at, radius: s.halo);
        expect(box.inflate(0.01).contains(ring.topLeft) && box.inflate(0.01).contains(ring.bottomRight), isTrue);
      }
    });

    test('glow budget: 73 draws on the whole verge at normal detail (8 trees x 5, 11 bushes x 3), none at low', () {
      expect(rallyGlowBudget, 73);
      expect(glow(items).draws.length, 8 * 5 + 11 * 3);
      expect(glow(items).draws.length, lessThanOrEqualTo(rallyGlowBudget));
      expect(glow(items, detail: RallyDetail.low).draws, isEmpty);
    });

    test('the scenery layer itself stays within its 70 and 30', () {
      expect(_paint(items).names.length, lessThanOrEqualTo(70));
      expect(_paint(items, detail: RallyDetail.low).names.length, lessThanOrEqualTo(30));
    });

    test('lamps and critters have no glow flowers', () {
      final others = [
        for (final i in items)
          if (i.kind == RallySceneryKind.lamp || i.kind == RallySceneryKind.critter) i,
      ];
      expect(glow(others).draws, isEmpty);
    });

    test('the glow follows the clock like the sway, and a pinned clock sits at the still pose the halos use', () {
      expect(glow(items, time: 0.7).draws.map((d) => d.signature), isNot(glow(items).draws.map((d) => d.signature)));
      // rallySway at time 0 is sin(seed * 1.7), not 0, so the pinned pose is the one at sway(0, seed): compare to it.
      final seed = tree.tx * 31 + tree.ty * 7 + tree.variant;
      final pinned = rallyGlowSpots(_stage, tree, sway: rallySway(0, seed));
      final drawn = glow([tree]).draws.skip(1).map((d) => d.bounds.center).toList();
      for (var k = 0; k < pinned.length; k++) {
        expect((drawn[k] - pinned[k].at).distance, lessThan(0.01));
      }
    });

    test('minSum and maxSum split the glow so each item glows once', () {
      final all = glow(items).draws.map((d) => d.signature).toList();
      final head = glow(items, maxSum: 12).draws.map((d) => d.signature);
      final tail = glow(items, minSum: 12).draws.map((d) => d.signature);
      expect(head, isNotEmpty);
      expect(tail, isNotEmpty);
      expect([...head, ...tail], all);
    });

    test('every glow stays on the board', () {
      final top = _stage.project(0, 0).dy;
      final bottom = _stage.project(14, 14).dy;
      final left = _stage.project(0, 14).dx;
      final right = _stage.project(14, 0).dx;
      for (final d in glow(items).draws) {
        expect(d.bounds.top, greaterThanOrEqualTo(top));
        expect(d.bounds.bottom, lessThanOrEqualTo(bottom));
        expect(d.bounds.left, greaterThanOrEqualTo(left));
        expect(d.bounds.right, lessThanOrEqualTo(right));
      }
    });

    test(
      'the spots helper gives 4 halo spots for a tree, 3 for a bush, none for a lamp, with a halo past the flower',
      () {
        expect(rallyGlowSpots(_stage, tree).length, 4);
        expect(rallyGlowSpots(_stage, bush).length, 3);
        expect(rallyGlowSpots(_stage, const RallySceneryItem(RallySceneryKind.lamp, 3, 6)), isEmpty);
        for (final s in [...rallyGlowSpots(_stage, tree), ...rallyGlowSpots(_stage, bush)]) {
          expect(s.halo, greaterThan(2 * s.radius));
          expect(rallyGlowColors, contains(s.color));
        }
      },
    );

    testWidgets('the board painter draws the glow at normal detail, calm or not, and none at low', (tester) async {
      const size = Size(1920, 1080);
      int glowDraws(RallyDetail detail, {bool calm = false, double time = 1}) {
        final canvas = RecordingCanvas();
        RallyBoardPainter(
          view: RallyView(track: RallyTrack.loopA, time: time, cars: const []),
          looks: const {},
          detail: detail,
          lightTime: calm ? 0.0 : null,
        ).paint(canvas, size);
        return canvas.draws.where((d) => night.contains(d.color)).length;
      }

      expect(glowDraws(RallyDetail.normal), greaterThanOrEqualTo(8 * 4 + 11));
      expect(glowDraws(RallyDetail.low), 0);
      // Calm and effects off keep the glow (the flowers stay) without a flicker.
      expect(glowDraws(RallyDetail.normal, calm: true), greaterThanOrEqualTo(8 * 4 + 11));
    });

    testWidgets('calm keeps the halos still: the same glow draws at any time', (tester) async {
      List<String> glowSigs(double time, {required bool calm}) {
        final canvas = RecordingCanvas();
        RallyBoardPainter(
          view: RallyView(track: RallyTrack.loopA, time: time, cars: const []),
          looks: const {},
          lightTime: calm ? 0.0 : null,
        ).paint(canvas, const Size(1920, 1080));
        return [
          for (final d in canvas.draws)
            if (night.contains(d.color)) d.signature,
        ];
      }

      expect(glowSigs(1, calm: true), isNotEmpty);
      expect(glowSigs(1, calm: true), glowSigs(7.3, calm: true));
      expect(glowSigs(1, calm: false), isNot(glowSigs(7.3, calm: false)));
    });

    testWidgets('a glow picture still rasterizes after later sizes flush the shader cache', (tester) async {
      // The first picture's shaders are attached to its draws; forty more stage sizes (each with new halo keys)
      // push the cache past its 64-entry flush, and the first picture must still rasterize.
      final first = PictureRecorder();
      paintRallySceneryGlow(Canvas(first), _stage, [tree]);
      final picture = first.endRecording();
      for (var k = 0; k < 40; k++) {
        final later = PictureRecorder();
        paintRallySceneryGlow(Canvas(later), RallyStage.fit(Size(1000 + k * 13.0, 700 + k * 7.0)), items);
        later.endRecording();
      }
      final image = await tester.runAsync(() => picture.toImage(64, 64));
      expect(image, isNotNull);
      expect(image!.width, 64);
      image.dispose();
    });

    test('a farther glow is painted before a nearer sprite, so it never lies over it', () {
      // The tree on tile (5, 4) has sum 9 and the critter on (6, 5) has sum 11: the critter is nearer. Its sprite
      // (the first drawPath) must come after every lighten glow draw of the tree, whatever order the list is in.
      final rec = _Rec();
      paintRallyScenery(rec, _stage, [
        const RallySceneryItem(RallySceneryKind.critter, 6, 5),
        const RallySceneryItem(RallySceneryKind.tree, 5, 4, variant: 1),
      ], withGlow: true);
      var lastGlow = -1;
      var critterAt = -1;
      for (var i = 0; i < rec.calls.length; i++) {
        final (name, args) = rec.calls[i];
        for (final a in args) {
          if (a is Paint && a.blendMode == BlendMode.lighten) lastGlow = i;
        }
        if (name.contains('drawPath') && critterAt < 0) critterAt = i;
      }
      expect(lastGlow, greaterThanOrEqualTo(0), reason: 'the tree paints its glow');
      expect(critterAt, greaterThan(lastGlow), reason: 'the nearer critter paints after the farther glow');
    });
  });
}
