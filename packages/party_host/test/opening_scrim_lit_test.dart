import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/src/city/art/city_grid.dart';
import 'package:party_host/src/ui/opening_scrim.dart';

Set<CityCell> _plazaCells() => {
  for (var gx = 0; gx < cityGridSide; gx++)
    for (var gy = 0; gy < cityGridSide; gy++)
      if (isCityPlazaCell((gx: gx, gy: gy))) (gx: gx, gy: gy),
};

Set<CityCell> _districtCells(String corner) {
  final block = cityDistrictBlocks[corner]!;
  return {
    for (var dx = 0; dx < 2; dx++)
      for (var dy = 0; dy < 2; dy++) (gx: block.gx + dx, gy: block.gy + dy),
  };
}

void main() {
  const corners = ['cog-hill', 'candy-harbour', 'pepper-park', 'lantern-ridge'];

  test('beat 0 lights the four districts and the Plaza', () {
    final expected = <CityCell>{for (final corner in corners) ..._districtCells(corner), ..._plazaCells()};
    expect(openingLitCells(0, const []), expected);
    expect(expected.length, 4 * 4 + 9);
  });

  test('beat 1 lights only the seated players districts, lane seats lighting their corner', () {
    expect(openingLitCells(1, const ['cog-hill']), _districtCells('cog-hill'));
    expect(openingLitCells(1, const ['candy-harbour-lane', 'pepper-park']), <CityCell>{
      ..._districtCells('candy-harbour'),
      ..._districtCells('pepper-park'),
    });
    expect(openingLitCells(1, const []), isEmpty);
  });

  test('beat 2 lights every road cell and the Plaza', () {
    final expected = <CityCell>{for (final road in cityRoadCells.values) ...road, ..._plazaCells()};
    expect(openingLitCells(2, const []), expected);
    // Each road is an exact cityRoadCells entry (no new map data): spot-check a lane cell and a Plaza cell.
    expect(expected, containsAll(<CityCell>[(gx: 10, gy: 4), (gx: 6, gy: 6)]));
  });

  test('the scrim path leaves a lit diamond open and covers a non-lit one', () {
    const size = Size(1920, 1080);
    final stage = CityStage.fit(size);
    final lit = openingLitCells(0, const []);
    final painter = OpeningScrimPainter(stage: stage, lit: lit);
    final path = painter.scrimPath;

    final plazaCentre = stage.centreOf((gx: 6, gy: 6));
    final cornerCentre = stage.centreOf((gx: 0, gy: 0));
    final laneCentre = stage.centreOf((gx: 3, gy: 6));
    expect(lit.contains((gx: 3, gy: 6)), isFalse);
    expect(path.contains(plazaCentre), isFalse);
    expect(path.contains(cornerCentre), isFalse);
    expect(path.contains(laneCentre), isTrue);
    // Outside the board altogether is dimmed too.
    expect(path.contains(const Offset(5, 5)), isTrue);
    // Built once: the same object every time.
    expect(identical(painter.scrimPath, path), isTrue);
  });

  test('the scrim path leaves a district house column open but dims the same height over a lane', () {
    final stage = CityStage.fit(const Size(1920, 1080));
    final path = OpeningScrimPainter(stage: stage, lit: openingLitCells(0, const [])).scrimPath;
    // 0.3 tile above the middle of the back house tile, and above a lane tile.
    expect(path.contains(stage.project(0.5, 0.5, 0.3)), isFalse);
    expect(path.contains(stage.project(3.5, 6.5, 0.3)), isTrue);
  });

  test('shouldRepaint follows the stage and the lit set', () {
    final stage = CityStage.fit(const Size(1920, 1080));
    final a = OpeningScrimPainter(stage: stage, lit: openingLitCells(0, const []));
    final same = OpeningScrimPainter(stage: stage, lit: openingLitCells(0, const []));
    final other = OpeningScrimPainter(stage: stage, lit: openingLitCells(2, const []));
    expect(a.shouldRepaint(same), isFalse);
    expect(a.shouldRepaint(other), isTrue);
  });
}
