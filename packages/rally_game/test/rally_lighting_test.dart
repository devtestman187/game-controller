import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui show Image;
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

/// A canvas that follows save, restore and transform and keeps the matrix of the last image draw.
class _GroundCanvas implements Canvas {
  int images = 0;
  Float64List _cur = Float64List.fromList([1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1]);
  final _stack = <Float64List>[];
  Float64List? _drawn;

  @override
  void save() => _stack.add(Float64List.fromList(_cur));

  @override
  void restore() => _cur = _stack.removeLast();

  @override
  void transform(Float64List m) {
    final c = _cur;
    _cur = Float64List.fromList([
      c[0] * m[0] + c[4] * m[1],
      c[1] * m[0] + c[5] * m[1],
      0,
      0,
      c[0] * m[4] + c[4] * m[5],
      c[1] * m[4] + c[5] * m[5],
      0,
      0,
      0,
      0,
      1,
      0,
      c[0] * m[12] + c[4] * m[13] + c[12],
      c[1] * m[12] + c[5] * m[13] + c[13],
      0,
      1,
    ]);
  }

  @override
  void drawImage(ui.Image image, Offset offset, Paint paint) {
    images++;
    _drawn = Float64List.fromList(_cur);
  }

  /// Where the last drawn image's point [p] (texels) lands.
  Offset apply(Offset p) {
    final m = _drawn!;
    return Offset(m[0] * p.dx + m[4] * p.dy + m[12], m[1] * p.dx + m[5] * p.dy + m[13]);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

/// Completes at the next time [pools] tells the board a new image is in (the board's own listener still runs).
Future<void> _nextChange(RallyLightPools pools) {
  final done = Completer<void>();
  final before = pools.onChanged;
  pools.onChanged = () {
    before?.call();
    if (!done.isCompleted) done.complete();
  };
  return done.future;
}

/// Pools with the image of [items] decoded.
Future<RallyLightPools> _warm(WidgetTester tester, List<RallySceneryItem> items) async {
  final pools = RallyLightPools();
  addTearDown(pools.dispose);
  await tester.runAsync(() => pools.update(items));
  return pools;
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
    testWidgets('one image draw per frame, laid on the ground so each lamp centre lands on its foot', (tester) async {
      final pools = await _warm(tester, _items);
      final canvas = _GroundCanvas();
      pools.paint(canvas, _stage, _items);
      expect(canvas.images, 1);
      expect(_lamps.length, 4);
      final image = pools.image!;
      for (final lamp in _lamps) {
        // The lamp's foot in texels: a tile's centre is at +0.5, four texels a tile.
        final texel = Offset((lamp.tx + 0.5) * 4, (lamp.ty + 0.5) * 4);
        final foot = _stage.project(lamp.tx + 0.5, lamp.ty + 0.5);
        final at = canvas.apply(texel);
        expect(at.dx, closeTo(foot.dx, 1e-6), reason: 'lamp ${lamp.tx},${lamp.ty}');
        expect(at.dy, closeTo(foot.dy, 1e-6), reason: 'lamp ${lamp.tx},${lamp.ty}');
      }
      // The whole field covers the board's diamond: its far corner (14, 14) lands on the board's near corner.
      final corner = canvas.apply(Offset(image.width.toDouble(), image.height.toDouble()));
      expect(corner.dx, closeTo(_stage.project(14, 14).dx, 1e-6));
      expect(corner.dy, closeTo(_stage.project(14, 14).dy, 1e-6));
    });

    testWidgets('built once, reused across frames and sizes, rebuilt for no move, disposed', (tester) async {
      final pools = RallyLightPools();
      expect(pools.builds, 0);
      expect(pools.image, isNull);
      await tester.runAsync(() => pools.update(_items));
      final first = pools.image!;
      for (var i = 0; i < 5; i++) {
        pools.paint(RecordingCanvas(), _stage, _items);
      }
      expect(pools.builds, 1, reason: 'six frames, one build');
      expect(identical(pools.image, first), isTrue);

      // The image is in grid space: a new board size only changes the transform it is drawn with.
      final other = RallyStage.fit(const Size(1280, 720));
      pools.paint(RecordingCanvas(), other, _items);
      expect(pools.builds, 1, reason: 'a new board size draws the same image');
      expect(identical(pools.image, first), isTrue);

      pools.dispose();
      expect(first.debugDisposed, isTrue);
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
      // The first real paint starts the build; the image is there once its decode ends.
      await tester.runAsync(() {
        final arrived = _nextChange(pools);
        pools.paint(RecordingCanvas(), _stage, _items);
        return arrived;
      });
      final canvas = RecordingCanvas();
      pools.paint(canvas, _stage, _items);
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

    testWidgets('the first paint draws nothing yet; the pool arrives with its decode and tells the board', (
      tester,
    ) async {
      final pools = RallyLightPools();
      addTearDown(pools.dispose);
      var told = 0;
      pools.onChanged = () => told++;
      final first = RecordingCanvas();
      await tester.runAsync(() {
        final arrived = _nextChange(pools);
        pools.paint(first, _stage, _items);
        expect(first.count(RecKind.image), 0, reason: 'the image is not decoded yet');
        expect(pools.builds, 1, reason: 'but the build has started');
        expect(told, 0);
        return arrived;
      });
      expect(told, 1, reason: 'the board is told when the image is in');
      final next = RecordingCanvas();
      pools.paint(next, _stage, _items);
      expect(next.count(RecKind.image), 1);
    });

    testWidgets('the pool centre under a lamp is a warm gold at the 25 percent cap (alpha 63 of 255)', (tester) async {
      final pools = await _warm(tester, _items);
      final image = pools.image!;
      final bytes = await tester.runAsync(() => image.toByteData());
      final rgba = bytes!.buffer.asUint8List();
      // The first lamp stands alone: its centre texel is the grid point a tile's centre, +0.5 tile, four texels a tile.
      final x = ((_lamps.first.tx + 0.5) * 4).floor();
      final y = ((_lamps.first.ty + 0.5) * 4).floor();
      final pixel = (y * image.width + x) * 4;
      expect(rgba[pixel + 3], 63, reason: 'strength 0.9 at the centre, held to 63 by the cap');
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

    testWidgets('the image is the same size whatever trees and bushes stand about', (tester) async {
      final lampsOnly = await _warm(tester, _lamps);
      final all = await _warm(tester, _items);
      expect(all.image!.width, lampsOnly.image!.width);
      expect(all.image!.height, lampsOnly.image!.height);
      expect((all.image!.width, all.image!.height), (56, 56), reason: '14 tiles of 4 texels');
    });

    testWidgets('the cache key ignores trees and bushes: adding them does not rebuild', (tester) async {
      final pools = await _warm(tester, _lamps);
      pools.paint(RecordingCanvas(), _stage, _lamps);
      pools.paint(RecordingCanvas(), _stage, _items);
      expect(pools.builds, 1);
    });

    testWidgets('no channel is over 235', (tester) async {
      final pools = await _warm(tester, _items);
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
        // The kit's tree sway is 0 at t = 0, so the rendered trees sit at the still pose.
        expectHalosOver(on, off, rallyGlowSpots(_stage, t));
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

    /// The red, green and blue steps (0-255) of a packed 0xAARRGGBB value.
    List<int> channels(int argb) => [(argb >> 16) & 0xFF, (argb >> 8) & 0xFF, argb & 0xFF];

    /// Each channel of [actual] within one step of [expected] (a half value may round either way).
    void expectChannels(int actual, List<int> expected) {
      expect(actual >> 24, 0xFF);
      final got = channels(actual);
      for (var k = 0; k < 3; k++) {
        expect((got[k] - expected[k]).abs(), lessThanOrEqualTo(1), reason: 'channel $k of ${actual.toRadixString(16)}');
      }
    }

    test('the night slab faces darken the tray 0xFF3D3592 by 0.6 and 0.75 (unchanged)', () {
      final canvas = RecordingCanvas();
      paintRallyBoardEdge(canvas, _stage);
      // 0xFF3D3592 = (61, 53, 146): the left face keeps 0.4 of it, the right face keeps 0.25.
      expectChannels(canvas.draws[0].color, [24, 21, 58]);
      expectChannels(canvas.draws[1].color, [15, 13, 37]);
    });

    test('by day the slab faces darken the day dark grass 0xFF63B94A by 0.6 and 0.75 (L3b-7)', () {
      final canvas = RecordingCanvas();
      paintRallyBoardEdge(canvas, _stage, daylight: true);
      expect(canvas.paths, 2);
      // 0xFF63B94A = (99, 185, 74): the left face keeps 0.4 of it, the right face keeps 0.25.
      expectChannels(canvas.draws[0].color, [40, 74, 30]);
      expectChannels(canvas.draws[1].color, [25, 46, 19]);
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

    test('the tree shadow is City violet by day and the navy at night, never black', () {
      // City's colors (toy_light.dart): the day violet 0x593B3A8C, the night navy 0x8C121E4E.
      final night = RecordingCanvas();
      paintRallyTreeShadows(night, _stage, _items);
      expect(night.draws.single.color, 0x8C121E4E);
      final day = RecordingCanvas();
      paintRallyTreeShadows(day, _stage, _items, daylight: true);
      expect(day.draws.single.color, 0x593B3A8C);
    });
  });

  group('the board painter', () {
    testWidgets('lighting budget: 1 image draw, the edge 2 paths, the backdrop still first', (tester) async {
      final pools = await _warm(tester, _items);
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
      final pools = await _warm(tester, _items);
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
      // The image is decoded a moment after the first paint; the board repaints when it is in.
      // Waits on the condition (the image is in), at most 100 x 20 ms.
      for (var i = 0; i < 100 && pools.image == null; i++) {
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
        await tester.pump();
      }
      expect(pools.builds, 1);
      final image = pools.image!;
      await tester.pumpWidget(const SizedBox());
      expect(image.debugDisposed, isTrue);
      expect(pools.image, isNull);
    });
  });
}
