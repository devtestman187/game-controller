import 'dart:ui' show Canvas, Color, Paint, Path, Size;

import 'package:flutter_test/flutter_test.dart';
import 'package:rally_game/rally_game.dart';
import 'package:toy_look/toy_look.dart';

import 'rally_paint_recorder.dart';

final _stage = RallyStage.fit(const Size(1920, 1080));

/// Keeps every path drawn, with the color it was filled in.
class _PathCanvas implements Canvas {
  final paths = <({Path path, int color})>[];

  @override
  void drawPath(Path path, Paint paint) => paths.add((path: path, color: paint.color.toARGB32()));

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

/// A track with the loop A road and only [specs] as items.
RallyTrack _trackWith(List<RallyItemSpec> specs) => RallyTrack(
  id: 'probe',
  waypoints: RallyTrack.loopA.waypoints,
  items: specs,
  corners: const [],
  rabbitProgress: RallyTrack.loopA.rabbitProgress,
);

/// The road point [ahead] tiles along loop A's heading at [progress] (arc length) and [right] tiles
/// to the right of it, read from the track's own spline.
({double x, double y}) _roadAt(double progress, double ahead, double right) {
  final p = RallyTrack.loopA.pointAt(progress);
  final t = RallyTrack.loopA.tangentAt(progress);
  return (x: p.dx + t.dx * ahead - t.dy * right, y: p.dy + t.dy * ahead + t.dx * right);
}

RallyCarView _car(String id, {List<int> taken = const []}) => RallyCarView(
  id: id,
  x: 7.5,
  y: 2.5,
  heading: 0,
  speed: 3,
  driftTier: 0,
  boostRemaining: 0,
  progress: 5,
  lap: 0,
  takenItems: taken,
);

RecordingCanvas _paint(RallyView view, {RallyDetail detail = RallyDetail.normal, bool daylight = false}) {
  final canvas = RecordingCanvas();
  paintRallyItems(canvas, _stage, view, detail: detail, time: 1.5, daylight: daylight);
  return canvas;
}

RallyView _oneItem(RallyItemKind kind, {List<RallyCarView> cars = const [], double progress = 1, double lateral = 0}) =>
    RallyView(track: _trackWith([RallyItemSpec(kind, progress, lateral)]), time: 1.5, cars: cars);

void main() {
  // Path counts per kind, written from the design: pad = plate, outline, chevron; bolt = bolt and
  // outline (plus a shadow oval); shield = shield, outline, shine; puddle = water and shine;
  // cone = foot, body, stripe, outline.
  const normalPaths = {
    RallyItemKind.pad: 3,
    RallyItemKind.bolt: 2,
    RallyItemKind.shield: 3,
    RallyItemKind.puddle: 2,
    RallyItemKind.cone: 4,
  };
  const lowPaths = {
    RallyItemKind.pad: 2,
    RallyItemKind.bolt: 1,
    RallyItemKind.shield: 1,
    RallyItemKind.puddle: 1,
    RallyItemKind.cone: 2,
  };

  group('path counts per kind', () {
    for (final kind in RallyItemKind.values) {
      test('${kind.name} at normal detail', () {
        expect(_paint(_oneItem(kind)).paths, normalPaths[kind]);
      });
      test('${kind.name} at low detail', () {
        expect(_paint(_oneItem(kind), detail: RallyDetail.low).paths, lowPaths[kind]);
      });
    }
  });

  test('a view with no items and no rabbit draws nothing', () {
    final view = RallyView(track: _trackWith(const []), time: 1, cars: const []);
    expect(_paint(view).draws, isEmpty);
  });

  test('an item sits at its spot on the road: bolt at progress 1, 0.5 tiles left of the heading', () {
    // Progress 1 on loop A's spline; lateral -0.5 is half a tile to the left of the heading.
    final canvas = _paint(_oneItem(RallyItemKind.bolt, lateral: -0.5));
    final spot = _roadAt(1, 0, -0.5);
    final at = _stage.project(spot.x, spot.y);
    final bolt = canvas.draws.firstWhere((d) => d.kind == RecKind.path).bounds.center;
    expect((bolt.dx - at.dx).abs(), lessThan(4));
    // The bolt floats above the road, so it is drawn higher on screen than its spot.
    expect(bolt.dy, lessThan(at.dy));
  });

  group('taken items', () {
    test('a bolt no car has taken is drawn', () {
      expect(_paint(_oneItem(RallyItemKind.bolt, cars: [_car('a'), _car('b')])).paths, 2);
    });
    test('a bolt every car has taken is not drawn', () {
      final view = _oneItem(
        RallyItemKind.bolt,
        cars: [
          _car('a', taken: [0]),
          _car('b', taken: [0]),
        ],
      );
      expect(_paint(view).draws, isEmpty);
    });
    test('a bolt only one car has taken is still drawn for the others', () {
      final view = _oneItem(
        RallyItemKind.bolt,
        cars: [
          _car('a', taken: [0]),
          _car('b'),
        ],
      );
      expect(_paint(view).paths, 2);
    });
    test('a shield and a cone that every car took are not drawn', () {
      for (final kind in [RallyItemKind.shield, RallyItemKind.cone]) {
        final view = _oneItem(
          kind,
          cars: [
            _car('a', taken: [0]),
          ],
        );
        expect(_paint(view).draws, isEmpty, reason: kind.name);
      }
    });
    test('a pad and a puddle are drawn even when an index says taken', () {
      for (final kind in [RallyItemKind.pad, RallyItemKind.puddle]) {
        final view = _oneItem(
          kind,
          cars: [
            _car('a', taken: [0]),
          ],
        );
        expect(_paint(view).paths, normalPaths[kind], reason: kind.name);
      }
    });
    test('only the taken index is hidden', () {
      final track = _trackWith(const [RallyItemSpec(RallyItemKind.bolt, 1), RallyItemSpec(RallyItemKind.bolt, 6)]);
      final view = RallyView(
        track: track,
        time: 1,
        cars: [
          _car('a', taken: [1]),
        ],
      );
      expect(_paint(view).paths, 2);
    });
  });

  group('the rabbit', () {
    RallyView rabbitView({double warning = 0, bool active = false}) => RallyView(
      track: _trackWith(const []),
      time: 1.5,
      cars: const [],
      rabbitWarningRemaining: warning,
      rabbitActive: active,
    );

    test('the warning is two paths at normal and one at low, and sits where the rabbit crosses', () {
      final normal = _paint(rabbitView(warning: 1.0));
      expect(normal.paths, 2);
      expect(_paint(rabbitView(warning: 1.0), detail: RallyDetail.low).paths, 1);
      // The rabbit crosses the left straight (x = 1.7, heading up), 1.57 tiles
      // before the start line at (1.7, 3.7): (1.7, 5.27).
      final at = _stage.project(1.7, 5.27);
      final band = normal.draws.first.bounds.center;
      expect((band.dx - at.dx).abs(), lessThan(1));
      expect((band.dy - at.dy).abs(), lessThan(1));
    });

    test('the warning is drawn for the whole 1.5 s and not at 0', () {
      expect(_paint(rabbitView(warning: 1.5)).paths, 2);
      expect(_paint(rabbitView(warning: 0.01)).paths, 2);
      expect(_paint(rabbitView()).draws, isEmpty);
    });

    test('the rabbit itself is drawn only while it crosses', () {
      expect(_paint(rabbitView(active: true)).paths, 2);
      expect(_paint(rabbitView(active: true), detail: RallyDetail.low).paths, 1);
    });

    test('warning and rabbit together add up', () {
      expect(_paint(rabbitView(warning: 0.5, active: true)).paths, 4);
    });
  });

  test('the pad draws a block arrow that points along the road: wide head ahead, narrow shaft behind', () {
    // The pad sits at progress 1 on loop A's spline; "ahead" is along the heading there and "right"
    // is to its right, both read from the track's own geometry.
    final canvas = _PathCanvas();
    paintRallyItems(canvas, _stage, _oneItem(RallyItemKind.pad), time: 1.5);
    final arrow = canvas.paths.where((p) => p.color == argb(CityPalette.paper)).single.path;
    bool at(double u, double v) {
      final s = _roadAt(1, u, v);
      return arrow.contains(_stage.project(s.x, s.y));
    }

    // On the axis: head tip, head middle, shaft.
    expect(at(0.3, 0), isTrue, reason: 'tip');
    expect(at(0.1, 0), isTrue, reason: 'head');
    expect(at(-0.3, 0), isTrue, reason: 'shaft');
    // Beside the axis: inside the wide head, outside the narrow tip and the narrow shaft.
    for (final side in const [-1.0, 1.0]) {
      expect(at(0.1, 0.2 * side), isTrue, reason: 'head wing $side');
      expect(at(0.3, 0.2 * side), isFalse, reason: 'beside the tip $side');
      expect(at(-0.1, 0.2 * side), isFalse, reason: 'beside the shaft $side');
      expect(at(-0.3, 0.2 * side), isFalse, reason: 'beside the shaft end $side');
    }
  });

  group('car size', () {
    RecordingCanvas paintAt(RallyView view, double size, {RallyDetail detail = RallyDetail.normal}) {
      final canvas = RecordingCanvas();
      paintRallyItems(canvas, _stage, view, detail: detail, time: 1.5, carSize: size);
      return canvas;
    }

    test('at 0.5 the rabbit is drawn half as long, on the same crossing', () {
      final view = RallyView(track: _trackWith(const []), time: 1.5, cars: const [], rabbitActive: true);
      final full = paintAt(view, 1).draws.first.bounds;
      final half = paintAt(view, 0.5).draws.first.bounds;
      expect(half.width, closeTo(full.width / 2, 0.5));
      expect(half.height, closeTo(full.height / 2, 0.5));
      // The feet stay on the crossing: the bottom of the body moves by the hop only, never by the size.
      expect(paintAt(view, 0.5).paths, 2);
    });

    test('at 0.5 the warning stripe is half as long about the same crossing point', () {
      final view = RallyView(track: _trackWith(const []), time: 1.5, cars: const [], rabbitWarningRemaining: 1);
      final full = paintAt(view, 1).draws.first.bounds;
      final half = paintAt(view, 0.5).draws.first.bounds;
      expect(half.width, closeTo(full.width / 2, 0.5));
      expect(half.height, closeTo(full.height / 2, 0.5));
      expect((half.center.dx - full.center.dx).abs(), lessThan(0.5));
      expect((half.center.dy - full.center.dy).abs(), lessThan(0.5));
    });

    test('at 0.5 a pad footprint is half as big and stays in place', () {
      final full = paintAt(_oneItem(RallyItemKind.pad), 1).draws.first.bounds;
      final half = paintAt(_oneItem(RallyItemKind.pad), 0.5).draws.first.bounds;
      expect(half.width, closeTo(full.width / 2, 0.5));
      expect(half.height, closeTo(full.height / 2, 0.5));
      expect((half.center.dx - full.center.dx).abs(), lessThan(0.5));
      expect((half.center.dy - full.center.dy).abs(), lessThan(0.5));
    });

    test('at 0.5 a cone footprint is half as big and stays in place', () {
      RecDraw foot(double size) =>
          paintAt(_oneItem(RallyItemKind.cone), size).draws.firstWhere((d) => d.color == argb(CityPalette.woodDark));
      final full = foot(1).bounds;
      final half = foot(0.5).bounds;
      expect(half.width, closeTo(full.width / 2, 0.5));
      expect(half.height, closeTo(full.height / 2, 0.5));
      expect((half.center.dx - full.center.dx).abs(), lessThan(0.5));
      expect((half.center.dy - full.center.dy).abs(), lessThan(0.5));
    });

    test('path budgets do not change with the size', () {
      for (final kind in RallyItemKind.values) {
        expect(paintAt(_oneItem(kind), 0.5).paths, normalPaths[kind], reason: kind.name);
        expect(paintAt(_oneItem(kind), 0.5, detail: RallyDetail.low).paths, lowPaths[kind], reason: kind.name);
      }
    });
  });

  group('colors', () {
    test('a bolt is gold and a cone is orange, from the toy palette', () {
      final bolt = _paint(_oneItem(RallyItemKind.bolt)).draws.firstWhere((d) => d.kind == RecKind.path);
      expect(bolt.color, argb(CityPalette.gold));
      final cone = _paint(_oneItem(RallyItemKind.cone)).draws.where((d) => d.kind == RecKind.path).map((d) => d.color);
      expect(cone, contains(argb(CityPalette.warn)));
    });

    test('an item shadow is City\'s navy at night (55%) and its violet by day', () {
      // City's kit: ToyLight.nightTreeShadow is 0x8C121E4E (55%), ToyLight.shadowViolet is 0x593B3A8C.
      List<int> ovals(RecordingCanvas c) => [
        for (final d in c.draws)
          if (d.kind == RecKind.oval) d.color,
      ];
      expect(ovals(_paint(_oneItem(RallyItemKind.bolt))), [0x8C121E4E]);
      expect(ovals(_paint(_oneItem(RallyItemKind.bolt), daylight: true)), [0x593B3A8C]);
    });
  });

  group('on the board', () {
    test('the board draws the edge, the track, the tree shadows, then the items, then the cars', () {
      final cars = [_car('a'), _car('b')];
      final view = RallyView(track: RallyTrack.loopA, time: 1.5, cars: cars, rabbitWarningRemaining: 1);
      final looks = {for (final c in cars) c.id: const RallyCarLook(body: Color(0xFF3060E0))};
      final board = RecordingCanvas();
      RallyBoardPainter(view: view, looks: looks).paint(board, const Size(1920, 1080));

      // The board is fitted to its content below the pill row.
      final stage = rallyFitTrack(const Size(1920, 1080), view.track);
      final track = RecordingCanvas();
      paintRallyTrack(track, stage, view.track, cars: view.cars, time: 1.5);
      final edge = RecordingCanvas();
      paintRallyBoardEdge(edge, stage);
      final shadows = RecordingCanvas();
      paintRallyTreeShadows(shadows, stage, rallyScenery(view.track));
      final items = RecordingCanvas();
      paintRallyItems(items, stage, view, time: 1.5);
      final oneCar = RecordingCanvas();
      paintRallyCar(oneCar, stage, cars.first, looks['a']!, time: 1.5);

      List<String> sig(RecordingCanvas c) => [for (final d in c.draws) d.signature];
      // The first call is the backdrop fill (rally_backdrop_test pins it); the board edge follows it.
      final all = sig(board).sublist(1);
      final e = sig(edge);
      final t = sig(track);
      final s = sig(shadows);
      final i = sig(items);
      expect(i, isNotEmpty);
      expect(all.sublist(0, e.length), e, reason: 'the edge comes first');
      expect(all.sublist(e.length, e.length + t.length), t, reason: 'the track follows the edge');
      final afterTrack = e.length + t.length;
      expect(all.sublist(afterTrack, afterTrack + s.length), s, reason: 'then the tree shadows on the ground');
      final itemsAt = afterTrack + s.length;
      expect(all.sublist(itemsAt, itemsAt + i.length), i, reason: 'the items come right after');
      final carSig = sig(oneCar).first;
      expect(all.indexOf(carSig, itemsAt + i.length), greaterThan(-1), reason: 'the cars come after the items');
    });
  });
}
