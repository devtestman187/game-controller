import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/src/city/art/city_big_trees.dart';
import 'package:party_host/src/city/art/city_grid.dart';
import 'package:party_host/src/city/art/city_layout.dart';
import 'package:party_host/src/city/art/city_life_critters.dart';
import 'package:party_host/src/city/art/city_life_painter.dart';
import 'package:party_host/src/city/art/city_life_plants.dart';
import 'package:party_host/src/city/art/city_painter.dart';
import 'package:party_host/src/city/art/city_pond.dart';
import 'package:party_host/src/city/art/city_prop_sprites.dart';
import 'package:party_host/src/city/city_demo_snapshot.dart';
import 'package:toy_look/toy_look.dart';

/// Batch 3A: the off-switches. With the New look on and the props loaded, the old trees, bushes, the big flower trees,
/// the pond, the code fountain, the rabbits, the cat and the birds are not drawn. With the props not loaded, every one
/// of them is drawn as today.

const _size = Size(1920, 1080);
const _manifestPath = '../../assets/images/city/props/manifest.json';

Future<ui.Image> _solid(Color colour, int side) async {
  final recorder = ui.PictureRecorder();
  ui.Canvas(recorder).drawRect(Rect.fromLTWH(0, 0, side.toDouble(), side.toDouble()), Paint()..color = colour);
  final picture = recorder.endRecording();
  final image = await picture.toImage(side, side);
  picture.dispose();
  return image;
}

Future<CityPropSprites> _props() async {
  final day = await _solid(const Color(0xFFFF0000), 200);
  final night = await _solid(const Color(0xFF0000FF), 200);
  return CityPropSprites.fromManifest(
    File(_manifestPath).readAsStringSync(),
    (file) async => file.startsWith('day/') ? day : night,
  );
}

CityLayout _layout() {
  final snapshot = cityDemoSnapshot();
  return CityLayout.compute(size: _size, board: snapshot.board, rules: snapshot.rules);
}

ToyLook _look() => ToyLook.build(palette: ToyPalette.sunny, tv: false);

Future<({Uint8List rgba, int width})> _render(void Function(Canvas canvas) paint) async {
  final recorder = ui.PictureRecorder();
  paint(Canvas(recorder));
  final picture = recorder.endRecording();
  final image = await picture.toImage(_size.width.round(), _size.height.round());
  picture.dispose();
  final data = (await image.toByteData())!;
  return (rgba: data.buffer.asUint8List(), width: image.width);
}

({int r, int g, int b, int a}) _at(({Uint8List rgba, int width}) img, Offset p) {
  final i = (p.dy.round() * img.width + p.dx.round()) * 4;
  return (r: img.rgba[i], g: img.rgba[i + 1], b: img.rgba[i + 2], a: img.rgba[i + 3]);
}

/// How many pixels in the square of [radius] around [centre] are not transparent.
int _inked(({Uint8List rgba, int width}) img, Offset centre, double radius) {
  var count = 0;
  final height = img.rgba.length ~/ (img.width * 4);
  for (var y = (centre.dy - radius).round(); y <= (centre.dy + radius).round(); y++) {
    for (var x = (centre.dx - radius).round(); x <= (centre.dx + radius).round(); x++) {
      if (x < 0 || y < 0 || x >= img.width || y >= height) continue;
      if (img.rgba[(y * img.width + x) * 4 + 3] > 0) count++;
    }
  }
  return count;
}

CityPainter _painter({required bool daylight, CityPropSprites? props, bool treesInLife = true}) {
  final snapshot = cityDemoSnapshot();
  final cache = CityStaticCache();
  addTearDown(cache.dispose);
  return CityPainter(
    layout: _layout(),
    board: snapshot.board,
    look: _look(),
    cache: cache,
    daylight: daylight,
    propSprites: props,
    newLook: true,
    treesInLife: treesInLife,
  );
}

Future<({Uint8List rgba, int width})> _life({required bool propsLoaded, CityBigTreeSprites? bigTrees}) {
  final layout = _layout();
  final painter = CityLifePainter(
    layout: layout,
    look: _look(),
    daylight: true,
    propsLoaded: propsLoaded,
    bigTrees: bigTrees,
  );
  return _render((canvas) => painter.paint(canvas, _size));
}

void main() {
  group('life layer with the props loaded: the plants, the critters and the big flower trees are off', () {
    test('a bush and a tree are drawn while the props are not loaded, and not while they are', () async {
      final layout = _layout();
      final plants = cityPlantFrame(0, layout);
      final bush = plants.firstWhere((p) => p.plant.kind == CityPlantKind.bush);
      final tree = plants.firstWhere((p) => p.plant.kind == CityPlantKind.tree);
      final radius = layout.tileSize * 0.3;
      final without = await _life(propsLoaded: false);
      final withProps = await _life(propsLoaded: true);
      for (final shape in [bush, tree]) {
        final centre = Offset.lerp(shape.base, shape.crown, 0.5)!;
        expect(_inked(without, centre, radius), greaterThan(0), reason: '${shape.plant.kind} drawn today');
        expect(_inked(withProps, centre, radius), 0, reason: '${shape.plant.kind} off with the props');
      }
    });

    test('a rabbit is drawn while the props are not loaded, and not while they are', () async {
      final layout = _layout();
      final radius = layout.tileSize * 0.3;
      // The walkers are not batch 3A's and stay drawn; judge only the rabbits that have no walker in or next to their square.
      final walkers = [for (final life in lifeFrame(0, layout).districts.values) ...life.walkers.map((w) => w.pos)];
      final rabbits = cityCritterFrame(0, layout)
          .where((c) => c.critter.kind == CityCritterKind.rabbit)
          .where(
            (c) => walkers.every((w) => (w.dx - c.pos.dx).abs() > radius + 20 || (w.dy - c.pos.dy).abs() > radius + 20),
          )
          .toList();
      expect(rabbits, isNotEmpty, reason: 'some rabbit stands clear of every walker');
      final without = await _life(propsLoaded: false);
      final withProps = await _life(propsLoaded: true);
      for (final rabbit in rabbits) {
        expect(_inked(without, rabbit.pos, radius), greaterThan(0), reason: 'the rabbit is drawn today');
        expect(_inked(withProps, rabbit.pos, radius), 0, reason: 'the rabbit is off with the props');
      }
    });

    test('a big flower tree is drawn while the props are not loaded, and not while they are', () async {
      final layout = _layout();
      final sprites = CityBigTreeSprites.record(layout.stage, _look(), daylight: true, pixelRatio: 1);
      final flower = cityBigTreeFlowerCentres(layout.stage, cityBigTreeCells().first).first;
      final radius = layout.tileSize * 0.1;
      expect(_inked(await _life(propsLoaded: false, bigTrees: sprites), flower, radius), greaterThan(0));
      expect(_inked(await _life(propsLoaded: true, bigTrees: sprites), flower, radius), 0);
    });
  });

  group('still layer with the props loaded', () {
    test('the pond is not drawn: its centre is not the pond colour', () async {
      final props = await _props();
      final stage = CityStage.fit(_size);
      final centre = stage.centreOf(cityPondCells().first);
      final pond = await _render((c) => paintCityPond(c, stage, _look(), daylight: true));
      final withProps = await _render(_painter(daylight: true, props: props).paintStatic);
      expect(_at(withProps, centre), isNot(equals(_at(pond, centre))));
    });
  });
}
