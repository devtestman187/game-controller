import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/painting.dart' show Size;
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/src/city/art/city_big_trees.dart';
import 'package:party_host/src/city/art/city_grid.dart';
import 'package:party_host/src/city/art/city_layout.dart';
import 'package:party_host/src/city/art/city_life_painter.dart';
import 'package:party_host/src/city/art/city_life_plants.dart';
import 'package:party_host/src/city/art/city_painter.dart';
import 'package:party_host/src/city/art/city_props.dart';
import 'package:party_host/src/city/rules.dart';
import 'package:toy_look/toy_look.dart';

import 'city/art/city_art_support.dart';
import 'support/pixels.dart';

/// The depth risk of moving the trees into the life layer, as pictures (not committed output; build/ is ignored):
/// trees-before.png is the parent's look (the static layer, then every tree on top as the static layer drew them),
/// trees-after.png is the still frame (the static layer, then the life painter at t = 0), both at 1920x1080, and a
/// crop pair of the tree that stands closest to a district block. The test also checks that the tree crowns are the
/// same pixels in both.
const _dir = 'build/maplife2-pictures';
const _cropWidth = 360.0;
const _cropHeight = 240.0;
const _cropScale = 2.0;
const _colourTolerance = 2;

final _look = ToyLook.build(palette: ToyPalette.sunny, tv: true);

Future<ui.Image> _render(void Function(ui.Canvas canvas) paint) {
  final recorder = ui.PictureRecorder();
  paint(ui.Canvas(recorder));
  return recorder.endRecording().toImage(1920, 1080);
}

Future<void> _save(ui.Image image, String name, {ui.Rect? crop}) async {
  var out = image;
  if (crop != null) {
    final recorder = ui.PictureRecorder();
    ui.Canvas(recorder).drawImageRect(
      image,
      crop,
      ui.Rect.fromLTWH(0, 0, crop.width * _cropScale, crop.height * _cropScale),
      ui.Paint()..filterQuality = ui.FilterQuality.none,
    );
    out = await recorder.endRecording().toImage((crop.width * _cropScale).round(), (crop.height * _cropScale).round());
  }
  final data = await out.toByteData(format: ui.ImageByteFormat.png);
  await Directory(_dir).create(recursive: true);
  await File('$_dir/$name').writeAsBytes(data!.buffer.asUint8List());
}

double _gapToDistrict(CityCell cell) {
  var best = double.infinity;
  for (final block in cityDistrictBlocks.values) {
    for (var dy = 0; dy < 2; dy++) {
      for (var dx = 0; dx < 2; dx++) {
        final d = ((block.gx + dx - cell.gx).abs() + (block.gy + dy - cell.gy).abs()).toDouble();
        if (d < best) best = d;
      }
    }
  }
  return best;
}

void main() {
  testWidgets('trees-before.png and trees-after.png: the moved trees keep their pixels', (tester) async {
    const size = Size(1920, 1080);
    final board = standardBoard();
    final layout = CityLayout.compute(size: size, board: board, rules: CityRules.standard);
    final stage = layout.stage;
    final painter = CityPainter(layout: layout, board: board, look: _look, cache: CityStaticCache());

    await tester.runAsync(() async {
      final before = await _render((canvas) {
        painter.paintStatic(canvas);
        for (final cell in cityLifeTreeCells()) {
          paintCityTree(canvas, stage, cell, _look);
        }
      });
      final after = await _render((canvas) {
        painter.paintStatic(canvas);
        CityLifePainter(layout: layout, look: _look).paint(canvas, size);
      });
      await _save(before, 'trees-before.png');
      await _save(after, 'trees-after.png');

      // The tree that stands next to a district block, cropped around its crown and the block's near corner.
      final next = cityLifeTreeCells().reduce((a, b) => _gapToDistrict(a) <= _gapToDistrict(b) ? a : b);
      final focus = stage.project(next.gx + 0.5, next.gy + 0.5, 0.3);
      final crop = ui.Rect.fromCenter(center: focus, width: _cropWidth, height: _cropHeight);
      await _save(before, 'tree-district-before.png', crop: crop);
      await _save(after, 'tree-district-after.png', crop: crop);
      // ignore: avoid_print
      print(
        'crop tree on $next, ${_gapToDistrict(next)} tiles from a district; static trees: ${cityStaticTreeCells()}',
      );

      final beforeBytes = (await before.toByteData())!;
      final afterBytes = (await after.toByteData())!;
      final b = Pixels(beforeBytes.buffer.asUint8List(), 1920);
      final a = Pixels(afterBytes.buffer.asUint8List(), 1920);
      // A big tree's canopy or a bush may sit over a crown and paint its pixels, so those crowns are not compared.
      final canopies = [for (final cell in cityBigTreeCells()) cityBigTreeCanopy(stage, cell)];
      final bushBoxes = [
        for (final bush in cityBushes()) cityBushBox(stage, bush).inflate(cityBushSwayUnits * stage.unit),
      ];
      var checked = 0;
      var same = 0;
      for (final cell in cityLifeTreeCells()) {
        final crown = stage.project(cell.gx + 0.5, cell.gy + 0.5, 0.45) + const ui.Offset(0, 4);
        if (canopies.any((box) => box.contains(crown)) || bushBoxes.any((box) => box.contains(crown))) continue;
        checked++;
        final x = crown.dx.round();
        final y = crown.dy.round();
        if (colourGap(a.at(x, y), b.at(x, y)) <= _colourTolerance) same++;
      }
      // A lamp glow may sit over a crown; all but a couple of the uncovered crowns must be the same pixels.
      expect(same, greaterThanOrEqualTo(checked - 2));
    });
    expect(File('$_dir/trees-before.png').existsSync(), isTrue);
    expect(File('$_dir/trees-after.png').existsSync(), isTrue);
  });

  testWidgets('life-none.png, life-still.png and life-t2.png: the stronger life, off, still and at t = 2 s', (
    tester,
  ) async {
    const size = Size(1920, 1080);
    final board = standardBoard();
    final layout = CityLayout.compute(size: size, board: board, rules: CityRules.standard);
    final painter = CityPainter(layout: layout, board: board, look: _look, cache: CityStaticCache());
    final clock = CityLifeClock()..tick(const Duration(seconds: 2));
    expect(clock.value, 2.0);

    await tester.runAsync(() async {
      final none = await _render((canvas) {
        painter.paintStatic(canvas);
        for (final cell in cityLifeTreeCells()) {
          paintCityTree(canvas, layout.stage, cell, _look);
        }
      });
      final still = await _render((canvas) {
        painter.paintStatic(canvas);
        CityLifePainter(layout: layout, look: _look).paint(canvas, size);
      });
      final two = await _render((canvas) {
        painter.paintStatic(canvas);
        CityLifePainter(layout: layout, look: _look, clock: clock).paint(canvas, size);
      });
      await _save(none, 'life-none.png');
      await _save(still, 'life-still.png');
      await _save(two, 'life-t2.png');
    });
    for (final name in ['life-none.png', 'life-still.png', 'life-t2.png']) {
      expect(File('$_dir/$name').existsSync(), isTrue, reason: name);
    }
  });

  testWidgets('critters-t5.png: the map at t = 5 s with the rabbits, the cat and the flock', (tester) async {
    const size = Size(1920, 1080);
    final board = standardBoard();
    final layout = CityLayout.compute(size: size, board: board, rules: CityRules.standard);
    final painter = CityPainter(layout: layout, board: board, look: _look, cache: CityStaticCache());
    final clock = CityLifeClock()..tick(const Duration(seconds: 5));
    expect(clock.value, 5.0);

    await tester.runAsync(() async {
      final five = await _render((canvas) {
        painter.paintStatic(canvas);
        CityLifePainter(layout: layout, look: _look, clock: clock).paint(canvas, size);
      });
      await _save(five, 'critters-t5.png');
    });
    expect(File('$_dir/critters-t5.png').existsSync(), isTrue);
  });
}
