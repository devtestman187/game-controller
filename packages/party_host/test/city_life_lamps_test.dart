import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/party_host.dart' show cityLifeProvider;
import 'package:party_host/src/city/art/city_grid.dart';
import 'package:party_host/src/city/art/city_layout.dart';
import 'package:party_host/src/city/art/city_life_lamps.dart';
import 'package:party_host/src/city/art/city_life_painter.dart';
import 'package:party_host/src/city/art/city_map_view.dart';
import 'package:party_host/src/city/art/city_marks.dart';
import 'package:party_host/src/city/art/city_painter.dart';
import 'package:party_host/src/city/art/city_props.dart';
import 'package:party_host/src/city/art/city_scene.dart';
import 'package:party_host/src/city/board.dart';
import 'package:party_host/src/city/rules.dart';

import 'city/art/city_art_support.dart';
import 'support/all_looks.dart';

/// The lamp rules (maplife2 slice 1): where the street lamps stand, when they are lit, how the flare falls, and
/// that the life painter draws one still frame when no clock runs.

CityLayout _layout() => CityLayout.compute(size: tvSize, board: standardBoard(), rules: CityRules.standard);

/// A canvas that only counts the draw calls it gets, by method name.
class _CountingCanvas implements ui.Canvas {
  final Map<String, int> _calls = {};

  @override
  dynamic noSuchMethod(Invocation invocation) {
    _calls.update(invocation.memberName.toString(), (n) => n + 1, ifAbsent: () => 1);
    return null;
  }

  int calls(String name) => _calls['Symbol("$name")'] ?? 0;

  int get shapes => _calls.entries.where((e) => e.key.startsWith('Symbol("draw')).fold(0, (sum, e) => sum + e.value);
}

/// Every cell the lamps and critters may use: inside the grid and not a road, district, Plaza or tree cell.
bool _isOpen(CityCell cell) {
  if (cell.gx < 0 || cell.gy < 0 || cell.gx >= cityGridSide || cell.gy >= cityGridSide) return false;
  if (isCityPlazaCell(cell)) return false;
  if (cityRoadCells.values.any((road) => road.contains(cell))) return false;
  for (final block in cityDistrictBlocks.values) {
    if (cell.gx >= block.gx && cell.gx < block.gx + 2 && cell.gy >= block.gy && cell.gy < block.gy + 2) return false;
  }
  return !cityTreeCells().contains(cell);
}

const _sides = [(dx: -1, dy: 0), (dx: 0, dy: -1), (dx: 1, dy: 0), (dx: 0, dy: 1)];

CitySnapshot _snapshot(Map<String, int> built, {bool seated = true}) {
  final board = standardBoard();
  return CitySnapshot(
    board: board,
    rules: CityRules.standard,
    tilesBuilt: built,
    tokens: seated
        ? [
            for (final district in board.districts)
              if (cityRoadCells.containsKey(district.id))
                Token(playerId: 'p${district.id}', roadId: district.id, tilePosition: 0),
          ]
        : const [],
    bolts: const Bolts({}),
    hasRoadworks: false,
  );
}

Future<void> _pumpMap(
  WidgetTester tester,
  CitySnapshot snapshot, {
  required bool life,
  bool disableAnimations = false,
}) async {
  await pumpHostLook(
    tester,
    HostLook.tv,
    size: tvSize,
    // The sky animates unless it is still; with no map clock nothing else may run.
    stillSky: !life || disableAnimations,
    overrides: [cityLifeProvider.overrideWithValue(life)],
    screen: MediaQuery(
      data: MediaQueryData(size: tvSize, disableAnimations: disableAnimations),
      child: CityMapView(snapshot: snapshot),
    ),
  );
  final mapPainter = tester
      .widgetList<CustomPaint>(find.byType(CustomPaint))
      .map((paint) => paint.painter)
      .whereType<CityPainter>()
      .first;
  await untilBuilt(tester, mapPainter.cache, tvSize, () {});
  await tester.pump();
}

CityLifePainter _lifePainter(WidgetTester tester) => tester
    .widgetList<CustomPaint>(find.byType(CustomPaint))
    .map((paint) => paint.painter)
    .whereType<CityLifePainter>()
    .single;

void main() {
  group('cityLampSpots', () {
    final spots = cityLampSpots();

    test('has at most 24 lamps (3 per road), on road tiles 0, 2 and 4 only, never the Plaza tile', () {
      // The plan said about 24; the roads crowd each other and tiles with no open side get none (next test).
      expect(spots.length, inInclusiveRange(12, 24));
      for (final road in cityRoadCells.keys) {
        expect(spots.any((s) => s.roadId == road), isTrue, reason: '$road has a lamp');
      }
      for (final spot in spots) {
        expect([0, 2, 4], contains(spot.tileIndex), reason: '${spot.roadId} ${spot.tileIndex}');
        expect(cityRoadCells.keys, contains(spot.roadId));
        expect(isCityPlazaCell(cityRoadCells[spot.roadId]![spot.tileIndex]), isFalse);
      }
      expect({for (final s in spots) cityLampKey(s.roadId, s.tileIndex)}, hasLength(spots.length));
      for (final road in cityRoadCells.keys) {
        expect(spots.where((s) => s.roadId == road).length, lessThanOrEqualTo(3), reason: road);
      }
    });

    test('every lamp stands on the edge between its road tile and an open cell beside it', () {
      for (final spot in spots) {
        final tile = cityRoadCells[spot.roadId]![spot.tileIndex];
        expect(spot.cell, tile);
        expect(_isOpen(spot.open), isTrue, reason: '${spot.roadId} ${spot.tileIndex} open side ${spot.open}');
        expect((spot.open.gx - tile.gx).abs() + (spot.open.gy - tile.gy).abs(), 1);
        expect(spot.gx, (tile.gx + spot.open.gx + 1) / 2);
        expect(spot.gy, (tile.gy + spot.open.gy + 1) / 2);
      }
    });

    test('a road tile 0, 2 or 4 with no lamp has no open side at all', () {
      final have = {for (final s in spots) cityLampKey(s.roadId, s.tileIndex)};
      for (final entry in cityRoadCells.entries) {
        for (final index in [0, 2, 4]) {
          if (have.contains(cityLampKey(entry.key, index))) continue;
          final tile = entry.value[index];
          for (final side in _sides) {
            expect(_isOpen((gx: tile.gx + side.dx, gy: tile.gy + side.dy)), isFalse, reason: '${entry.key} $index');
          }
        }
      }
    });

    test('is the same list on every call', () {
      expect(cityLampSpots(), equals(cityLampSpots()));
    });
  });

  group('lit lamps', () {
    final layout = _layout();

    Set<String> litKeys(Map<String, int> built) => {
      for (final lamp in cityLampFrame(0, layout, built, const {}))
        if (lamp.lit) cityLampKey(lamp.roadId, lamp.tileIndex),
    };

    test('a lamp is lit iff its road tile is built: built count n lights the lamps on tiles below n', () {
      final spots = cityLampSpots();
      for (var n = 0; n <= 6; n++) {
        final expected = {
          for (final s in spots)
            if (s.roadId == 'cog-hill' && s.tileIndex < n) cityLampKey(s.roadId, s.tileIndex),
        };
        expect(litKeys({'cog-hill': n}), expected, reason: 'built $n');
      }
      expect(litKeys(const {}), isEmpty, reason: 'nothing built, every lamp dark');
    });

    test('built 1, 3 and 5 light the lamps on tiles 0, 0+2 and 0+2+4 of a road', () {
      final tiles = {
        for (final n in [1, 3, 5])
          n: {
            for (final key in litKeys({'pepper-park': n})) int.parse(key.split(':').last),
          },
      };
      final all = {for (final s in cityLampSpots().where((s) => s.roadId == 'pepper-park')) s.tileIndex};
      expect(tiles[1], all.where((i) => i < 1).toSet());
      expect(tiles[3], all.where((i) => i < 3).toSet());
      expect(tiles[5], all.where((i) => i < 5).toSet());
    });

    test('the lit lamps are the same tiles the overlay draws built (a seated road, tile i built when i < count)', () {
      final seated = CityScene.from(_snapshot({'cog-hill': 3, 'candy-harbour': 3}));
      final built = cityLampBuilt(seated);
      expect(built['cog-hill'], 3);
      // The overlay's built tiles of cog-hill with count 3 are tiles 0, 1 and 2.
      const overlayBuilt = {0, 1, 2};
      final lit = {
        for (final lamp in cityLampFrame(0, layout, built, const {}))
          if (lamp.lit && lamp.roadId == 'cog-hill') lamp.tileIndex,
      };
      final expected = {for (final s in cityLampSpots().where((s) => s.roadId == 'cog-hill')) s.tileIndex}
          .where(overlayBuilt.contains)
          .toSet();
      expect(lit, expected);
      expect(lit, isNotEmpty);
      // An unseated road is drawn all unbuilt by the overlay, so its lamps stay dark.
      final unseated = cityLampBuilt(CityScene.from(_snapshot({'cog-hill': 3}, seated: false)));
      expect(litKeys(unseated), isEmpty);
    });

    test('a lamp has a pole, a head above it, and a glow only when lit', () {
      final lamps = cityLampFrame(0, layout, {'cog-hill': 5}, const {});
      for (final lamp in lamps) {
        expect(lamp.head.dy, lessThan(lamp.base.dy), reason: 'the head is above the pole foot');
        if (lamp.lit) {
          expect(lamp.glowRadius, greaterThan(0));
          expect(lamp.glowAlpha, greaterThan(0));
        } else {
          expect(lamp.glowRadius, 0);
        }
      }
    });

    test('is deterministic', () {
      final built = {'cog-hill': 5, 'lantern-ridge': 3};
      final since = {cityLampKey('cog-hill', 0): 1.0};
      expect(cityLampFrame(2.3, layout, built, since), cityLampFrame(2.3, layout, built, since));
    });
  });

  group('cityLampGlow', () {
    const tiles = cityLampSteadyTiles;

    test('the constants are the plan numbers: peak 0.35 tile, rest 0.2 tile, flare 0.8 s', () {
      expect(cityLampPeakTiles, 0.35);
      expect(cityLampSteadyTiles, 0.2);
      expect(cityLampFlareSeconds, 0.8);
    });

    test('no flare and no flicker in the still frame (no litSince, t = 0)', () {
      final glow = cityLampGlow(t: 0, litSince: null, seed: 3);
      expect(glow.diameterTiles, tiles);
    });

    test('the flare peaks at 0.35 tile within the first 0.8 s and is back to 0.2 tile at 0.8 s', () {
      var peak = 0.0;
      var peakAt = 0.0;
      for (var age = 0.0; age <= 0.8; age += 0.01) {
        final d = cityLampGlow(t: 10 + age, litSince: 10, seed: 1).diameterTiles;
        if (d > peak) {
          peak = d;
          peakAt = age;
        }
      }
      expect(peak, closeTo(0.35, 0.005));
      expect(peakAt, lessThan(0.4));
      expect(cityLampGlow(t: 10.8, litSince: 10, seed: 1).diameterTiles, closeTo(0.2, 0.011));
      expect(cityLampGlow(t: 10, litSince: 10, seed: 1).diameterTiles, lessThan(tiles), reason: 'it starts below rest');
    });

    test('after the flare it falls steadily from the peak, never rising again, until it rests', () {
      var last = double.infinity;
      for (var age = peakAge; age <= 0.8; age += 0.05) {
        final d = cityLampGlow(t: 5 + age, litSince: 5, seed: 2).diameterTiles;
        expect(d, lessThanOrEqualTo(last + 1e-9), reason: 'age $age');
        last = d;
      }
    });

    test('the flicker after the flare stays within 5 percent of rest and does move', () {
      final seen = <double>{};
      for (var t = 3.0; t < 60; t += 0.37) {
        final d = cityLampGlow(t: t, litSince: null, seed: 4).diameterTiles;
        expect(d, inInclusiveRange(tiles * 0.95, tiles * 1.05));
        seen.add(d);
      }
      expect(seen.length, greaterThan(10));
    });

    test('is a pure function of its arguments', () {
      expect(cityLampGlow(t: 7.7, litSince: 7.1, seed: 5), cityLampGlow(t: 7.7, litSince: 7.1, seed: 5));
    });
  });

  group('road lamps and name pills', () {
    // The lamp painter's pole width and head radius, in tile widths (city_life_lamps.dart, lines 43 to 46). They are
    // private there, so the same numbers are kept here. The pole's height, the head's place and the peak glow come
    // from the lamp frame and cityLampPeakTiles.
    const poleWidthTiles = 0.04;
    const headRadiusTiles = 0.085;
    const poleSamples = 10;
    const frames = [
      (name: 'TV', size: ui.Size(960, 540), pixelRatio: 2.0),
      (name: 'tablet', size: ui.Size(960, 600), pixelRatio: 1.333),
    ];

    // The point on [rect] nearest to [point]; [point] itself when it lies inside the rectangle.
    double clampTo(double v, double lo, double hi) => v < lo ? lo : (v > hi ? hi : v);
    double gapTo(ui.Offset point, ui.Rect rect) {
      final nearest = ui.Offset(clampTo(point.dx, rect.left, rect.right), clampTo(point.dy, rect.top, rect.bottom));
      return (point - nearest).distance;
    }

    for (final frame in frames) {
      test('keeps every road lamp clear of every name pill on the ${frame.name}', () {
        final layout = CityLayout.compute(size: frame.size, board: standardBoard(), rules: CityRules.standard);
        final pills = cityNamePillRects(layout.stage, phone: false, pixelRatio: frame.pixelRatio);
        expect(pills, hasLength(5), reason: 'the Plaza and the four districts');
        final tile = layout.tileSize;
        final poleHalfWidth = poleWidthTiles * tile / 2;
        final headRadius = headRadiusTiles * tile;
        final glowRadius = cityLampPeakTiles * tile / 2;
        // Every road full built, so every lamp is in the frame whatever its state.
        final built = {for (final road in cityRoadCells.keys) road: 6};
        final lamps = cityLampFrame(0, layout, built, const {});
        expect(lamps, isNotEmpty);
        final overlaps = <String>[];
        for (final lamp in lamps) {
          final name = '${lamp.roadId} tile ${lamp.tileIndex}';
          for (var i = 0; i < pills.length; i++) {
            final pill = pills[i];
            for (var step = 0; step <= poleSamples; step++) {
              final point = lamp.base + (lamp.head - lamp.base) * (step / poleSamples);
              if (gapTo(point, pill) <= poleHalfWidth) overlaps.add('$name pole vs pill $i');
            }
            if (gapTo(lamp.head, pill) <= headRadius) overlaps.add('$name head vs pill $i');
            if (gapTo(lamp.head, pill) <= glowRadius) overlaps.add('$name glow vs pill $i');
          }
        }
        expect(overlaps, isEmpty, reason: 'on the ${frame.name} frame, pill 0 is the Plaza: $overlaps');
      });
    }
  });

  group('the life painter on screen', () {
    testWidgets('with no clock it is mounted and paints the still frame: lamps lit from built counts', (tester) async {
      await _pumpMap(tester, _snapshot({'cog-hill': 5}), life: false);
      final painter = _lifePainter(tester);
      expect(painter.clock, isNull);
      expect(painter.built['cog-hill'], 5);
      await tester.pumpAndSettle();
      expect(tester.binding.transientCallbackCount, 0, reason: 'no ticker runs');
      final cogLamps = cityLampSpots().where((s) => s.roadId == 'cog-hill').length;
      final dark = _CountingCanvas();
      CityLifePainter(layout: painter.layout).paint(dark, tvSize);
      final lit = _CountingCanvas();
      painter.paint(lit, tvSize);
      expect(lit.calls('drawCircle') - dark.calls('drawCircle'), cogLamps, reason: 'one glow per lit lamp');
      expect(tester.takeException(), isNull);
    });

    testWidgets('under reduced motion there is no ticker and the still frame still draws the lit lamps', (
      tester,
    ) async {
      await _pumpMap(tester, _snapshot({'lantern-ridge': 3}), life: true, disableAnimations: true);
      final painter = _lifePainter(tester);
      expect(painter.clock, isNull);
      await tester.pump(const Duration(milliseconds: 500));
      expect(tester.binding.transientCallbackCount, 0);
      final lit = _CountingCanvas();
      painter.paint(lit, tvSize);
      final dark = _CountingCanvas();
      CityLifePainter(layout: painter.layout).paint(dark, tvSize);
      final lanterns = cityLampSpots().where((s) => s.roadId == 'lantern-ridge' && s.tileIndex < 3).length;
      expect(lanterns, greaterThan(0));
      expect(lit.calls('drawCircle') - dark.calls('drawCircle'), lanterns);
      expect(tester.takeException(), isNull);
    });

    testWidgets('a lamp that turns lit after mount flares from the clock time; lamps lit at mount do not', (
      tester,
    ) async {
      final two = cityLampSpots().firstWhere((s) => s.tileIndex == 2 && cityDistrictBlocks.containsKey(s.roadId));
      final snapshot = ValueNotifier(_snapshot({two.roadId: 1}));
      final calm = ValueNotifier(false);
      await pumpHostLook(
        tester,
        HostLook.tv,
        size: tvSize,
        stillSky: false,
        overrides: [cityLifeProvider.overrideWithValue(true)],
        screen: ValueListenableBuilder<bool>(
          valueListenable: calm,
          builder: (context, calmOn, _) => MediaQuery(
            data: MediaQueryData(size: tvSize, disableAnimations: calmOn),
            child: ValueListenableBuilder<CitySnapshot>(
              valueListenable: snapshot,
              builder: (context, value, _) => CityMapView(snapshot: value),
            ),
          ),
        ),
      );
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(_lifePainter(tester).litSince, isEmpty, reason: 'tile 0 was lit at mount: no flare');
      final lampTwo = cityLampKey(two.roadId, 2);
      snapshot.value = _snapshot({two.roadId: 3});
      await tester.pump();
      final painter = _lifePainter(tester);
      expect(painter.litSince.keys, [lampTwo], reason: 'only the lamp that turned lit flares');
      expect(painter.litSince[lampTwo], closeTo(painter.clock!.value, 1e-9));
      // Reduced motion ends the life: the flare times go with the clock.
      calm.value = true;
      await tester.pump();
      expect(_lifePainter(tester).clock, isNull);
      expect(_lifePainter(tester).litSince, isEmpty);
      expect(tester.takeException(), isNull);
    });

    test('the shape count per frame stays under 400 with every lamp lit and the clock well along', () {
      final clock = CityLifeClock()..tick(const Duration(seconds: 37));
      final all = {for (final road in cityRoadCells.keys) road: 6};
      final canvas = _CountingCanvas();
      CityLifePainter(layout: _layout(), clock: clock, built: all).paint(canvas, tvSize);
      // ignore: avoid_print
      print('life shapes per frame: ${canvas.shapes}');
      expect(canvas.shapes, greaterThan(100), reason: 'windows, walkers, smoke and lamps are all there');
      expect(canvas.shapes, lessThan(400));
    });

    testWidgets('timing probe: 200 life frames at 1920x1080, mean and worst paint time (no assertion)', (tester) async {
      const size = Size(1920, 1080);
      final layout = CityLayout.compute(size: size, board: standardBoard(), rules: CityRules.standard);
      final clock = CityLifeClock();
      final all = {for (final road in cityRoadCells.keys) road: 6};
      final painter = CityLifePainter(layout: layout, clock: clock, built: all);
      final times = <int>[];
      for (var i = 0; i < 200; i++) {
        clock.tick(Duration(milliseconds: 50 * (i + 1)));
        final recorder = ui.PictureRecorder();
        final watch = Stopwatch()..start();
        painter.paint(ui.Canvas(recorder), size);
        final picture = recorder.endRecording();
        watch.stop();
        picture.dispose();
        times.add(watch.elapsedMicroseconds);
      }
      final mean = times.reduce((a, b) => a + b) / times.length;
      final worst = times.reduce((a, b) => a > b ? a : b);
      // ignore: avoid_print
      print(
        'life paint 200 frames at 1920x1080: mean ${(mean / 1000).toStringAsFixed(3)} ms, '
        'worst ${(worst / 1000).toStringAsFixed(3)} ms',
      );
    });
  });
}

/// The flare's peak comes within the first half of its second; the fall is checked from here on.
const peakAge = 0.15;
