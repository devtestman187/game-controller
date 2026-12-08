import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/src/city/art/city_grid.dart';
import 'package:party_host/src/city/art/city_layout.dart';
import 'package:party_host/src/city/art/city_life_critters.dart';
import 'package:party_host/src/city/art/city_life_lamps.dart';
import 'package:party_host/src/city/art/city_life_painter.dart';
import 'package:party_host/src/city/art/city_props.dart';
import 'package:party_host/src/city/rules.dart';

import 'city/art/city_art_support.dart';

/// The critters of the map life (maplife2 slice 3): three rabbits that hop and pause, a flock of three birds that
/// crosses the board about every 20 s (about one crossing in three lands for 3 s), and a cat that strolls and sits.
/// The expected numbers come from the plan, not from the code.

CityLayout _layout() => CityLayout.compute(size: tvSize, board: standardBoard(), rules: CityRules.standard);

/// An open grass cell: inside the grid and not a road, district, Plaza, tree cell or lamp spot (the lamp's road
/// tile and the open cell it stands on).
bool _isOpen(CityCell cell) {
  if (cell.gx < 0 || cell.gy < 0 || cell.gx >= cityGridSide || cell.gy >= cityGridSide) return false;
  if (isCityPlazaCell(cell)) return false;
  if (cityRoadCells.values.any((road) => road.contains(cell))) return false;
  for (final block in cityDistrictBlocks.values) {
    if (cell.gx >= block.gx && cell.gx < block.gx + 2 && cell.gy >= block.gy && cell.gy < block.gy + 2) return false;
  }
  if (cityTreeCells().contains(cell)) return false;
  return !cityLampSpots().any((spot) => spot.cell == cell || spot.open == cell);
}

CityCell _cellOf(CityCritter c) => (gx: c.gx.floor(), gy: c.gy.floor());

double _dist(CityCritter a, CityCritter b) => math.sqrt(math.pow(a.gx - b.gx, 2) + math.pow(a.gy - b.gy, 2));

List<CityCritter> _of(double t, CityCritterKind kind) => [
  for (final c in cityCritters(t))
    if (c.kind == kind) c,
];

/// One critter's samples over [seconds] every [step] seconds.
List<CityCritter> _track(CityCritterKind kind, int index, double seconds, double step) => [
  for (var i = 0; i * step <= seconds; i++)
    cityCritters(i * step).firstWhere((c) => c.kind == kind && c.index == index),
];

/// A counting canvas: only the draw calls matter.
class _CountingCanvas implements ui.Canvas {
  int draws = 0;

  @override
  dynamic noSuchMethod(Invocation invocation) {
    if (invocation.memberName.toString().startsWith('Symbol("draw')) draws++;
    return null;
  }
}

void main() {
  group('the critters of the map', () {
    test('there are 3 rabbits and 1 cat at every moment, and a flock of 3 birds or none', () {
      for (var i = 0; i < 1200; i++) {
        final t = i * 0.1;
        expect(_of(t, CityCritterKind.rabbit).map((c) => c.index), [0, 1, 2], reason: 't=$t');
        expect(_of(t, CityCritterKind.cat).length, 1, reason: 't=$t');
        final birds = _of(t, CityCritterKind.bird).length;
        expect(birds == 0 || birds == 3, isTrue, reason: 't=$t birds=$birds');
      }
    });

    test('every rabbit and the cat stay in open grass cells, sampled every 0.1 s over 120 s', () {
      for (var i = 0; i <= 1200; i++) {
        for (final c in cityCritters(i * 0.1)) {
          if (c.kind == CityCritterKind.bird) continue;
          expect(_isOpen(_cellOf(c)), isTrue, reason: '${c.kind} ${c.index} at t=${i * 0.1} on ${_cellOf(c)}');
        }
      }
    });

    test('a rabbit is in an open cell at every 10 ms of its hops too', () {
      for (final c in [for (var i = 0; i <= 6000; i++) ...cityCritters(i * 0.01)]) {
        if (c.kind != CityCritterKind.rabbit) continue;
        expect(_isOpen(_cellOf(c)), isTrue, reason: 'rabbit ${c.index} on ${_cellOf(c)}');
      }
    });

    test('a bird that is on the ground or low is above an open cell', () {
      var low = 0;
      for (var i = 0; i <= 12000; i++) {
        for (final c in _of(i * 0.05, CityCritterKind.bird)) {
          if (c.height >= cityBirdLowTiles) continue;
          low++;
          expect(_isOpen(_cellOf(c)), isTrue, reason: 'bird ${c.index} low at t=${i * 0.05} on ${_cellOf(c)}');
        }
      }
      expect(low, greaterThan(0), reason: 'over 600 s some birds land');
    });

    test('a hop takes 0.4 s, a pause 1 to 3 s, and the hop is a parabola', () {
      const step = 0.01;
      for (var r = 0; r < cityRabbitCount; r++) {
        final track = _track(CityCritterKind.rabbit, r, 120, step);
        var hops = 0;
        var i = 0;
        while (i < track.length) {
          final air = track[i].height > 0;
          var j = i;
          while (j < track.length && (track[j].height > 0) == air) {
            j++;
          }
          final length = (j - i) * step;
          // The first and last runs are cut by the window; the ones between are whole.
          if (i > 0 && j < track.length) {
            if (air) {
              hops++;
              expect(length, closeTo(0.4, 0.03), reason: 'rabbit $r hop at ${i * step}');
              final peak = track.sublist(i, j).map((c) => c.height).reduce(math.max);
              expect(peak, greaterThan(0.1), reason: 'a hop is visible');
              expect(track[i + 10].height, closeTo(0.75 * peak, 0.08 * peak), reason: 'a quarter of the way up');
              expect(track[i + 20].height, closeTo(peak, 0.05 * peak), reason: 'the top is in the middle');
            } else {
              expect(length, inInclusiveRange(1.0 - 0.03, 3.0 + 0.03), reason: 'rabbit $r pause at ${i * step}');
            }
          }
          i = j;
        }
        expect(hops, greaterThan(20), reason: 'rabbit $r hops all the time');
      }
    });

    test('a rabbit moves only while it hops, and by under 1.5 tiles', () {
      final track = _track(CityCritterKind.rabbit, 1, 60, 0.01);
      for (var i = 1; i < track.length; i++) {
        final moved = _dist(track[i - 1], track[i]);
        if (track[i].height == 0 && track[i - 1].height == 0) expect(moved, 0.0, reason: 'sits at ${i * 0.01}');
        expect(moved, lessThan(1.5 / 40), reason: 'a hop covers under 1.5 tiles in 0.4 s');
      }
    });

    test('the cat walks at 0.3 tile/s and sits 4 to 8 s', () {
      const step = 0.1;
      final track = _track(CityCritterKind.cat, 0, 240, step);
      var sits = 0;
      var walkSteps = 0;
      var fastSteps = 0;
      var i = 1;
      while (i < track.length) {
        final still = _dist(track[i - 1], track[i]) < 1e-9;
        var j = i;
        while (j < track.length && (_dist(track[j - 1], track[j]) < 1e-9) == still) {
          j++;
        }
        if (still && j < track.length && i > 1) {
          sits++;
          final length = (j - i + 1) * step;
          expect(length, inInclusiveRange(4.0 - 0.2, 8.0 + 0.2), reason: 'a sit at ${i * step}');
        }
        if (!still) {
          for (var k = i; k < j; k++) {
            final speed = _dist(track[k - 1], track[k]) / step;
            expect(speed, lessThanOrEqualTo(0.3 + 1e-6), reason: 'at ${k * step}');
            walkSteps++;
            if (speed > 0.3 - 1e-6) fastSteps++;
          }
        }
        i = j;
      }
      expect(sits, greaterThan(5), reason: 'the cat sits many times in 240 s');
      expect(fastSteps / walkSteps, greaterThan(0.8), reason: 'the cat walks at 0.3 tile/s between its sits');
      expect(track.any((c) => !c.moving), isTrue);
    });

    test('the flock crosses every 20 s; the first crossing starts at 2 s; each takes under 20 s', () {
      const step = 0.05;
      final starts = <double>[];
      var present = false;
      var length = 0.0;
      final lengths = <double>[];
      for (var i = 0; i <= 12000; i++) {
        final t = i * step;
        final here = _of(t, CityCritterKind.bird).isNotEmpty;
        if (here && !present) starts.add(t);
        if (here) length += step;
        if (!here && present) {
          lengths.add(length);
          length = 0;
        }
        present = here;
      }
      expect(starts.length, 30, reason: '600 s hold 30 crossings');
      expect(starts.first, closeTo(2.0, 0.06));
      for (var k = 1; k < starts.length; k++) {
        expect(starts[k] - starts[k - 1], closeTo(20.0, 0.06), reason: 'crossing $k');
      }
      for (final l in lengths) {
        expect(l, inInclusiveRange(5.0, 19.0));
      }
    });

    test('about one crossing in three lands: exactly 10 of 30, for 3 s each, on one open cell', () {
      const step = 0.05;
      var landings = 0;
      var onGround = 0.0;
      final groundRuns = <double>[];
      for (var i = 0; i <= 12000; i++) {
        final birds = _of(i * step, CityCritterKind.bird);
        final down = birds.length == 3 && birds.every((b) => b.height == 0);
        if (down) {
          onGround += step;
          expect(birds.map(_cellOf).toSet().length, 1, reason: 'the flock lands on one cell, t=${i * step}');
          expect(birds.every((b) => !b.moving), isTrue);
        } else if (onGround > 0) {
          landings++;
          groundRuns.add(onGround);
          onGround = 0;
        }
      }
      expect(landings, 10);
      for (final run in groundRuns) {
        expect(run, closeTo(3.0, 0.15));
      }
    });

    test('a flying bird is above the ground and a landed one is on it', () {
      var flying = 0;
      var landed = 0;
      for (var i = 0; i <= 3000; i++) {
        for (final c in _of(i * 0.1, CityCritterKind.bird)) {
          if (cityCritterFlies(c)) {
            flying++;
            expect(c.height, greaterThan(0));
          } else {
            landed++;
            expect(c.height, 0.0);
          }
        }
      }
      expect(flying, greaterThan(0));
      expect(landed, greaterThan(0));
      for (final c in _of(0, CityCritterKind.rabbit) + _of(0, CityCritterKind.cat)) {
        expect(cityCritterFlies(c), isFalse);
      }
    });

    test('the same time gives the same critters, whatever was asked before', () {
      final first = cityCritters(37.3);
      cityCritters(5.0);
      cityCritters(101.7);
      expect(cityCritters(37.3), first);
      final layout = _layout();
      expect(cityCritterFrame(37.3, layout), cityCritterFrame(37.3, layout));
      expect(cityCritterFrame(37.3, layout).length, first.length);
    });

    test('at t = 0 the critters rest at their first waypoint: no birds, every rabbit and the cat still and low', () {
      final start = cityCritters(0);
      expect(_of(0, CityCritterKind.bird), isEmpty);
      expect(start.length, 4);
      for (final c in start) {
        expect(c.height, 0.0);
        expect(c.moving, isFalse);
      }
      // A rabbit pauses at least 1 s and the cat sits at least 4 s before the first move.
      for (final r in _of(0, CityCritterKind.rabbit)) {
        final later = _of(0.9, CityCritterKind.rabbit).firstWhere((x) => x.index == r.index);
        expect((later.gx, later.gy), (r.gx, r.gy), reason: 'rabbit ${r.index} rests');
      }
      final cat = _of(0, CityCritterKind.cat).single;
      final catLater = _of(3.9, CityCritterKind.cat).single;
      expect((catLater.gx, catLater.gy), (cat.gx, cat.gy));
    });

    test('the rabbits start on three different cells and the cat apart from them', () {
      final cells = cityCritters(0).map(_cellOf).toSet();
      expect(cells.length, 4);
    });

    test('depth: a landed or ground critter sorts with the plants by gx + gy', () {
      final rabbit = _of(0, CityCritterKind.rabbit).first;
      expect(cityCritterDepth(rabbit), rabbit.gx + rabbit.gy);
    });

    test('the still frame (no clock) draws the same shapes as a clock at 0', () {
      final layout = _layout();
      final still = _CountingCanvas();
      CityLifePainter(layout: layout).paint(still, tvSize);
      final zero = _CountingCanvas();
      CityLifePainter(layout: layout, clock: CityLifeClock()..tick(Duration.zero)).paint(zero, tvSize);
      expect(still.draws, zero.draws);
      expect(still.draws, greaterThan(0));
    });

    test('the critters paint a few shapes: under 60 with the flock over the board', () {
      final layout = _layout();
      final canvas = _CountingCanvas();
      final shapes = cityCritterFrame(5.0, layout);
      expect(shapes.length, 7, reason: '3 rabbits, the cat and 3 birds at 5 s');
      paintCityCritters(canvas, layout, shapes);
      expect(canvas.draws, inInclusiveRange(10, 59));
    });
  });
}
