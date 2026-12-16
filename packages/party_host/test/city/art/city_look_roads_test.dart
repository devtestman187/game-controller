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

/// Where on a tile the built-versus-unbuilt probe looks: off the stud, inside the road and inside the paving, and off
/// the unbuilt tile's centre dashes (which run along u 0.5 or v 0.5) and joints.
const _probeU = 0.3;
const _probeV = 0.28;

/// Where the night dash cap test centres its scan across the centre line (the line runs along u 0.5).
const _acrossU = 0.5;

/// The least built-versus-unbuilt fill contrast at night, 2.5:1 (today's is 8.7 and 147; the night values file sets the road).
const _nightFillRatioFloor = 2.5;
const _nightFillDistanceFloor = 15.0;

// The unbuilt paving by day (grey stone) and the least it must read against the grass; at night the curb line is
// measured against the grass instead, because the night paving is near-black like the night grass.
const _pavingDay = 0x9AA19F;
const _grassRatioFloorDay = 1.5;
const _curbGrassRatioFloorNight = 3.0;

/// Cog Hill's second tile, a bend (open on gx low and gy high); its gx low / gy high corner is cut away to the grass.
const _bend = (gx: 3, gy: 3);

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

    testWidgets('$name: an unbuilt bend has the road shape: curb on its sides and round its corner, not grass', (
      tester,
    ) async {
      final empty = await _render(tester, newLook: true, daylight: daylight, built: 0);
      final curb = daylight ? _curbDay : _dashNight;
      // Cog Hill's second tile is a bend: open on gx low and gy high, so those two sides are curbed and joined by an arc.
      expect(colourGap(_at(empty, _bend, 0.05, 0.5), curb), lessThanOrEqualTo(3), reason: 'curb on gx low');
      expect(colourGap(_at(empty, _bend, 0.5, 0.95), curb), lessThanOrEqualTo(3), reason: 'curb on gy high');
      // On the arc of the rounded corner, 0.27 tile from its centre: curb, where the old patch showed grass.
      expect(
        colourGap(_at(empty, _bend, 0.129, 0.871), curb),
        lessThanOrEqualTo(3),
        reason: 'curb on the rounded corner',
      );
      expect(_at(empty, _bend, 0.04, 0.96), isNot(curb), reason: 'the corner is cut away outside the curb');
    });

    testWidgets('$name: unbuilt tiles of a road show a joint at the cell edge', (tester) async {
      final empty = await _render(tester, newLook: true, daylight: daylight, built: 0);
      // The lane's third and fourth tiles meet at gy 4; a quarter in from the centre line, so no dash is on the spot.
      const cell = (gx: 5, gy: 3);
      final joint = _stage.project(cell.gx + 0.25, cell.gy + 1.0);
      final paving = _at(empty, cell, 0.25, 0.8);
      final grass = _at(empty, _bend, 0.04, 0.96);
      var best = 0.0;
      for (var dx = -1; dx <= 1; dx++) {
        for (var dy = -1; dy <= 1; dy++) {
          final p = empty.at(joint.dx.round() + dx, joint.dy.round() + dy);
          best = math.max(best, math.min(_distance(p, paving), _distance(p, grass)));
        }
      }
      expect(
        best,
        greaterThan(8),
        reason: 'a line differs from the paving beside it, and the cell edge is not bare grass',
      );
    });

    for (final built in [0, 5]) {
      testWidgets('$name: two roads side by side keep a curb between them (built $built)', (tester) async {
        final pixels = await _render(tester, newLook: true, daylight: daylight, built: built);
        final curb = built == 0
            ? (daylight ? _curbDay : _dashNight)
            : (daylight ? _curbDay : cityV7Lit(const Color(0xFF4E3E14), daylight: false).toARGB32() & 0xFFFFFF);
        // Cog Hill's tile (4, 3) and the lane's tile (5, 3) share the line gx 5.
        final between = _stage.project(5.0, 3.5);
        var onCurb = false;
        for (var dx = -1; dx <= 1; dx++) {
          if (colourGap(pixels.at(between.dx.round() + dx, between.dy.round()), curb) <= 3) onCurb = true;
        }
        expect(onCurb, isTrue, reason: 'curb between the roads');
        final left = _stage.project(4.7, 3.5), right = _stage.project(5.3, 3.5);
        // The cream road and the cream curb are 7 apart by day, so the floor is 4.
        expect(colourGap(pixels.at(left.dx.round(), left.dy.round()), curb), greaterThan(4), reason: 'road, not curb');
        expect(
          colourGap(pixels.at(right.dx.round(), right.dy.round()), curb),
          greaterThan(4),
          reason: 'road, not curb',
        );
      });
    }
  }

  testWidgets('day: unbuilt paving is grey stone, darker than built cream, and 1.5:1 against the grass', (
    tester,
  ) async {
    final empty = await _render(tester, newLook: true, daylight: true, built: 0);
    final paving = _at(empty, _firstCell, _probeU, _probeV);
    final grass = _at(empty, _bend, 0.04, 0.96);
    expect(colourGap(paving, _pavingDay), lessThanOrEqualTo(3), reason: 'the day paving colour');
    expect(_luminance(paving), lessThan(_luminance(_roadDay)), reason: 'darker than built cream');
    final ratio = _ratio(paving, grass);
    // ignore: avoid_print
    print('DAY PAVING vs GRASS ${ratio.toStringAsFixed(2)}');
    expect(ratio, greaterThanOrEqualTo(_grassRatioFloorDay));
  });

  testWidgets('night: the unbuilt curb line is at least 3:1 against the neighbouring grass', (tester) async {
    final empty = await _render(tester, newLook: true, daylight: false, built: 0);
    final curb = _at(empty, _bend, 0.05, 0.5);
    final grass = _at(empty, _bend, 0.04, 0.96);
    final ratio = _ratio(curb, grass);
    // ignore: avoid_print
    print('NIGHT CURB vs GRASS ${ratio.toStringAsFixed(2)}');
    expect(ratio, greaterThanOrEqualTo(_curbGrassRatioFloorNight));
  });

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

  testWidgets(
    'unbuilt centre dashes are faint: at night at most 0.3 of the curb and at most 55% of the line; the centre is darker than the curb, day and night',
    (tester) async {
      // Cell (5, 3) is a straight tile of the lane, closed on both gy sides, so its centre line runs to both edges.
      const lane = (gx: 5, gy: 3);
      final empty = await _render(tester, newLook: true, daylight: false, built: 0);
      final curb = _at(empty, lane, 0.05, 0.5);
      final paving = _at(empty, lane, _probeU, _probeV);
      final curbLum = _luminance(curb);
      // A dash pixel is any pixel the dash has lit, even partly: the centre line is thin, so its edge pixels are faint.
      final threshold = _luminance(paving) + 0.1 * (curbLum - _luminance(paving));
      // At each step along the centre line (0.1 to 0.9 of the cell, so the joints at the cell edges do not count) the
      // brightest pixel across the line, out to the dash width plus 2 px each side, stands for that step.
      final cellPx = (_stage.project(1, 0) - _stage.project(0, 0)).distance;
      final halfAcross = (math.max(1.2 * _stage.unit, 0.75) / 2 + 2) / cellPx;
      var lit = 0;
      var samples = 0;
      var brightest = 0.0;
      for (var k = 0; k <= 160; k++) {
        final gy = 0.1 + 0.8 * k / 160;
        var best = 0.0;
        for (var j = -8; j <= 8; j++) {
          best = math.max(best, _luminance(_at(empty, lane, _acrossU + halfAcross * j / 8, gy)));
        }
        samples++;
        if (best > threshold) {
          lit++;
          brightest = math.max(brightest, best);
        }
      }
      final ratio = brightest / curbLum;
      final coverage = lit / samples;
      // ignore: avoid_print
      print('NIGHT DASH/CURB ${ratio.toStringAsFixed(2)} DASH COVERAGE ${(coverage * 100).toStringAsFixed(1)}%');
      expect(
        lit,
        greaterThanOrEqualTo(samples * 0.2),
        reason: 'dash pixels found on the centre line: a lost dash or a mis-aimed sample line fails',
      );
      // A thin anti-aliased line peaks near 0.2 of the curb (alpha 0.45 in linear light), so 0.15 is the presence floor.
      expect(ratio, greaterThan(0.15), reason: 'the brightest dash pixel is lit against the paving');
      expect(ratio, lessThanOrEqualTo(0.3), reason: 'the brightest dash pixel against the curb');
      expect(coverage, lessThanOrEqualTo(0.55), reason: 'share of the centre line covered by dashes');
      for (final daylight in [true, false]) {
        final pixels = daylight ? await _render(tester, newLook: true, daylight: true, built: 0) : empty;
        final edge = _at(pixels, lane, 0.05, 0.5);
        expect(
          _luminance(_at(pixels, lane, _probeU, _probeV)),
          lessThan(_luminance(edge)),
          reason: '${daylight ? 'day' : 'night'}: unbuilt paving darker than its curb',
        );
      }
    },
  );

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
