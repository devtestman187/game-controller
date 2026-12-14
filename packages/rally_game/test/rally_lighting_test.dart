import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' show ImageByteFormat, PictureRecorder;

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

  group('the ground pool image holds the lamps only', () {
    testWidgets('trees and bushes alone draw no image', (tester) async {
      final pools = RallyLightPools();
      addTearDown(pools.dispose);
      final canvas = RecordingCanvas();
      pools.paint(canvas, _stage, [
        for (final i in _items)
          if (i.kind == RallySceneryKind.tree || i.kind == RallySceneryKind.flower) i,
      ]);
      expect(canvas.count(RecKind.image), 0);
      expect(pools.builds, 0);
    });

    testWidgets('the image is the size of the lamp pools, whatever trees and bushes stand about', (tester) async {
      final lampsOnly = RallyLightPools();
      final all = RallyLightPools();
      addTearDown(lampsOnly.dispose);
      addTearDown(all.dispose);
      final a = RecordingCanvas();
      final b = RecordingCanvas();
      lampsOnly.paint(a, _stage, _lamps);
      all.paint(b, _stage, _items);
      expect(b.draws.single.bounds, a.draws.single.bounds);
      expect(all.image!.width, lampsOnly.image!.width);
      expect(all.image!.height, lampsOnly.image!.height);
    });

    testWidgets('the cache key ignores trees and bushes: adding them does not rebuild', (tester) async {
      final pools = RallyLightPools();
      addTearDown(pools.dispose);
      pools.paint(RecordingCanvas(), _stage, _lamps);
      pools.paint(RecordingCanvas(), _stage, _items);
      expect(pools.builds, 1);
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
  });

  group('night halos drawn live over the crown', () {
    final trees = _items.where((i) => i.kind == RallySceneryKind.tree).toList();
    final bushes = _items.where((i) => i.kind == RallySceneryKind.flower).toList();
    final plants = [...trees, ...bushes];
    final width = _size.width.toInt();

    /// The straight RGBA pixels of [list] drawn on the night backdrop at the still pose, with the glow on or off.
    Future<Uint8List> render(
      WidgetTester tester,
      List<RallySceneryItem> list, {
      bool glow = true,
      int glowCalls = 1,
      RallyDetail detail = RallyDetail.normal,
    }) async {
      final recorder = PictureRecorder();
      final canvas = Canvas(recorder);
      canvas.drawRect(Offset.zero & _size, Paint()..color = const Color(0xFF241C5E));
      paintRallyScenery(canvas, _stage, list, detail: detail);
      if (glow) {
        for (var k = 0; k < glowCalls; k++) {
          paintRallySceneryGlow(canvas, _stage, list, detail: detail);
        }
      }
      final picture = recorder.endRecording();
      final image = picture.toImageSync(width, _size.height.toInt());
      picture.dispose();
      final bytes = await tester.runAsync(() => image.toByteData(format: ImageByteFormat.rawStraightRgba));
      image.dispose();
      return bytes!.buffer.asUint8List();
    }

    int at(Uint8List pixels, Offset p, int channel) => pixels[(p.dy.round() * width + p.dx.round()) * 4 + channel];

    int strongest(Color c) {
      final v = [(c.r * 255).round(), (c.g * 255).round(), (c.b * 255).round()];
      return v.indexOf(v.reduce(math.max));
    }

    int sway0(RallySceneryItem i) => i.tx * 31 + i.ty * 7 + i.variant;

    void expectHalosOver(Uint8List on, Uint8List off, List<RallyGlowSpot> spots) {
      for (final s in spots) {
        // 1.5 flower radii from the flower's centre: past the dot, inside the halo.
        final p = s.at + Offset(1.5 * s.radius, 0);
        final c = strongest(s.color);
        final lift = at(on, p, c) - at(off, p, c);
        expect(lift, greaterThanOrEqualTo(40), reason: 'flower ${s.color}: strongest channel $c lifts $lift');
        final target = [(s.color.r * 255).round(), (s.color.g * 255).round(), (s.color.b * 255).round()];
        var near = 0;
        var far = 0;
        for (var k = 0; k < 3; k++) {
          near += (at(on, p, k) - target[k]).abs();
          far += (at(off, p, k) - target[k]).abs();
        }
        expect(near, lessThan(far), reason: 'the pixel moves toward the flower color');
      }
    }

    testWidgets('each tree shows a halo past its flowers, at least +40 in the flower\'s strongest channel', (
      tester,
    ) async {
      final on = await render(tester, trees);
      final off = await render(tester, trees, glow: false);
      expect(trees.length, 8);
      for (final t in trees) {
        expectHalosOver(on, off, rallyGlowSpots(_stage, t, sway: rallySway(0, sway0(t))));
      }
    });

    testWidgets('each bush shows a berry halo the same way', (tester) async {
      final on = await render(tester, bushes);
      final off = await render(tester, bushes, glow: false);
      expect(bushes.length, 11);
      for (final b in bushes) {
        expectHalosOver(on, off, rallyGlowSpots(_stage, b));
      }
    });

    testWidgets('every changed pixel lies inside its tree or bush sprite box', (tester) async {
      final on = await render(tester, plants);
      final off = await render(tester, plants, glow: false);
      final tile = _stage.tileWidth;
      // A sprite box: everything the item draws, plus the trunk rim's width.
      final boxes = <Rect>[];
      for (final i in plants) {
        final rec = RecordingCanvas();
        paintRallyScenery(rec, _stage, [i]);
        boxes.add(rec.draws.map((d) => d.bounds).reduce((a, b) => a.expandToInclude(b)).inflate(0.05 * tile));
      }
      var outside = 0;
      for (var y = 0; y < _size.height; y++) {
        for (var x = 0; x < width; x++) {
          final o = (y * width + x) * 4;
          if (on[o] == off[o] && on[o + 1] == off[o + 1] && on[o + 2] == off[o + 2]) continue;
          final p = Offset(x + 0.5, y + 0.5);
          if (!boxes.any((b) => b.contains(p))) outside++;
        }
      }
      expect(outside, 0, reason: '$outside changed pixels fall outside every sprite box');
    });

    testWidgets('no channel is over 235 anywhere in the trees and bushes with their halos', (tester) async {
      final on = await render(tester, plants);
      var most = 0;
      for (var o = 0; o < on.length; o += 4) {
        most = math.max(most, math.max(on[o], math.max(on[o + 1], on[o + 2])));
      }
      expect(most, lessThanOrEqualTo(235), reason: 'light never washes to white');
    });

    testWidgets('overlapping halos do not add up: drawing the glow twice changes nothing', (tester) async {
      final once = await render(tester, plants);
      final twice = await render(tester, plants, glowCalls: 2);
      // The trunk rim is an ordinary line, whose soft edge does build up on a second pass: leave it out.
      final rim = RecordingCanvas();
      paintRallySceneryGlow(rim, _stage, trees);
      final rims = [
        for (final d in rim.draws)
          if (d.kind == RecKind.line) d.bounds.inflate(3),
      ];
      var differ = 0;
      final first = <String>[];
      for (var y = 0; y < _size.height; y++) {
        for (var x = 0; x < width; x++) {
          final o = (y * width + x) * 4;
          // Within 4 levels is rounding at an edge; adding up would be tens of levels.
          if ((once[o] - twice[o]).abs() <= 4 &&
              (once[o + 1] - twice[o + 1]).abs() <= 4 &&
              (once[o + 2] - twice[o + 2]).abs() <= 4) {
            continue;
          }
          if (!rims.any((r) => r.contains(Offset(x + 0.5, y + 0.5)))) {
            differ++;
            if (first.length < 6) first.add('($x,$y) ${once.sublist(o, o + 3)} -> ${twice.sublist(o, o + 3)}');
          }
        }
      }
      expect(differ, 0, reason: 'a second pass over the first adds nothing; first changes: $first');
    });

    testWidgets('at low detail no halo is drawn', (tester) async {
      final on = await render(tester, plants, detail: RallyDetail.low);
      final off = await render(tester, plants, glow: false, detail: RallyDetail.low);
      var differ = 0;
      for (var k = 0; k < on.length; k++) {
        if (on[k] != off[k]) differ++;
      }
      expect(differ, 0);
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
        lightTime: calm ? 0.0 : null,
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
      expect(painter(tester).lightTime, 1.0, reason: 'the sim time is 1, and the light clock follows it');
    });

    testWidgets('effects off makes it calm', (tester) async {
      final look = ToyLook.build(palette: ToyPalette.sunny, tv: true, effects: false);
      await mount(tester, app(board(), look: look));
      expect(painter(tester).lightTime, 0.0);
    });

    testWidgets('the system calm setting makes it calm', (tester) async {
      await mount(
        tester,
        MediaQuery(
          data: const MediaQueryData(disableAnimations: true),
          child: app(board(), look: ToyLook.build(palette: ToyPalette.sunny, tv: true)),
        ),
      );
      expect(painter(tester).lightTime, 0.0);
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
