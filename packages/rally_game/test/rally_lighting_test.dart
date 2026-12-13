import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' show ImageByteFormat;

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rally_game/rally_game.dart';
import 'package:toy_look/toy_look.dart';

import 'rally_paint_recorder.dart';

const _size = Size(1920, 1080);
final _stage = RallyStage.fit(_size);
final _items = rallyScenery(RallyTrack.loopA);
final _lamps = _items.where((i) => i.kind == RallySceneryKind.lamp).toList();

/// A canvas that keeps the stroke width of every path it draws.
class _Strokes implements Canvas {
  final widths = <double>[];

  @override
  Float64List getTransform() => Float64List.fromList([1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1]);

  @override
  dynamic noSuchMethod(Invocation invocation) {
    for (final a in invocation.positionalArguments) {
      if (a is Paint) widths.add(a.strokeWidth);
    }
    return null;
  }
}

/// A track with no items, so nothing on the board moves except the scenery.
final _bare = RallyTrack(
  id: 'bare',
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

List<String> _signatures(RallyBoardPainter painter) {
  final canvas = RecordingCanvas();
  painter.paint(canvas, _size);
  return [for (final d in canvas.draws) d.signature];
}

void main() {
  group('ground light pools', () {
    testWidgets('one image draw per frame, about 2 tiles across under each lamp', (tester) async {
      final pools = RallyLightPools();
      addTearDown(pools.dispose);
      final canvas = RecordingCanvas();
      pools.paint(canvas, _stage, _items);
      expect(canvas.count(RecKind.image), 1);
      final box = canvas.draws.single.bounds;
      final tile = _stage.tileWidth;
      expect(_lamps.length, 4);
      for (final lamp in _lamps) {
        final foot = _stage.project(lamp.tx + 0.5, lamp.ty + 0.5);
        expect(box.left, lessThanOrEqualTo(foot.dx - tile), reason: 'a pool reaches 1 tile left of the lamp');
        expect(box.right, greaterThanOrEqualTo(foot.dx + tile), reason: 'and 1 tile right');
        expect(box.contains(foot), isTrue);
      }
    });

    testWidgets('built once, reused across frames, rebuilt on a size change, disposed', (tester) async {
      final pools = RallyLightPools();
      expect(pools.builds, 0);
      expect(pools.image, isNull);
      pools.paint(RecordingCanvas(), _stage, _items);
      final first = pools.image!;
      for (var i = 0; i < 5; i++) {
        pools.paint(RecordingCanvas(), _stage, _items);
      }
      expect(pools.builds, 1, reason: 'six frames, one build');
      expect(identical(pools.image, first), isTrue);

      final other = RallyStage.fit(const Size(1280, 720));
      pools.paint(RecordingCanvas(), other, _items);
      expect(pools.builds, 2, reason: 'a new board size builds again');
      expect(first.debugDisposed, isTrue, reason: 'the old image is freed');

      final last = pools.image!;
      pools.dispose();
      expect(last.debugDisposed, isTrue);
      expect(pools.image, isNull);
    });

    testWidgets('a zero-size paint draws no image and builds nothing; a later real paint builds once', (tester) async {
      final pools = RallyLightPools();
      addTearDown(pools.dispose);
      for (final size in const [Size.zero, Size(800, 0)]) {
        final canvas = RecordingCanvas();
        pools.paint(canvas, RallyStage.fit(size), _items);
        expect(canvas.count(RecKind.image), 0, reason: '$size');
        expect(pools.builds, 0, reason: '$size');
        expect(pools.image, isNull, reason: '$size');
      }
      final canvas = RecordingCanvas();
      pools.paint(canvas, _stage, _items);
      pools.paint(RecordingCanvas(), _stage, _items);
      expect(canvas.count(RecKind.image), 1);
      expect(pools.builds, 1);
    });

    testWidgets('a scenery list with no lamp, tree or bush draws no image', (tester) async {
      final pools = RallyLightPools();
      addTearDown(pools.dispose);
      final canvas = RecordingCanvas();
      pools.paint(canvas, _stage, [
        for (final i in _items)
          if (i.kind == RallySceneryKind.critter) i,
      ]);
      expect(canvas.count(RecKind.image), 0);
    });

    testWidgets('the pool centre under a lamp is a warm gold at least half opaque', (tester) async {
      final pools = RallyLightPools();
      addTearDown(pools.dispose);
      final canvas = RecordingCanvas();
      pools.paint(canvas, _stage, _items);
      final box = canvas.draws.single.bounds;
      final image = pools.image!;
      final foot = _stage.project(_lamps.first.tx + 0.5, _lamps.first.ty + 0.5);
      final x = (foot.dx - box.left).round();
      final y = (foot.dy - box.top).round();
      final bytes = await tester.runAsync(() => image.toByteData());
      final pixel = (y * image.width + x) * 4;
      final rgba = bytes!.buffer.asUint8List();
      expect(rgba[pixel + 3], greaterThanOrEqualTo(128), reason: 'centre alpha of at least 0.5 (of 255)');
      expect(rgba[pixel], greaterThan(rgba[pixel + 2]), reason: 'warm: red above blue');
    });
  });

  group('night glow halos baked in the pool image', () {
    // City Rush's night flower set, written out as literals (pink, cyan, gold, violet).
    const night = [0xFFFF7AC8, 0xFF7DF9FF, 0xFFFFE66D, 0xFFB388FF];

    /// The straight RGBA pixels of the image the pools drew, and where its top left lies on the board.
    Future<({int Function(double, double, int) channel, Offset origin, int width, int height})> bake(
      WidgetTester tester,
      RallyLightPools pools, {
      RallyDetail detail = RallyDetail.normal,
      List<RallySceneryItem>? items,
    }) async {
      final canvas = RecordingCanvas();
      pools.paint(canvas, _stage, items ?? _items, detail: detail);
      final origin = canvas.draws.single.bounds.topLeft;
      final image = pools.image!;
      final bytes = await tester.runAsync(() => image.toByteData(format: ImageByteFormat.rawStraightRgba));
      final rgba = bytes!.buffer.asUint8List();
      int channel(double x, double y, int c) {
        final px = (x - origin.dx).round();
        final py = (y - origin.dy).round();
        if (px < 0 || py < 0 || px >= image.width || py >= image.height) return 0;
        return rgba[(py * image.width + px) * 4 + c];
      }

      return (channel: channel, origin: origin, width: image.width, height: image.height);
    }

    bool near(int Function(double, double, int) channel, double x, double y, int argb) {
      if (channel(x, y, 3) < 128) return false;
      // A halo near a lamp lies over its gold pool, so the tint is allowed to drift a little.
      return (channel(x, y, 0) - ((argb >> 16) & 0xFF)).abs() <= 45 &&
          (channel(x, y, 1) - ((argb >> 8) & 0xFF)).abs() <= 45 &&
          (channel(x, y, 2) - (argb & 0xFF)).abs() <= 45;
    }

    bool anyNear(int Function(double, double, int) channel, Rect window, int argb) {
      for (var y = window.top; y <= window.bottom; y += 1) {
        for (var x = window.left; x <= window.right; x += 1) {
          if (near(channel, x, y, argb)) return true;
        }
      }
      return false;
    }

    final trees = _items.where((i) => i.kind == RallySceneryKind.tree).toList();
    final bushes = _items.where((i) => i.kind == RallySceneryKind.flower).toList();

    testWidgets('under every tree crown the pool image holds a halo of each night flower color', (tester) async {
      final pools = RallyLightPools();
      addTearDown(pools.dispose);
      final baked = await bake(tester, pools);
      final tile = _stage.tileWidth;
      expect(trees.length, 8);
      for (final t in trees) {
        // The crown centre stands 0.62 tile (times the tree size) above the foot.
        final size = 1 + 0.12 * (t.variant % 3);
        final crown = _stage.project(t.tx + 0.5, t.ty + 0.5, 0.62 * size);
        final window = Rect.fromCenter(center: crown, width: 0.9 * tile, height: 0.9 * tile);
        // A neighbour's halo (a bush a tile away) may blend into one flower's spot, so three of the four show clean.
        final clean = night.where((colour) => anyNear(baked.channel, window, colour)).length;
        expect(clean, greaterThanOrEqualTo(3), reason: 'tree at ${t.tx},${t.ty} shows $clean of 4 halo colors');
      }
    });

    testWidgets('every bush has a tinted berry halo above its foot', (tester) async {
      final pools = RallyLightPools();
      addTearDown(pools.dispose);
      final baked = await bake(tester, pools);
      final tile = _stage.tileWidth;
      expect(bushes.length, 11);
      for (final b in bushes) {
        final foot = _stage.project(b.tx + 0.5, b.ty + 0.5);
        final window = Rect.fromLTRB(foot.dx - 0.3 * tile, foot.dy - 0.4 * tile, foot.dx + 0.3 * tile, foot.dy);
        final lit = night.any((colour) => anyNear(baked.channel, window, colour));
        expect(lit, isTrue, reason: 'bush at ${b.tx},${b.ty}');
      }
    });

    testWidgets('a halo spot is lit and tinted, bare ground in the image is clear', (tester) async {
      final pools = RallyLightPools();
      addTearDown(pools.dispose);
      final baked = await bake(tester, pools);
      final tile = _stage.tileWidth;
      final bare = _stage.project(12.5, 7.5);
      expect(baked.channel(bare.dx, bare.dy, 3), 0, reason: 'nothing glows on the bare grass at the right edge');
      final t = trees.first;
      final crown = _stage.project(t.tx + 0.5, t.ty + 0.5, 0.62 * (1 + 0.12 * (t.variant % 3)));
      var lit = 0;
      for (var y = crown.dy - 0.45 * tile; y < crown.dy + 0.45 * tile; y += 1) {
        for (var x = crown.dx - 0.45 * tile; x < crown.dx + 0.45 * tile; x += 1) {
          if (baked.channel(x, y, 3) > 20) lit++;
        }
      }
      expect(lit, greaterThan(150), reason: 'a tree crown holds a good patch of halo light');
    });

    testWidgets('the halos spill past the crown edge so the glow shows around the leaves', (tester) async {
      final pools = RallyLightPools();
      addTearDown(pools.dispose);
      final baked = await bake(tester, pools);
      final tile = _stage.tileWidth;
      final t = trees.first;
      final size = 1 + 0.12 * (t.variant % 3);
      final crown = _stage.project(t.tx + 0.5, t.ty + 0.5, 0.62 * size);
      final r = 0.2 * size * tile;
      var spill = 0;
      for (var a = 0.0; a < 6.28; a += 0.05) {
        // A ring just outside the crown circle.
        final x = crown.dx + 1.12 * r * math.cos(a);
        final y = crown.dy + 1.12 * r * math.sin(a);
        if (baked.channel(x, y, 3) > 20) spill++;
      }
      expect(spill, greaterThan(10), reason: 'light shows on the ring just outside the leaves');
    });

    testWidgets('the image stays inside the board, with no channel over 235', (tester) async {
      final pools = RallyLightPools();
      addTearDown(pools.dispose);
      final canvas = RecordingCanvas();
      pools.paint(canvas, _stage, _items);
      final box = canvas.draws.single.bounds;
      final tile = _stage.tileWidth;
      final top = _stage.project(0, 0).dy;
      final bottom = _stage.project(14, 14).dy;
      final left = _stage.project(0, 14).dx;
      final right = _stage.project(14, 0).dx;
      expect(box.top, greaterThanOrEqualTo(top - 0.25 * tile));
      expect(box.bottom, lessThanOrEqualTo(bottom + 0.25 * tile));
      expect(box.left, greaterThanOrEqualTo(left - 0.25 * tile));
      expect(box.right, lessThanOrEqualTo(right + 0.25 * tile));
      final image = pools.image!;
      final bytes = await tester.runAsync(() => image.toByteData());
      final rgba = bytes!.buffer.asUint8List();
      var most = 0;
      for (final v in rgba) {
        if (v > most) most = v;
      }
      expect(most, lessThanOrEqualTo(235), reason: 'light never washes to white');
    });

    testWidgets('the halos grow the image beyond the lamp pools alone', (tester) async {
      final lampsOnly = [
        for (final i in _items)
          if (i.kind == RallySceneryKind.lamp) i,
      ];
      final a = RallyLightPools();
      final b = RallyLightPools();
      addTearDown(a.dispose);
      addTearDown(b.dispose);
      a.paint(RecordingCanvas(), _stage, lampsOnly);
      b.paint(RecordingCanvas(), _stage, _items);
      expect(b.image!.width * b.image!.height, greaterThan(a.image!.width * a.image!.height));
    });

    testWidgets('at low detail no tree or bush halo is baked, the lamp pools still are', (tester) async {
      final pools = RallyLightPools();
      addTearDown(pools.dispose);
      final baked = await bake(tester, pools, detail: RallyDetail.low);
      final tile = _stage.tileWidth;
      for (final t in trees) {
        final size = 1 + 0.12 * (t.variant % 3);
        final crown = _stage.project(t.tx + 0.5, t.ty + 0.5, 0.62 * size);
        final window = Rect.fromCenter(center: crown, width: 0.9 * tile, height: 0.9 * tile);
        // Pink, cyan and violet only: a lamp's gold pool near a tree can look like the gold flower.
        for (final colour in [night[0], night[1], night[3]]) {
          expect(anyNear(baked.channel, window, colour), isFalse, reason: 'tree at ${t.tx},${t.ty}');
        }
      }
      final foot = _stage.project(_lamps.first.tx + 0.5, _lamps.first.ty + 0.5);
      expect(baked.channel(foot.dx, foot.dy, 3), greaterThanOrEqualTo(128), reason: 'the lamp pool is still there');
    });

    testWidgets('trees and bushes alone draw one image, built once and reused', (tester) async {
      final pools = RallyLightPools();
      addTearDown(pools.dispose);
      final plants = [
        for (final i in _items)
          if (i.kind == RallySceneryKind.tree || i.kind == RallySceneryKind.flower) i,
      ];
      final canvas = RecordingCanvas();
      pools.paint(canvas, _stage, plants);
      for (var k = 0; k < 4; k++) {
        pools.paint(RecordingCanvas(), _stage, plants);
      }
      expect(canvas.count(RecKind.image), 1);
      expect(pools.builds, 1);
    });

    testWidgets('the board painter bakes the halos once and draws no extra image', (tester) async {
      final pools = RallyLightPools();
      addTearDown(pools.dispose);
      final view = RallyView(track: RallyTrack.loopA, time: 1, cars: const []);
      for (var k = 0; k < 3; k++) {
        final canvas = RecordingCanvas();
        RallyBoardPainter(view: view, looks: const {}, pools: pools).paint(canvas, _size);
        expect(canvas.count(RecKind.image), 1);
      }
      expect(pools.builds, 1);
    });
  });

  group('board edge and shadows', () {
    test('the board edge is 2 paths, both below the board diamond', () {
      final canvas = RecordingCanvas();
      paintRallyBoardEdge(canvas, _stage);
      expect(canvas.paths, 2);
      expect(canvas.draws.length, 2);
      final corner = _stage.project(14, 14);
      for (final d in canvas.draws) {
        expect(d.bounds.bottom, greaterThan(corner.dy + 0.2 * _stage.tileWidth), reason: 'a thick slab, not a line');
      }
      expect(canvas.draws[0].color, isNot(canvas.draws[1].color), reason: 'two faces, two shades');
    });

    test('tree shadows are 1 path at normal detail, none at low or with no trees', () {
      final normal = RecordingCanvas();
      paintRallyTreeShadows(normal, _stage, _items);
      expect(normal.draws.length, 1);
      expect(normal.paths, 1);
      final low = RecordingCanvas();
      paintRallyTreeShadows(low, _stage, _items, detail: RallyDetail.low);
      expect(low.draws, isEmpty);
      final none = RecordingCanvas();
      paintRallyTreeShadows(none, _stage, [
        for (final i in _items)
          if (i.kind != RallySceneryKind.tree) i,
      ]);
      expect(none.draws, isEmpty);
    });

    test('the tree shadow path covers the ground under every tree', () {
      final canvas = RecordingCanvas();
      paintRallyTreeShadows(canvas, _stage, _items);
      final box = canvas.draws.single.bounds;
      for (final t in _items.where((i) => i.kind == RallySceneryKind.tree)) {
        expect(box.contains(_stage.project(t.tx + 0.5, t.ty + 0.5)), isTrue, reason: 'tree at ${t.tx},${t.ty}');
      }
    });
  });

  group('the board painter', () {
    testWidgets('lighting budget: 1 image draw, the edge 2 paths, the backdrop still first', (tester) async {
      final pools = RallyLightPools();
      addTearDown(pools.dispose);
      final view = RallyView(track: RallyTrack.loopA, time: 1, cars: const []);
      final canvas = RecordingCanvas();
      RallyBoardPainter(view: view, looks: const {}, pools: pools).paint(canvas, _size);
      expect(canvas.count(RecKind.image), 1);
      expect(canvas.draws.first.color, 0xFF241C5E);
      expect(canvas.draws.first.bounds, Offset.zero & _size);
      // The edge follows the backdrop at once: two paths before the grass checker.
      expect(canvas.draws[1].kind, RecKind.path);
      expect(canvas.draws[2].kind, RecKind.path);
      // The board is fitted to its content, so the edge lies where that stage puts it.
      final fitted = rallyFitTrack(_size, RallyTrack.loopA);
      expect(canvas.draws[1].bounds.bottom, greaterThan(fitted.project(14, 14).dy));
    });

    testWidgets('the pool image is drawn once even when the scenery is split around cars', (tester) async {
      final pools = RallyLightPools();
      addTearDown(pools.dispose);
      final cars = [
        for (var i = 0; i < 4; i++)
          RallyCarView(
            id: 'c$i',
            x: 3.5 + 2 * i,
            y: 2.5 + i,
            heading: 0.5,
            speed: 3,
            driftTier: 0,
            boostRemaining: 0,
            progress: i.toDouble(),
            lap: 0,
          ),
      ];
      final view = RallyView(track: RallyTrack.loopA, time: 1, cars: cars);
      final canvas = RecordingCanvas();
      RallyBoardPainter(view: view, looks: const {}, pools: pools).paint(canvas, _size);
      expect(canvas.count(RecKind.image), 1);
      expect(pools.builds, 1);
    });

    test('with no pools given the painter draws no image', () {
      final canvas = RecordingCanvas();
      RallyBoardPainter(
        view: RallyView(track: RallyTrack.loopA, time: 1, cars: const []),
        looks: const {},
      ).paint(canvas, _size);
      expect(canvas.count(RecKind.image), 0);
    });

    test('calm pins the sway and the lamp flicker; not calm lets them move', () {
      RallyBoardPainter at(double time, {required bool calm}) => RallyBoardPainter(
        view: RallyView(track: _bare, time: time, cars: const []),
        looks: const {},
        calm: calm,
      );
      expect(_signatures(at(0.7, calm: true)), _signatures(at(5.0, calm: true)));
      expect(_signatures(at(0.7, calm: false)), isNot(_signatures(at(5.0, calm: false))));
    });

    test('the car painter draws the accessory with the look it is given', () {
      final car = RallyCarView(
        id: 'a',
        x: 5.5,
        y: 5.5,
        heading: 0,
        speed: 0,
        driftTier: 0,
        boostRemaining: 0,
        progress: 0,
        lap: 0,
      );
      const body = RallyCarLook(body: Color(0xFF3060E0));
      List<double> widths(ToyLook? look) {
        final canvas = _Strokes();
        paintRallyCar(canvas, _stage, car, body, toyLook: look);
        return canvas.widths;
      }

      final tv = ToyLook.build(palette: ToyPalette.sunny, tv: true);
      final phone = ToyLook.build(palette: ToyPalette.sunny, tv: false);
      expect(widths(null), widths(tv), reason: 'no look given means the TV look, as before');
      expect(widths(phone), isNot(widths(tv)), reason: 'the accessory edge is the given look\'s outline width');
    });
  });

  group('wired to the host look', () {
    Widget app(Widget board, {ToyLook? look}) => Directionality(
      textDirection: TextDirection.ltr,
      child: look == null ? board : ToyLookScope(look: look, child: board),
    );

    RallyBoard board() => RallyBoard(
      frame: RallyFrame.of(RallyView(track: RallyTrack.loopA, time: 1, cars: const [])),
      context: (
        roster: const {},
        playerId: null,
        wholeMatch: true,
        padRects: const <Rect>[],
        hudRects: const <Rect>[],
        pxPerMm: 1.0,
        characters: const {},
      ),
    );

    RallyBoardPainter painter(WidgetTester tester) => tester
        .widgetList<CustomPaint>(find.byType(CustomPaint))
        .map((c) => c.painter)
        .whereType<RallyBoardPainter>()
        .single;

    Future<void> mount(WidgetTester tester, Widget w) async {
      tester.view.physicalSize = _size;
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(w);
    }

    testWidgets('the painter gets the look of the ToyLookScope', (tester) async {
      final look = ToyLook.build(palette: ToyPalette.sunny, tv: false);
      await mount(tester, app(board(), look: look));
      expect(painter(tester).toyLook, look);
      expect(painter(tester).calm, isFalse);
    });

    testWidgets('effects off makes it calm', (tester) async {
      final look = ToyLook.build(palette: ToyPalette.sunny, tv: true, effects: false);
      await mount(tester, app(board(), look: look));
      expect(painter(tester).calm, isTrue);
    });

    testWidgets('the system calm setting makes it calm', (tester) async {
      await mount(
        tester,
        MediaQuery(
          data: const MediaQueryData(disableAnimations: true),
          child: app(board(), look: ToyLook.build(palette: ToyPalette.sunny, tv: true)),
        ),
      );
      expect(painter(tester).calm, isTrue);
    });

    testWidgets('the pools belong to the board: one build over many frames, freed on unmount', (tester) async {
      final look = ToyLook.build(palette: ToyPalette.sunny, tv: true);
      await mount(tester, app(board(), look: look));
      final pools = painter(tester).pools!;
      await tester.pump();
      await tester.pump();
      expect(pools.builds, 1);
      final image = pools.image!;
      await tester.pumpWidget(const SizedBox());
      expect(image.debugDisposed, isTrue);
      expect(pools.image, isNull);
    });
  });
}
