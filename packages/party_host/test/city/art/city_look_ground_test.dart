import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/src/city/art/city_grid.dart';
import 'package:party_host/src/city/art/city_layout.dart';
import 'package:party_host/src/city/art/city_painter.dart';
import 'package:party_host/src/city/art/city_tiles.dart';
import 'package:party_host/src/city/art/city_v7_ground.dart';
import 'package:party_host/src/city/city_demo_snapshot.dart';
import 'package:toy_look/toy_look.dart';

import '../../support/pixels.dart';

/// The New look ground and plaza (City Rush look, slice C). Every expected value is a literal from the art values file
/// (five grass shades, per-tile level from the art formula, plaza stone parity colours), worked out outside the code.

const _size = Size(1920, 1080);

/// Level (-2..2) of each tile, [gx][gy], from level = clamp(round(sin(0.55 gx + 0.3) + sin(0.45 gy + 1.1)
/// + 0.6 sin(0.3 (gx + gy))), -2, 2), computed apart from the code under test.
const _levels = <List<int>>[
  [1, 1, 2, 1, 1, 1, 0, 0, 0, 0, 0, 0, 0],
  [2, 2, 2, 2, 2, 1, 1, 0, 0, 0, 0, 0, 1],
  [2, 2, 2, 2, 2, 1, 1, 0, 0, 0, 0, 0, 1],
  [2, 2, 2, 2, 2, 1, 1, 0, 0, 0, 0, 0, 1],
  [2, 2, 2, 2, 1, 1, 0, 0, -1, -1, -1, 0, 0],
  [2, 2, 2, 1, 1, 0, -1, -1, -1, -1, -1, -1, 0],
  [1, 1, 1, 0, 0, -1, -1, -2, -2, -2, -2, -1, -1],
  [1, 1, 0, 0, -1, -1, -2, -2, -2, -2, -2, -2, -1],
  [0, 0, 0, 0, -1, -2, -2, -2, -2, -2, -2, -2, -1],
  [0, 0, 0, 0, -1, -2, -2, -2, -2, -2, -2, -1, -1],
  [1, 0, 0, 0, -1, -1, -2, -2, -2, -2, -1, -1, 0],
  [1, 1, 1, 0, 0, -1, -1, -1, -1, -1, -1, 0, 1],
  [1, 1, 1, 1, 0, 0, 0, -1, -1, 0, 0, 1, 1],
];

/// Grass shades for level -2..2 as 0xRRGGBB.
const _dayGrass = [0xA0EB86, 0xA3EF89, 0xA5F38B, 0xA8F78D, 0xAAFA8D];
const _nightGrass = [0x223600, 0x243600, 0x243800, 0x243A00, 0x263A00];

/// Plaza stone: (gx + gy) even, then odd.
const _dayStone = [0xB5BDD3, 0xC0CADF];
const _nightStone = [0xB99A76, 0xE1BE90];

const _slotHexes = <int>[0x2468CE, 0xEB8427, 0x8B5CEB, 0x3CE2C8, 0xEB5FA2, 0xEBD23F];

/// The look's shader shades a body, so plaza tests allow a gap per channel.
const _tolerance = 24;

ToyLook _look() => ToyLook.build(palette: ToyPalette.sunny, tv: true);

Future<Pixels> _renderStatic(WidgetTester tester, {required bool daylight, required bool newLook}) async {
  final snapshot = cityDemoSnapshot();
  final layout = CityLayout.compute(size: _size, board: snapshot.board, rules: snapshot.rules);
  final cache = CityStaticCache();
  addTearDown(cache.dispose);
  final painter = CityPainter(
    layout: layout,
    board: snapshot.board,
    look: _look(),
    cache: cache,
    daylight: daylight,
    newLook: newLook,
  );
  final recorder = ui.PictureRecorder();
  painter.paintStatic(Canvas(recorder));
  final picture = recorder.endRecording();
  final image = await tester.runAsync(() => picture.toImage(_size.width.round(), _size.height.round()));
  final data = await tester.runAsync(() => image!.toByteData());
  final bytes = Uint8List.fromList(data!.buffer.asUint8List());
  image!.dispose();
  picture.dispose();
  return Pixels(bytes, _size.width.round());
}

final _stage = CityStage.fit(const Size(960, 540));

Future<Pixels> _renderPlaza(WidgetTester tester, {required bool daylight}) async {
  const side = Size(960, 540);
  final bytes = await tester.runAsync(() async {
    final recorder = ui.PictureRecorder();
    final canvas = ui.Canvas(recorder, ui.Offset.zero & side);
    canvas.drawRect(ui.Offset.zero & side, ui.Paint()..color = CityPalette.backdrop);
    paintCityPlaza(canvas, _stage, _look(), newLook: true, daylight: daylight);
    final image = await recorder.endRecording().toImage(960, 540);
    return (await image.toByteData())!.buffer.asUint8List();
  });
  return Pixels(bytes!, 960);
}

ui.Offset _onTop(CityCell cell, double u, double v) => _stage.project(cell.gx + u, cell.gy + v);

final _plazaCells = [
  for (var gx = 5; gx <= 7; gx++)
    for (var gy = 5; gy <= 7; gy++) (gx: gx, gy: gy),
];

void main() {
  test('the grass level of a tile follows the art formula, in the 13 by 13 table', () {
    for (var gx = 0; gx < 13; gx++) {
      for (var gy = 0; gy < 13; gy++) {
        expect(cityV7GrassLevel(gx, gy), _levels[gx][gy], reason: 'tile $gx,$gy');
      }
    }
  });

  test('the five grass shades are the art values, day and night (night is the pre-tint paint)', () {
    for (var level = -2; level <= 2; level++) {
      expect(cityV7GrassColor(level, daylight: true).toARGB32() & 0xFFFFFF, _dayGrass[level + 2]);
      expect(cityV7GrassColor(level, daylight: false).toARGB32() & 0xFFFFFF, _nightGrass[level + 2]);
    }
  });

  for (final daylight in [true, false]) {
    final name = daylight ? 'day' : 'night';
    final shades = daylight ? _dayGrass : _nightGrass;

    testWidgets('$name: switch on, a tile centre shows its shade, with no sprites loaded', (tester) async {
      final pixels = await _renderStatic(tester, daylight: daylight, newLook: true);
      var grassTiles = 0;
      final seen = <int>{};
      for (var gx = 0; gx < cityGridSide; gx++) {
        for (var gy = 0; gy < cityGridSide; gy++) {
          final point = _stage0(gx, gy);
          final pixel = pixels.at(point.dx.round(), point.dy.round());
          final index = shades.indexOf(pixel);
          if (index < 0) continue;
          grassTiles++;
          seen.add(index);
          expect(index - 2, _levels[gx][gy], reason: 'tile $gx,$gy is the wrong shade');
        }
      }
      expect(grassTiles, greaterThan(50), reason: 'most of the empty tiles show grass');
      expect(seen.length, 5, reason: 'all five shades appear on the board');
    });

    testWidgets('$name: switch off, none of the five shades is painted', (tester) async {
      final pixels = await _renderStatic(tester, daylight: daylight, newLook: false);
      var count = 0;
      for (var gx = 0; gx < cityGridSide; gx++) {
        for (var gy = 0; gy < cityGridSide; gy++) {
          final point = _stage0(gx, gy);
          if (shades.contains(pixels.at(point.dx.round(), point.dy.round()))) count++;
        }
      }
      expect(count, 0);
    });

    testWidgets('$name: plaza stone has the parity colours, the inlay keeps six road colours', (tester) async {
      final pixels = await _renderPlaza(tester, daylight: daylight);
      final stone = daylight ? _dayStone : _nightStone;
      for (final cell in _plazaCells) {
        // The edge of a tile top, outside the inlay, shows the stone.
        // On the fountain tile the fountain covers the middle, so its stone is read near the left corner.
        final point = cell == cityPlazaFountainCell ? _onTop(cell, 0.1, 0.9) : _onTop(cell, 0.5, 0.09);
        final pixel = pixels.at(point.dx.round(), point.dy.round());
        final want = stone[(cell.gx + cell.gy) % 2];
        expect(colourGap(pixel, want), lessThanOrEqualTo(_tolerance), reason: 'stone of $cell');
      }
      final seen = <int>[];
      for (final cell in _plazaCells.where((c) => c != cityPlazaFountainCell)) {
        for (var u = 0.2; u < 0.85; u += 0.1) {
          for (var v = 0.2; v < 0.85; v += 0.1) {
            final point = _onTop(cell, u, v);
            seen.add(pixels.at(point.dx.round(), point.dy.round()));
          }
        }
      }
      for (final hex in _slotHexes) {
        final best = seen.map((pixel) => colourGap(pixel, hex)).reduce((a, b) => a < b ? a : b);
        expect(best, lessThanOrEqualTo(_tolerance), reason: 'inlay colour ${hex.toRadixString(16)}');
      }
    });
  }

  testWidgets('night: no plaza tile pixel is above 235 in any channel', (tester) async {
    final pixels = await _renderPlaza(tester, daylight: false);
    final fountain = _stage.centreOf(cityPlazaFountainCell);
    for (final cell in _plazaCells) {
      for (final u in [0.09, 0.3, 0.5, 0.7, 0.91]) {
        for (final v in [0.09, 0.3, 0.5, 0.7, 0.91]) {
          final point = _onTop(cell, u, v);
          if ((point - fountain).distance < 24) continue;
          final pixel = pixels.at(point.dx.round(), point.dy.round());
          for (final channel in [(pixel >> 16) & 0xFF, (pixel >> 8) & 0xFF, pixel & 0xFF]) {
            expect(channel, lessThanOrEqualTo(235), reason: 'cell $cell at ($u, $v)');
          }
        }
      }
    }
  });

  test('the plaza slab path covers the nine tiles and nothing outside them', () {
    final slab = cityPlazaSlabPath(_stage);
    expect(slab.contains(_stage.centreOf(cityPlazaFountainCell)), isTrue);
    expect(slab.contains(_onTop((gx: 5, gy: 5), 0.5, 0.5)), isTrue);
    expect(slab.contains(_onTop((gx: 7, gy: 7), 0.5, 0.5)), isTrue);
    expect(slab.contains(_onTop((gx: 3, gy: 3), 0.5, 0.5)), isFalse);
    expect(slab.contains(_onTop((gx: 9, gy: 6), 0.5, 0.5)), isFalse);
  });
}

/// The centre of tile [gx], [gy] on the full 1920 by 1080 painter layout, which is the stage's own fit.
ui.Offset _stage0(int gx, int gy) {
  final snapshot = cityDemoSnapshot();
  final layout = CityLayout.compute(size: _size, board: snapshot.board, rules: snapshot.rules);
  return layout.stage.centreOf((gx: gx, gy: gy));
}
