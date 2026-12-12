import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/party_host.dart' show cityLifeProvider;
import 'package:party_host/src/city/art/city_big_trees.dart';
import 'package:party_host/src/city/art/city_grid.dart';
import 'package:party_host/src/city/art/city_layout.dart';
import 'package:party_host/src/city/art/city_life_painter.dart';
import 'package:party_host/src/city/art/city_map_view.dart';
import 'package:party_host/src/city/art/city_painter.dart';
import 'package:party_host/src/city/art/city_scene.dart' show CitySnapshot;
import 'package:party_host/src/city/city_demo_snapshot.dart';
import 'package:toy_look/toy_look.dart';

import '../../support/all_looks.dart';

/// Map motion mo2: the four big canopies are recorded once into images and drawn by the life layer, skewed about their
/// trunk tops. Expected numbers are written out from the plan: periods 5.0, 5.6, 6.2, 6.8 s, no phase, zero at t = 0.

const _size = Size(1920, 1080);
const _periods = [5.0, 5.6, 6.2, 6.8];

/// The dusk tint of the map (city_map_view.dart), written out.
const _tint = Color.fromRGBO(18, 30, 78, 0.5);

ToyLook _look() => ToyLook.build(palette: ToyPalette.sunny, tv: false);

class _Img {
  _Img(this.rgba, this.width, this.height);
  final Uint8List rgba;
  final int width;
  final int height;
  int channel(int x, int y, int c) => rgba[(y * width + x) * 4 + c];
}

Future<_Img> _render(WidgetTester tester, void Function(Canvas canvas) draw) async {
  final recorder = ui.PictureRecorder();
  draw(Canvas(recorder));
  final picture = recorder.endRecording();
  final image = await tester.runAsync(() => picture.toImage(_size.width.round(), _size.height.round()));
  final data = await tester.runAsync(() => image!.toByteData());
  final result = _Img(Uint8List.fromList(data!.buffer.asUint8List()), image!.width, image.height);
  image.dispose();
  picture.dispose();
  return result;
}

CityLayout _layout() {
  final snapshot = cityDemoSnapshot();
  return CityLayout.compute(size: _size, board: snapshot.board, rules: snapshot.rules);
}

CityPainter _painter(CityLayout layout, {required bool daylight, required bool treesInLife}) {
  final snapshot = cityDemoSnapshot();
  final cache = CityStaticCache();
  addTearDown(cache.dispose);
  return CityPainter(
    layout: layout,
    board: snapshot.board,
    look: _look(),
    cache: cache,
    daylight: daylight,
    treesInLife: treesInLife,
  );
}

void main() {
  group('the sway angle', () {
    test('is zero at t = 0 for every tree, and reaches the same peak at a quarter period', () {
      for (var i = 0; i < 4; i++) {
        expect(cityBigTreeSwayAngle(0, i), 0);
        expect(cityBigTreeSwayAngle(_periods[i] / 4, i), closeTo(cityBigTreeMaxSwayAngle, 1e-12));
        expect(cityBigTreeSwayAngle(_periods[i] * 3 / 4, i), closeTo(-cityBigTreeMaxSwayAngle, 1e-12));
        expect(cityBigTreeSwayAngle(_periods[i], i).abs(), lessThan(1e-12));
      }
    });

    test('the peak is about half the small trees sway: the canopy top moves 1.5 design units', () {
      final box = cityBigTreeCanopy(CityStage.fit(_size), cityBigTreeCells().first);
      final unit = CityStage.fit(_size).unit;
      expect(cityBigTreeMaxSwayAngle * box.height / 2 / unit, closeTo(1.5, 0.1));
    });

    test('no two trees are ever in step (distinct values at t = 1.3 s)', () {
      final values = {for (var i = 0; i < 4; i++) cityBigTreeSwayAngle(1.3, i)};
      expect(values, hasLength(4));
    });
  });

  group('t = 0 composite equals the old static picture', () {
    for (final look in <({String name, bool daylight, bool dusk})>[
      (name: 'day', daylight: true, dusk: false),
      (name: 'dusk', daylight: true, dusk: true),
      (name: 'night', daylight: false, dusk: false),
    ]) {
      testWidgets('${look.name}: mean channel difference <= 1, no pixel off by more than 24 off the canopy edge', (
        tester,
      ) async {
        final layout = _layout();
        void tint(Canvas c) {
          if (look.dusk) c.drawRect(Offset.zero & _size, Paint()..color = _tint);
        }

        final oldPainter = _painter(layout, daylight: look.daylight, treesInLife: false);
        final old = await _render(tester, (c) {
          oldPainter.paintStatic(c);
          tint(c);
        });
        final bare = _painter(layout, daylight: look.daylight, treesInLife: true);
        final noTrees = await _render(tester, (c) {
          bare.paintStatic(c);
          tint(c);
        });
        final sprites = CityBigTreeSprites.record(
          layout.stage,
          _look(),
          daylight: look.daylight,
          pixelRatio: 1,
          tint: look.dusk ? _tint : null,
        );
        addTearDown(sprites.dispose);
        final moved = await _render(tester, (c) {
          bare.paintStatic(c);
          tint(c);
          sprites.paint(c, 0);
        });

        // The edge band: a pixel within 2 px of a pixel where the trees make a difference to the picture
        // (the canopy's, trunk's and shadow's outline), and not deeper inside than that.
        final width = old.width, height = old.height;
        bool treePixel(int x, int y) {
          for (var c = 0; c < 3; c++) {
            if ((old.channel(x, y, c) - noTrees.channel(x, y, c)).abs() > 0) return true;
          }
          return false;
        }

        bool nearEdge(int x, int y) {
          final here = treePixel(x, y);
          for (var dy = -2; dy <= 2; dy++) {
            for (var dx = -2; dx <= 2; dx++) {
              final nx = x + dx, ny = y + dy;
              if (nx < 0 || ny < 0 || nx >= width || ny >= height) continue;
              if (treePixel(nx, ny) != here) return true;
            }
          }
          return false;
        }

        var sum = 0;
        var bad = 0;
        var treePixels = 0;
        for (var y = 0; y < height; y++) {
          for (var x = 0; x < width; x++) {
            var worst = 0;
            for (var c = 0; c < 3; c++) {
              final d = (old.channel(x, y, c) - moved.channel(x, y, c)).abs();
              sum += d;
              worst = math.max(worst, d);
            }
            if (treePixel(x, y)) treePixels++;
            if (worst > 24 && !nearEdge(x, y)) bad++;
          }
        }
        expect(treePixels, greaterThan(20000), reason: 'the trees do show in the picture');
        expect(sum / (width * height * 3), lessThanOrEqualTo(1.0), reason: 'mean channel difference');
        expect(bad, 0, reason: 'pixels off by more than 24 away from the canopy edge band (2 px)');
      });
    }
  });

  group('sprites', () {
    testWidgets('at full sway the canopy moves by the skew and nothing leaves the swung canopy box', (tester) async {
      final layout = _layout();
      final stage = layout.stage;
      final bare = _painter(layout, daylight: true, treesInLife: true);
      final sprites = CityBigTreeSprites.record(stage, _look(), daylight: true, pixelRatio: 1);
      addTearDown(sprites.dispose);
      final rest = await _render(tester, (c) => sprites.paint(c, 0));
      final swayed = await _render(tester, (c) => sprites.paint(c, _periods[0] / 4));
      expect(bare.treesInLife, isTrue);
      var changed = 0;
      var outside = 0;
      final boxes = [for (final cell in cityBigTreeCells()) cityBigTreeSwungCanopy(stage, cell).inflate(1)];
      for (var y = 0; y < swayed.height; y++) {
        for (var x = 0; x < swayed.width; x++) {
          final a = swayed.rgba[(y * swayed.width + x) * 4 + 3];
          if (a > 0 && !boxes.any((b) => b.contains(Offset(x + 0.5, y + 0.5)))) outside++;
          for (var c = 0; c < 4; c++) {
            if (rest.channel(x, y, c) != swayed.channel(x, y, c)) {
              changed++;
              break;
            }
          }
        }
      }
      expect(changed, greaterThan(100), reason: 'the first tree moved');
      expect(outside, 0, reason: 'no canopy pixel outside the swung canopy boxes');
    });

    testWidgets('the life painter draws the sprites: its picture differs with and without them', (tester) async {
      final layout = _layout();
      final sprites = CityBigTreeSprites.record(layout.stage, _look(), daylight: true, pixelRatio: 1);
      addTearDown(sprites.dispose);
      final without = CityLifePainter(layout: layout, daylight: true, look: _look());
      final withTrees = CityLifePainter(layout: layout, daylight: true, look: _look(), bigTrees: sprites);
      final a = await _render(tester, (c) => without.paint(c, _size));
      final b = await _render(tester, (c) => withTrees.paint(c, _size));
      var differ = 0;
      for (var i = 3; i < a.rgba.length; i += 4) {
        if (a.rgba[i] != b.rgba[i]) differ++;
      }
      expect(differ, greaterThan(20000), reason: 'four canopies of opaque pixels');
      expect(withTrees.shouldRepaint(without), isTrue);
    });
  });

  group('rebuilds', () {
    Future<void> show(WidgetTester tester, ValueNotifier<({bool daylight, bool dusk, CityCamera? camera})> look) async {
      final snapshot = cityDemoSnapshot();
      await pumpHostLook(
        tester,
        HostLook.tv,
        stillSky: false,
        overrides: [cityLifeProvider.overrideWithValue(true)],
        screen: Center(
          child: SizedBox(
            width: 960,
            height: 540,
            child: ValueListenableBuilder(
              valueListenable: look,
              builder: (context, v, _) =>
                  CityMapView(snapshot: snapshot, daylight: v.daylight, dusk: v.dusk, camera: v.camera),
            ),
          ),
        ),
      );
      await tester.pump();
    }

    int builds(WidgetTester tester) => (tester.state(find.byType(CityMapView)) as dynamic).treeSpriteBuildCount as int;

    testWidgets('none across 100 ticks; one on a daylight change and one on a camera change', (tester) async {
      final look = ValueNotifier((daylight: false, dusk: false, camera: null as CityCamera?));
      addTearDown(look.dispose);
      await show(tester, look);
      final first = builds(tester);
      expect(first, 1, reason: 'built once on the first frame');
      for (var i = 0; i < 100; i++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
      expect(builds(tester), first, reason: '100 ticks of the clock rebuild nothing');

      look.value = (daylight: true, dusk: false, camera: null);
      await tester.pump();
      expect(builds(tester), first + 1, reason: 'daylight change');
      await tester.pump(const Duration(milliseconds: 50));
      expect(builds(tester), first + 1);

      look.value = (
        daylight: true,
        dusk: false,
        camera: const CityCamera(tileWidth: 90, focus: Offset(500, 300), at: Offset(480, 270)),
      );
      await tester.pump();
      expect(builds(tester), first + 2, reason: 'camera change');
      await tester.pump(const Duration(milliseconds: 50));
      expect(builds(tester), first + 2);
    });

    Future<void> showSnapshot(
      WidgetTester tester,
      ValueNotifier<({CitySnapshot snapshot, CityCamera? camera})> input,
    ) async {
      await pumpHostLook(
        tester,
        HostLook.tv,
        stillSky: false,
        overrides: [cityLifeProvider.overrideWithValue(true)],
        screen: Center(
          child: SizedBox(
            width: 960,
            height: 540,
            child: ValueListenableBuilder(
              valueListenable: input,
              builder: (context, v, _) => CityMapView(snapshot: v.snapshot, daylight: true, camera: v.camera),
            ),
          ),
        ),
      );
      await tester.pump();
    }

    testWidgets('a new board object of the same shape (as the wire path makes) rebuilds no canopy image', (
      tester,
    ) async {
      final before = cityDemoSnapshot();
      final input = ValueNotifier((snapshot: before, camera: null as CityCamera?));
      addTearDown(input.dispose);
      await showSnapshot(tester, input);
      final first = builds(tester);
      expect(first, 1);

      final after = cityDemoSnapshot();
      expect(identical(before.board, after.board), isFalse, reason: 'the test needs a fresh board object');
      input.value = (snapshot: after, camera: null);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      expect(builds(tester), first, reason: 'the same shape keeps the canopy images');
    });

    testWidgets('a camera ease rebuilds the canopies no more than it makes new static caches', (tester) async {
      const frames = 12;
      final snapshot = cityDemoSnapshot();
      const from = CityCamera(tileWidth: 60, focus: Offset(900, 500), at: Offset(480, 270));
      const to = CityCamera(tileWidth: 90, focus: Offset(500, 300), at: Offset(480, 270));
      final input = ValueNotifier((snapshot: snapshot, camera: from as CityCamera?));
      addTearDown(input.dispose);
      await showSnapshot(tester, input);
      final caches = <Object>{};
      void seeCaches() {
        for (final paint in tester.widgetList<CustomPaint>(find.byType(CustomPaint))) {
          final painter = paint.painter;
          if (painter is CityPainter) caches.add(painter.cache);
        }
      }

      seeCaches();
      final firstBuilds = builds(tester);
      final firstCaches = caches.length;
      for (var i = 1; i <= frames; i++) {
        input.value = (snapshot: snapshot, camera: CityCamera.lerp(from, to, i / frames));
        await tester.pump(const Duration(milliseconds: 16));
        seeCaches();
      }
      final spriteRebuilds = builds(tester) - firstBuilds;
      final newCaches = caches.length - firstCaches;
      final layout = _layout();
      final clock = Stopwatch()..start();
      final sprites = CityBigTreeSprites.record(layout.stage, _look(), daylight: true, pixelRatio: 1);
      final recordMicros = clock.elapsedMicroseconds;
      sprites.dispose();
      final painter = _painter(layout, daylight: true, treesInLife: true);
      clock
        ..reset()
        ..start();
      final recorder = ui.PictureRecorder();
      painter.paintStatic(Canvas(recorder));
      recorder.endRecording().dispose();
      final staticMicros = clock.elapsedMicroseconds;
      debugPrint('mo6 ease of $frames frames: sprite rebuilds $spriteRebuilds, new static caches $newCaches');
      debugPrint(
        'mo6 at ${_size.width.round()}x${_size.height.round()}: one canopy record $recordMicros us, one static-layer paint $staticMicros us',
      );
      expect(newCaches, frames, reason: 'every eased camera is a new placement');
      expect(spriteRebuilds, lessThanOrEqualTo(newCaches));
    });
  });
}
