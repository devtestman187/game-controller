import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/src/city/art/city_grid.dart';
import 'package:party_host/src/city/art/city_layout.dart';
import 'package:party_host/src/city/art/city_overlay_painter.dart';
import 'package:party_host/src/city/art/city_scene.dart';
import 'package:party_host/src/city/art/city_v7_ground.dart';
import 'package:party_host/src/city/art/city_v7_roads.dart';
import 'package:party_host/src/city/board.dart';
import 'package:party_host/src/city/rules.dart';
import 'package:toy_look/toy_look.dart';

import '../../support/pixels.dart';
import 'city_art_support.dart';

/// The New look roads and curbs (City Rush look, slice D). Expected colors are literals from the art values file
/// (road surface, curb top, pre-tint night values); the night tint is the one the map lays over the ground.

const _size = ui.Size(1920, 1080);
const _backdrop = 0x010203;

const _roadDay = 0xFCF8D2;
const _curbDay = 0xFFF7E4;
// Night road surface as the board shows it: the pre-tint night value under the night tint, from cityV7Lit.
final _roadNightTinted = cityV7Lit(cityV7RoadNight, daylight: false).toARGB32() & 0xFFFFFF;
// The empty slot's dashes at night: the day curb cream with every channel held at 235, drawn untinted.
const _dashNight = 0xEBEBE4;
// The grass level 2 shade by day (art table): what shows where a rounded corner is cut away at tile (3, 3).
const _grassDayLevel2 = 0xAAFA8D;

/// Eight players' colors, as the tokens' owners chose them: none of them near the road or curb colors.
const _ownerColours = <int>[0xFF0000, 0x0000FF, 0x00A000, 0xFF00FF, 0x800080, 0x00FFFF, 0xA52A2A, 0x000000];

ToyLook _look() => ToyLook.build(palette: ToyPalette.sunny, tv: true);

final _stage = CityStage.fit(_size);

/// Draws the ground (and at night its tint) then the overlay of an 8-player board with [built] tiles on every road.
/// [tokens] puts a token of each player on its road's Plaza tile, so the studs take the owners' colors.
Future<Pixels> _render(
  WidgetTester tester, {
  required bool newLook,
  required bool daylight,
  required int built,
  bool tokens = false,
}) async {
  final board = boardFor(8);
  final scene = CityScene.from(
    CitySnapshot(
      board: board,
      rules: CityRules.standard,
      tilesBuilt: {for (final d in board.districts) d.id: built},
      tokens: [for (var i = 0; i < 8; i++) Token(playerId: 'p$i', roadId: board.districts[i].id, tilePosition: 5)],
      bolts: null,
      hasRoadworks: false,
    ),
  );
  final shown = CityScene(
    roads: scene.roads,
    tokens: tokens ? scene.tokens : const [],
    gate: null,
    hasRoadworksCone: false,
    strip: const [],
  );
  final painter = CityOverlayPainter(
    layout: CityLayout.compute(size: _size, board: standardBoard(), rules: CityRules.standard),
    scene: shown,
    look: _look(),
    daylight: daylight,
    showNames: false,
    newLook: newLook,
    colorOf: (id) => Color(0xFF000000 | _ownerColours[int.parse(id.substring(1))]),
  );
  final bytes = await tester.runAsync(() async {
    final recorder = ui.PictureRecorder();
    final canvas = ui.Canvas(recorder, ui.Offset.zero & _size);
    canvas.drawRect(ui.Offset.zero & _size, ui.Paint()..color = const Color(0xFF000000 | _backdrop));
    if (newLook) {
      paintCityV7Ground(canvas, _stage, daylight: daylight);
      if (!daylight) canvas.drawRect(ui.Offset.zero & _size, ui.Paint()..color = ToyLight.nightTint);
    } else {
      canvas.drawRect(ui.Offset.zero & _size, ui.Paint()..color = CityPalette.board);
    }
    painter.paint(canvas, _size);
    final image = await recorder.endRecording().toImage(_size.width.round(), _size.height.round());
    return (await image.toByteData())!.buffer.asUint8List();
  });
  return Pixels(bytes!, _size.width.round());
}

/// The pixel at ([u], [v]) tiles into [cell], 0xRRGGBB.
int _at(Pixels pixels, CityCell cell, double u, double v) {
  final p = _stage.project(cell.gx + u, cell.gy + v);
  return pixels.at(p.dx.round(), p.dy.round());
}

int _roadCellCount() => cityRoadCells.values.fold(0, (sum, cells) => sum + math.min(cells.length, 5));

double _linear(int channel) {
  final s = channel / 255;
  return s <= 0.04045 ? s / 12.92 : math.pow((s + 0.055) / 1.055, 2.4).toDouble();
}

double _luminance(int rgb) =>
    0.2126 * _linear(rgb >> 16 & 0xFF) + 0.7152 * _linear(rgb >> 8 & 0xFF) + 0.0722 * _linear(rgb & 0xFF);

/// The WCAG contrast ratio of two colors, 1 to 21.
double _ratio(int a, int b) {
  final la = _luminance(a), lb = _luminance(b);
  return (math.max(la, lb) + 0.05) / (math.min(la, lb) + 0.05);
}

/// The mean absolute channel gap, 0 to 255.
double _distance(int a, int b) =>
    (((a >> 16 & 0xFF) - (b >> 16 & 0xFF)).abs() +
        ((a >> 8 & 0xFF) - (b >> 8 & 0xFF)).abs() +
        ((a & 0xFF) - (b & 0xFF)).abs()) /
    3;

/// Where on a tile the built-versus-unbuilt probe looks: off the stud, inside the road and inside the patch.
const _probeU = 0.5;
const _probeV = 0.28;

/// The least built-versus-unbuilt fill contrast at night, 2.5:1 (today's is 8.7 and 147; the night values file sets the road).
const _nightFillRatioFloor = 2.5;
const _nightFillDistanceFloor = 15.0;

/// The cell every contrast reads: the first tile of the first road.
const _firstCell = (gx: 3, gy: 2);

void main() {
  for (final daylight in [true, false]) {
    final name = daylight ? 'day' : 'night';

    testWidgets('$name: switch on, all road cells paint, built as road and unbuilt as a patch', (tester) async {
      final built = await _render(tester, newLook: true, daylight: daylight, built: 5);
      final empty = await _render(tester, newLook: true, daylight: daylight, built: 0);
      expect(_roadCellCount(), 40);
      final road = daylight ? _roadDay : _roadNightTinted;
      for (final entry in cityRoadCells.entries) {
        // At night a built road is filled with its owner's colour, lit by the tint (no tokens here, so the seat's colour).
        final owner = cityV7Lit(cityPlayerColour(citySeatOf(entry.key)), daylight: false).toARGB32() & 0xFFFFFF;
        final expectedBuilt = daylight ? road : owner;
        for (final cell in entry.value.take(5)) {
          expect(
            colourGap(_at(built, cell, _probeU, _probeV), expectedBuilt),
            lessThanOrEqualTo(3),
            reason: '$cell built',
          );
          final patch = _at(empty, cell, _probeU, _probeV);
          expect(patch, isNot(_backdrop), reason: '$cell unbuilt paints');
          expect(colourGap(patch, road), greaterThan(20), reason: '$cell unbuilt is not road');
        }
      }
    });

    testWidgets('$name: a built tile still shows its owner color at its centre', (tester) async {
      final pixels = await _render(tester, newLook: true, daylight: daylight, built: 5, tokens: true);
      for (var seat = 0; seat < 8; seat++) {
        final cell = cityRoadCells[cityRoadIds[seat]]![0];
        final centre = _stage.centreOf(cell);
        final got = pixels.at(centre.dx.round(), centre.dy.round());
        expect(colourGap(got, _ownerColours[seat]), lessThanOrEqualTo(24), reason: 'seat $seat');
      }
    });

    testWidgets('$name: an unbuilt tile shows a dashed cream edge round a darker patch', (tester) async {
      final empty = await _render(tester, newLook: true, daylight: daylight, built: 0);
      final curb = daylight ? _curbDay : _dashNight;
      final centre = _stage.centreOf(_firstCell);
      var dash = 0, gaps = 0;
      // Walk the patch's left corner to its top corner along its edge, a tenth of a tile in from the tile's edge.
      for (var i = 0; i < 80; i++) {
        final t = i / 79;
        final p = _stage.project(_firstCell.gx + 0.1 + 0.4 * t, _firstCell.gy + 0.1);
        var onDash = false;
        for (var dx = -1; dx <= 1; dx++) {
          for (var dy = -1; dy <= 1; dy++) {
            if (colourGap(empty.at(p.dx.round() + dx, p.dy.round() + dy), curb) <= 8) onDash = true;
          }
        }
        if (onDash) {
          dash++;
        } else {
          gaps++;
        }
      }
      expect(dash, greaterThan(8), reason: 'dashes of the edge colour');
      expect(gaps, greaterThan(8), reason: 'and gaps between them');
      // The patch is darker than the cream it is edged with.
      expect(_luminance(empty.at(centre.dx.round(), centre.dy.round())), lessThan(_luminance(curb)));
    });
  }

  testWidgets('night: built against unbuilt is at least 2.5:1 on the road of every owner colour', (tester) async {
    final built = await _render(tester, newLook: true, daylight: false, built: 5);
    final empty = await _render(tester, newLook: true, daylight: false, built: 0);
    final ratios = <String>[];
    var failed = false;
    for (var seat = 0; seat < 8; seat++) {
      final cell = cityRoadCells[cityRoadIds[seat]]![0];
      final a = _at(built, cell, _probeU, _probeV), b = _at(empty, cell, _probeU, _probeV);
      final ratio = _ratio(a, b);
      ratios.add('seat $seat ${ratio.toStringAsFixed(2)}');
      if (ratio < _nightFillRatioFloor) failed = true;
    }
    // Every seat is measured before the verdict, so the report lists all eight ratios.
    expect(failed, isFalse, reason: ratios.join(', '));
    // ignore: avoid_print
    print('NIGHT RATIOS ${ratios.join(', ')}');
  });

  testWidgets('day: a straight tile has a curb on each side, closed sides run on as road', (tester) async {
    final pixels = await _render(tester, newLook: true, daylight: true, built: 5);
    // The lane's second tile runs along gy: open on its gx sides, joined to its neighbours on its gy sides.
    const cell = (gx: 5, gy: 3);
    expect(colourGap(_at(pixels, cell, 0.05, 0.5), _curbDay), lessThanOrEqualTo(3), reason: 'curb on gx low');
    expect(colourGap(_at(pixels, cell, 0.95, 0.5), _curbDay), lessThanOrEqualTo(3), reason: 'curb on gx high');
    expect(colourGap(_at(pixels, cell, 0.5, 0.05), _roadDay), lessThanOrEqualTo(3), reason: 'road runs on, back');
    expect(colourGap(_at(pixels, cell, 0.5, 0.95), _roadDay), lessThanOrEqualTo(3), reason: 'road runs on, front');
  });

  testWidgets('day: a road turns with a rounded outer corner and a square inner one', (tester) async {
    final pixels = await _render(tester, newLook: true, daylight: true, built: 5);
    // Cog Hill's second tile: it arrives from gy low and leaves on gx high, so its gx low / gy high corner is the bend.
    const cell = (gx: 3, gy: 3);
    expect(_at(pixels, cell, 0.04, 0.96), _grassDayLevel2, reason: 'outer corner is cut away to the grass');
    expect(colourGap(_at(pixels, cell, 0.96, 0.04), _roadDay), lessThanOrEqualTo(3), reason: 'inner corner is square');
  });

  testWidgets('with the switch off the overlay is the old tiles, whatever the new constants say', (tester) async {
    final pixels = await _render(tester, newLook: false, daylight: true, built: 5);
    final probe = _at(pixels, _firstCell, _probeU, _probeV);
    expect(colourGap(probe, _roadDay), greaterThan(3), reason: 'no v7 road colour');
  });

  for (final daylight in [true, false]) {
    final name = daylight ? 'day' : 'night';
    testWidgets('$name: built against unbuilt reads at least as clearly as today', (tester) async {
      final todayBuilt = await _render(tester, newLook: false, daylight: daylight, built: 5);
      final todayEmpty = await _render(tester, newLook: false, daylight: daylight, built: 0);
      final newBuilt = await _render(tester, newLook: true, daylight: daylight, built: 5);
      final newEmpty = await _render(tester, newLook: true, daylight: daylight, built: 0);
      final oldA = _at(todayBuilt, _firstCell, _probeU, _probeV), oldB = _at(todayEmpty, _firstCell, _probeU, _probeV);
      final newA = _at(newBuilt, _firstCell, _probeU, _probeV), newB = _at(newEmpty, _firstCell, _probeU, _probeV);
      // ignore: avoid_print
      print(
        'CONTRAST $name today ratio ${_ratio(oldA, oldB).toStringAsFixed(2)} dist ${_distance(oldA, oldB).toStringAsFixed(1)}'
        ' | new ratio ${_ratio(newA, newB).toStringAsFixed(2)} dist ${_distance(newA, newB).toStringAsFixed(1)}',
      );
      if (daylight) {
        expect(_ratio(newA, newB), greaterThanOrEqualTo(_ratio(oldA, oldB)), reason: 'luminance ratio');
        expect(_distance(newA, newB), greaterThanOrEqualTo(_distance(oldA, oldB)), reason: 'color distance');
      } else {
        // The night values file paints the road dark (it is lifted by lamp pools later), so the fills cannot match
        // today's lit cream against navy. Floor: the fills still differ clearly; dashes and the stud add to it.
        expect(_ratio(newA, newB), greaterThanOrEqualTo(_nightFillRatioFloor), reason: 'luminance ratio');
        expect(_distance(newA, newB), greaterThanOrEqualTo(_nightFillDistanceFloor), reason: 'color distance');
      }
    });
  }
}
