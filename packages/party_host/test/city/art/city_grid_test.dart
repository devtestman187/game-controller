import 'dart:ui' show Offset, Rect, Size;

import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/src/city/art/city_grid.dart';

/// Whether [a] and [b] are edge-adjacent tiles: one step along x or y, never diagonal.
bool _isStep(CityCell a, CityCell b) => (a.gx - b.gx).abs() + (a.gy - b.gy).abs() == 1;

/// Whether [cell] sits inside the 2x2 district block whose top-left tile is [corner].
bool _inBlock(CityCell cell, CityCell corner) =>
    cell.gx >= corner.gx && cell.gx <= corner.gx + 1 && cell.gy >= corner.gy && cell.gy <= corner.gy + 1;

void main() {
  group('layout golden', () {
    test('every road rule lists its 5 outside tiles then its Plaza end tile, as the spec gives them', () {
      expect(cityRoadCells['cog-hill'], [
        (gx: 3, gy: 2),
        (gx: 3, gy: 3),
        (gx: 4, gy: 3),
        (gx: 4, gy: 4),
        (gx: 4, gy: 5),
        (gx: 5, gy: 5),
      ]);
      expect(cityRoadCells['candy-harbour'], [
        (gx: 9, gy: 2),
        (gx: 9, gy: 3),
        (gx: 8, gy: 3),
        (gx: 8, gy: 4),
        (gx: 8, gy: 5),
        (gx: 7, gy: 5),
      ]);
      expect(cityRoadCells['pepper-park'], [
        (gx: 9, gy: 10),
        (gx: 9, gy: 9),
        (gx: 8, gy: 9),
        (gx: 8, gy: 8),
        (gx: 8, gy: 7),
        (gx: 7, gy: 7),
      ]);
      expect(cityRoadCells['lantern-ridge'], [
        (gx: 3, gy: 10),
        (gx: 3, gy: 9),
        (gx: 4, gy: 9),
        (gx: 4, gy: 8),
        (gx: 4, gy: 7),
        (gx: 5, gy: 7),
      ]);
    });

    test('every second lane runs beside its corner road and enters the Plaza on a side-middle tile', () {
      expect(cityRoadCells['cog-hill-lane'], [
        (gx: 4, gy: 2),
        (gx: 5, gy: 2),
        (gx: 5, gy: 3),
        (gx: 5, gy: 4),
        (gx: 6, gy: 4),
        (gx: 6, gy: 5),
      ]);
      expect(cityRoadCells['candy-harbour-lane'], [
        (gx: 10, gy: 4),
        (gx: 9, gy: 4),
        (gx: 9, gy: 5),
        (gx: 9, gy: 6),
        (gx: 8, gy: 6),
        (gx: 7, gy: 6),
      ]);
      expect(cityRoadCells['pepper-park-lane'], [
        (gx: 8, gy: 10),
        (gx: 7, gy: 10),
        (gx: 7, gy: 9),
        (gx: 7, gy: 8),
        (gx: 6, gy: 8),
        (gx: 6, gy: 7),
      ]);
      expect(cityRoadCells['lantern-ridge-lane'], [
        (gx: 2, gy: 8),
        (gx: 3, gy: 8),
        (gx: 3, gy: 7),
        (gx: 3, gy: 6),
        (gx: 4, gy: 6),
        (gx: 5, gy: 6),
      ]);
    });

    test('the 40 outside road tiles are distinct, on the board, and outside every district and the Plaza', () {
      final outside = [for (final cells in cityRoadCells.values) ...cells.take(5)];
      expect(outside, hasLength(40));
      expect(outside.toSet(), hasLength(40));
      for (final cell in outside) {
        expect(cell.gx, inInclusiveRange(0, cityGridSide - 1), reason: 'gx of $cell');
        expect(cell.gy, inInclusiveRange(0, cityGridSide - 1), reason: 'gy of $cell');
        expect(isCityPlazaCell(cell), isFalse, reason: '$cell is in the Plaza');
        for (final corner in cityDistrictBlocks.values) {
          expect(_inBlock(cell, corner), isFalse, reason: '$cell is in a district block');
        }
      }
    });

    test('each road steps one edge-adjacent tile at a time, from its first tile to its Plaza end', () {
      for (final entry in cityRoadCells.entries) {
        final cells = entry.value;
        expect(cells, hasLength(6), reason: entry.key);
        for (var i = 1; i < cells.length; i++) {
          expect(_isStep(cells[i - 1], cells[i]), isTrue, reason: '${entry.key} step $i');
        }
      }
    });

    test('the 8 road ends are distinct and each sits inside the Plaza', () {
      final ends = [for (final cells in cityRoadCells.values) cells.last];
      expect(ends, hasLength(8));
      expect(ends.toSet(), hasLength(8));
      for (final end in ends) {
        expect(isCityPlazaCell(end), isTrue, reason: '$end is not in the Plaza');
      }
    });

    test('the seat order is four corners, then their four lanes, and citySeatOf reads it', () {
      expect(cityRoadIds, [
        'cog-hill',
        'candy-harbour',
        'pepper-park',
        'lantern-ridge',
        'cog-hill-lane',
        'candy-harbour-lane',
        'pepper-park-lane',
        'lantern-ridge-lane',
      ]);
      for (var seat = 0; seat < cityRoadIds.length; seat++) {
        expect(citySeatOf(cityRoadIds[seat]), seat, reason: cityRoadIds[seat]);
      }
      expect(() => citySeatOf('ferry-dock'), throwsArgumentError);
    });

    test('every road id has a cell table and every district corner names a road', () {
      expect(cityRoadCells.keys.toSet(), cityRoadIds.toSet());
      expect(cityDistrictBlocks.keys.toSet(), {'cog-hill', 'candy-harbour', 'pepper-park', 'lantern-ridge'});
    });

    test('the Plaza is the 3x3 block from 5 to 7 on both axes', () {
      expect(isCityPlazaCell((gx: 5, gy: 5)), isTrue);
      expect(isCityPlazaCell((gx: 7, gy: 7)), isTrue);
      expect(isCityPlazaCell((gx: 4, gy: 6)), isFalse);
      expect(isCityPlazaCell((gx: 6, gy: 8)), isFalse);
    });
  });

  group('projection', () {
    test('the stage at 1920x1080 puts tile corner (0, 0) at (960, 79.125) and (13, 13) at (960, 920.875)', () {
      final stage = CityStage.fit(const Size(1920, 1080));
      expect(stage.unit, 1.0);
      expect(stage.origin, Offset.zero);
      expect(stage.project(0, 0), const Offset(960, 79.125));
      expect(stage.project(13, 13), const Offset(960, 920.875));
      expect(stage.project(13, 0), const Offset(960 + 841.75, 500));
      expect(stage.project(0, 13), const Offset(960 - 841.75, 500));
    });

    test('the board outline misses the title, timer, legend and locked-in rooms and the Bolts strip', () {
      // The board grew from 120 units a tile: the old board passed the room checks too, so pin the growth.
      expect(cityTileUnits, greaterThan(120.0));
      final stage = CityStage.fit(const Size(1920, 1080));
      expect(stage.project(0, 0).dy, greaterThanOrEqualTo(70));
      expect(stage.project(13, 13).dy, lessThanOrEqualTo(922));
      // The top district's lamp disc (half a tile up, 14 units in radius) stays on the stage.
      expect(stage.project(0, 0, 0.5).dy - 14, greaterThanOrEqualTo(0));
      // The board is a diamond, so its box would cover the corners' rooms: test points along its four edges.
      final corners = [stage.project(0, 0), stage.project(13, 0), stage.project(13, 13), stage.project(0, 13)];
      final rooms = [
        const Rect.fromLTWH(48, 36, 640, 82),
        const Rect.fromLTWH(48, 780, 360, 150),
        const Rect.fromLTWH(1440, 830, 420, 64),
        Rect.fromCircle(center: const Offset(1782, 126), radius: 90),
        const Rect.fromLTWH(0, 930, 1920, 150),
      ];
      for (var i = 0; i < corners.length; i++) {
        final a = corners[i];
        final b = corners[(i + 1) % corners.length];
        for (var step = 0; step <= 100; step++) {
          final point = a + (b - a) * (step / 100);
          for (final room in rooms) {
            expect(room.contains(point), isFalse, reason: 'edge point $point inside $room');
          }
        }
      }
    });

    test('the TV frame at 960x540 scales the stage to half and puts the apex at (480, 39.5625)', () {
      final stage = CityStage.fit(const Size(960, 540));
      expect(stage.unit, 0.5);
      expect(stage.origin, Offset.zero);
      expect(stage.project(0, 0), const Offset(480, 39.5625));
      expect(stage.tileWidth, 64.75);
    });

    test('the tablet frame at 960x600 centers the stage, so its origin sits 30 units down', () {
      final stage = CityStage.fit(const Size(960, 600));
      expect(stage.unit, 0.5);
      expect(stage.origin, const Offset(0, 30));
      expect(stage.rect, const Rect.fromLTWH(0, 30, 960, 540));
    });

    test('the phone host frame at 1200x540 centers the stage, so its origin sits 120 units across', () {
      final stage = CityStage.fit(const Size(1200, 540));
      expect(stage.unit, 0.5);
      expect(stage.origin, const Offset(120, 0));
    });

    test('a tile center sits half a tile in from its corner, and a raised diamond moves up by its height', () {
      final stage = CityStage.fit(const Size(1920, 1080));
      expect(stage.centreOf((gx: 0, gy: 0)), const Offset(960, 111.5));
      expect(stage.diamond((gx: 0, gy: 0)), [
        const Offset(960, 79.125),
        const Offset(1024.75, 111.5),
        const Offset(960, 143.875),
        const Offset(895.25, 111.5),
      ]);
      expect(stage.diamond((gx: 0, gy: 0), 1).first, const Offset(960, 79.125 - 129.5));
    });
  });
}
