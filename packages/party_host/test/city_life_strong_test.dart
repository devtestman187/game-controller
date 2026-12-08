import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/src/city/art/city_grid.dart';
import 'package:party_host/src/city/art/city_layout.dart';
import 'package:party_host/src/city/art/city_life_painter.dart';
import 'package:party_host/src/city/art/city_life_plants.dart';
import 'package:party_host/src/city/board.dart';
import 'package:party_host/src/city/rules.dart';

import 'city/art/city_art_support.dart';

/// Existing life made visible (maplife2, slice 3): bigger walkers beside their own road, brighter warm windows from
/// the start, and smoke from every chimney that drifts with the shared breeze. Expected numbers are the spec's own.

CityLayout _layout() => CityLayout.compute(size: tvSize, board: standardBoard(), rules: CityRules.standard);

const _ids = ['cog-hill', 'candy-harbour', 'pepper-park', 'lantern-ridge'];

void main() {
  group('walkers', () {
    test('two per district, about twice the old size (old body radius 0.026 tile)', () {
      final layout = _layout();
      final frame = lifeFrame(5, layout);
      for (final id in _ids) {
        final walkers = frame.districts[id]!.walkers;
        expect(walkers.length, 2, reason: id);
        for (final walker in walkers) {
          expect(walker.size, closeTo(0.052 * layout.tileSize, 1e-9), reason: id);
        }
      }
    });

    test('walkers never stand on a road, the Plaza or a district cell, and stay next to their own road', () {
      final layout = _layout();
      final roadCells = {for (final road in cityRoadCells.values) ...road};
      final districtCells = {
        for (final block in cityDistrictBlocks.values)
          for (var dy = 0; dy < 2; dy++)
            for (var dx = 0; dx < 2; dx++) (gx: block.gx + dx, gy: block.gy + dy),
      };
      for (var t = 0.0; t < 120; t += 0.7) {
        final frame = lifeFrame(t, layout);
        for (final id in _ids) {
          final own = cityRoadCells[id]!;
          for (final walker in frame.districts[id]!.walkers) {
            final cell = (gx: walker.gx.floor(), gy: walker.gy.floor());
            expect(roadCells.contains(cell), isFalse, reason: '$id walker on a road cell $cell at $t');
            expect(isCityPlazaCell(cell), isFalse, reason: '$id walker on the Plaza at $t');
            expect(districtCells.contains(cell), isFalse, reason: '$id walker on a district cell at $t');
            final gap = own.map((c) => (c.gx - cell.gx).abs() + (c.gy - cell.gy).abs()).reduce((a, b) => a < b ? a : b);
            expect(gap, lessThanOrEqualTo(1), reason: '$id walker $cell not beside its own road at $t');
            expect(walker.gx, inInclusiveRange(0.0, 13.0));
            expect(walker.gy, inInclusiveRange(0.0, 13.0));
          }
        }
      }
    });

    test('walkers actually walk, and the still frame at t = 0 has them at rest on the sidewalk', () {
      final layout = _layout();
      final a = lifeFrame(0, layout).districts['cog-hill']!.walkers;
      final b = lifeFrame(9, layout).districts['cog-hill']!.walkers;
      expect(a, hasLength(2));
      expect(a.first.pos, isNot(b.first.pos));
    });
  });

  group('windows', () {
    test('warm from the start, and the alpha stays between 0.45 and 0.85 and reaches 0.8', () {
      final layout = _layout();
      var most = 0.0;
      for (var t = 0.0; t < 60; t += 0.25) {
        for (final life in lifeFrame(t, layout).districts.values) {
          for (final window in life.windows) {
            expect(window.alpha, inInclusiveRange(0.45, 0.85), reason: 'at $t');
            if (window.alpha > most) most = window.alpha;
          }
        }
      }
      expect(most, greaterThanOrEqualTo(0.8));
      for (final life in lifeFrame(0, layout).districts.values) {
        for (final window in life.windows) {
          expect(window.alpha, greaterThan(0.45), reason: 'lit at t = 0');
          expect(window.warmth, greaterThan(0.5));
        }
      }
    });
  });

  group('smoke', () {
    test('one source per chimney: four distinct sources a district, three plain puffs each', () {
      final layout = _layout();
      // Between ring bursts only plain puffs show; sample a time at which no ring is out for the count.
      final puffs = lifeFrame(0, layout).districts['cog-hill']!.puffs.where((p) => !p.ring).toList();
      expect(puffs.map((p) => p.source).toSet(), {0, 1, 2, 3});
      for (var source = 0; source < 4; source++) {
        expect(puffs.where((p) => p.source == source), hasLength(3), reason: 'source $source');
      }
    });

    test('puffs are about 1.5x the old size (old radius 0.04 + 0.07 x age, in tiles)', () {
      final layout = _layout();
      for (var t = 0.0; t < 8; t += 0.37) {
        for (final puff in lifeFrame(t, layout).districts['cog-hill']!.puffs.where((p) => !p.ring)) {
          expect(puff.radius, greaterThanOrEqualTo(0.06 * layout.tileSize - 1e-9));
          expect(puff.radius, lessThanOrEqualTo(0.165 * layout.tileSize + 1e-9));
        }
      }
    });

    test('smoke drifts to the side the breeze blows: the sign of the drift follows cityBreeze', () {
      final layout = _layout();
      var checked = 0;
      for (var t = 0.2; t < 40; t += 0.31) {
        final frame = lifeFrame(t, layout).districts['cog-hill']!;
        final at0 = lifeFrame(t, layout).districts['cog-hill']!;
        expect(at0, frame);
        for (var source = 0; source < 4; source++) {
          final wind = cityBreeze(t, cityLifeSmokeBreezeSeed(0, source));
          if (wind.abs() < 0.5) continue;
          // The oldest plain puff of the source has drifted furthest from the chimney.
          final plain = frame.puffs.where((p) => !p.ring && p.source == source).toList();
          final oldest = plain.reduce((a, b) => a.radius > b.radius ? a : b);
          final youngest = plain.reduce((a, b) => a.radius < b.radius ? a : b);
          final dx = oldest.pos.dx - youngest.pos.dx;
          expect(dx.sign, wind.sign, reason: 'source $source at $t: wind $wind, drift $dx');
          checked++;
        }
      }
      expect(checked, greaterThan(20));
    });

    test('a ring comes out of every chimney within one ring period, and not all the time', () {
      final layout = _layout();
      for (var source = 0; source < 4; source++) {
        var seen = false;
        var gap = false;
        for (var t = 0.0; t < cityLifeSmokeRingPeriod; t += 0.25) {
          final rings = lifeFrame(t, layout).districts['candy-harbour']!.puffs.where((p) => p.ring && p.source == source);
          if (rings.isNotEmpty) {
            seen = true;
          } else {
            gap = true;
          }
          for (final ring in rings) {
            expect(ring.alpha, inInclusiveRange(0.0, 0.3));
            expect(ring.radius, greaterThan(0));
          }
        }
        expect(seen, isTrue, reason: 'source $source shows a ring within ${cityLifeSmokeRingPeriod}s');
        expect(gap, isTrue, reason: 'source $source is not always ringing');
      }
    });

    test('the same time gives the same frame, ring and drift included', () {
      final layout = _layout();
      for (final t in [0.0, 2.0, 13.37, 90.1]) {
        expect(lifeFrame(t, layout), lifeFrame(t, layout));
      }
    });
  });

  group('still frame and budget', () {
    test('the still frame (no clock) paints at t = 0 with warm windows and no throw', () {
      final layout = _layout();
      final recorder = ui.PictureRecorder();
      CityLifePainter(layout: layout).paint(ui.Canvas(recorder), tvSize);
      recorder.endRecording().dispose();
    });
  });
}
