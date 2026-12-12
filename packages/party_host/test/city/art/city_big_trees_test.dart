import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/party_host.dart' show cityLifeProvider;
import 'package:party_host/src/city/art/city_big_trees.dart';
import 'package:party_host/src/city/art/city_grid.dart';
import 'package:party_host/src/city/art/city_layout.dart';
import 'package:party_host/src/city/art/city_life_lamps.dart';
import 'package:party_host/src/city/art/city_life_plants.dart';
import 'package:party_host/src/city/art/city_map_view.dart';
import 'package:party_host/src/city/art/city_painter.dart';
import 'package:party_host/src/city/art/city_props.dart';
import 'package:party_host/src/city/city_demo_snapshot.dart';
import 'package:toy_look/toy_look.dart';

import '../../support/all_looks.dart';
import 'city_art_support.dart';

/// Map redesign 3a: four big flowering trees, one per corner zone, in the static layer. Colours are the art table's
/// (art-research.md, landmark palettes), written out here.

const _size = Size(1920, 1080);

/// The four corner districts' blocks, written out from the board's design (top, right, bottom, left vertex).
const _blocks = <CityCell>[(gx: 0, gy: 0), (gx: 11, gy: 0), (gx: 11, gy: 11), (gx: 0, gy: 11)];

/// Today's lamp list, captured before the garden work: road, tile index, road tile, open cell, lamp gx, gy.
const _lampSpotsToday = <(String, int, int, int, int, int, double, double)>[
  ('cog-hill', 0, 3, 2, 2, 2, 3.0, 2.5),
  ('cog-hill', 4, 4, 5, 3, 5, 4.0, 5.5),
  ('cog-hill-lane', 2, 5, 3, 6, 3, 6.0, 3.5),
  ('cog-hill-lane', 4, 6, 4, 6, 3, 6.5, 4.0),
  ('lantern-ridge-lane', 0, 2, 8, 1, 8, 2.0, 8.5),
  ('lantern-ridge-lane', 2, 3, 7, 2, 7, 3.0, 7.5),
  ('candy-harbour', 0, 9, 2, 8, 2, 9.0, 2.5),
  ('candy-harbour', 2, 8, 3, 7, 3, 8.0, 3.5),
  ('lantern-ridge', 0, 3, 10, 2, 10, 3.0, 10.5),
  ('lantern-ridge', 2, 4, 9, 4, 10, 4.5, 10.0),
  ('candy-harbour-lane', 0, 10, 4, 10, 3, 10.5, 4.0),
  ('pepper-park-lane', 4, 6, 8, 5, 8, 6.0, 8.5),
  ('pepper-park', 4, 8, 7, 9, 7, 9.0, 7.5),
  ('pepper-park-lane', 2, 7, 9, 6, 9, 7.0, 9.5),
  ('pepper-park-lane', 0, 8, 10, 8, 11, 8.5, 11.0),
  ('pepper-park', 0, 9, 10, 9, 11, 9.5, 11.0),
];

const _leafDayMid = Color(0xFF3FBF3F);
const _leafNightMid = Color(0xFF167A5E);

/// The night glow colours of the art table; none of them may be a road's main colour.
const _glowColours = <Color>[Color(0xFFFF7AC8), Color(0xFF7DF9FF), Color(0xFFFFE66D), Color(0xFFB388FF)];

ToyLook _look() => ToyLook.build(palette: ToyPalette.sunny, tv: false);

CityStage _stage() => CityStage.fit(_size);

class _Img {
  _Img(this.rgba, this.width);
  final Uint8List rgba;
  final int width;
  (int, int, int) at(int x, int y) {
    final i = (y * width + x) * 4;
    return (rgba[i], rgba[i + 1], rgba[i + 2]);
  }
}

Future<_Img> _render(WidgetTester tester, void Function(Canvas canvas) draw) async {
  final recorder = ui.PictureRecorder();
  draw(Canvas(recorder));
  final picture = recorder.endRecording();
  final image = await tester.runAsync(() => picture.toImage(_size.width.round(), _size.height.round()));
  final data = await tester.runAsync(() => image!.toByteData());
  final result = _Img(Uint8List.fromList(data!.buffer.asUint8List()), image!.width);
  image.dispose();
  picture.dispose();
  return result;
}

bool _near((int, int, int) c, Color want, int tolerance) {
  final r = (want.r * 255).round(), g = (want.g * 255).round(), b = (want.b * 255).round();
  return (c.$1 - r).abs() <= tolerance && (c.$2 - g).abs() <= tolerance && (c.$3 - b).abs() <= tolerance;
}

int _cheb(CityCell a, CityCell b) => math.max((a.gx - b.gx).abs(), (a.gy - b.gy).abs());

void main() {
  group('placement', () {
    test('four big trees, one in each corner zone', () {
      final cells = cityBigTreeCells();
      expect(cells, hasLength(4));
      expect(cells.toSet(), hasLength(4), reason: 'no two on one cell');
      final nearest = {
        for (final cell in cells)
          [for (var i = 0; i < 4; i++) i].reduce((a, b) => _cheb(cell, _blocks[a]) <= _cheb(cell, _blocks[b]) ? a : b),
      };
      expect(nearest, {0, 1, 2, 3}, reason: 'each corner district has one big tree nearest to it');
    });

    test('they stand on open cells: no road, house, Plaza, open centre, tree, bush or lamp cell', () {
      final closed = <CityCell>{
        for (final road in cityRoadCells.values) ...road,
        for (final block in _blocks)
          for (var dx = 0; dx < 2; dx++)
            for (var dy = 0; dy < 2; dy++) (gx: block.gx + dx, gy: block.gy + dy),
        for (var gx = 4; gx <= 8; gx++)
          for (var gy = 4; gy <= 8; gy++) (gx: gx, gy: gy),
        ...cityTreeCells(),
        for (final bush in cityBushes()) bush.cell,
        for (final spot in cityLampSpots()) ...[spot.cell, spot.open],
      };
      expect(cityBigTreeCells(), hasLength(4));
      for (final cell in cityBigTreeCells()) {
        expect(closed.contains(cell), isFalse, reason: '$cell is not open');
        expect(cell.gx, inInclusiveRange(0, 12));
        expect(cell.gy, inInclusiveRange(0, 12));
        expect(isCityPlazaCell(cell), isFalse);
      }
    });

    test('the lamp spot list is identical to today', () {
      final now = [
        for (final s in cityLampSpots())
          (s.roadId, s.tileIndex, s.cell.gx, s.cell.gy, s.open.gx, s.open.gy, s.gx, s.gy),
      ];
      expect(now, _lampSpotsToday);
    });

    test('the glow colours are none of the players main road colours', () {
      final mains = [for (var slot = 0; slot < 6; slot++) CityRoadThemeProbe.mainOf(slot)];
      for (final glow in _glowColours) {
        expect(mains, isNot(contains(glow)));
      }
    });

    test('a canopy box is a square around the crown and clear of the stage edge', () {
      final stage = _stage();
      expect(cityBigTreeCells(), hasLength(4));
      for (final cell in cityBigTreeCells()) {
        final box = cityBigTreeCanopy(stage, cell);
        expect(box.width, closeTo(68, 1e-6));
        expect(box.height, closeTo(68, 1e-6));
        expect(stage.rect.contains(box.topLeft) && stage.rect.contains(box.bottomRight), isTrue, reason: '$box');
      }
    });
  });

  group('paint', () {
    testWidgets('by day the canopy is the art table leaf green; at night the dark leaf green', (tester) async {
      final stage = _stage();
      final day = await _render(tester, (c) => paintCityBigTrees(c, stage, _look(), daylight: true));
      // The leaves alone: a halo can tint the middle of the canopy.
      final night = await _render(tester, (c) => paintCityBigTrees(c, stage, _look(), daylight: false, glow: false));
      expect(cityBigTreeCells(), hasLength(4));
      for (final cell in cityBigTreeCells()) {
        final centre = cityBigTreeCanopy(stage, cell).center;
        final x = centre.dx.round(), y = centre.dy.round();
        expect(_near(day.at(x, y), _leafDayMid, 2), isTrue, reason: 'day $cell ${day.at(x, y)}');
        expect(_near(night.at(x, y), _leafNightMid, 2), isTrue, reason: 'night $cell ${night.at(x, y)}');
      }
    });

    testWidgets('the static layer holds the big trees (not the life layer)', (tester) async {
      final stage = _stage();
      final cache = CityStaticCache();
      addTearDown(cache.dispose);
      final snapshot = cityDemoSnapshot();
      final layout = CityLayout.compute(size: _size, board: snapshot.board, rules: snapshot.rules);
      final painter = CityPainter(layout: layout, board: snapshot.board, look: _look(), cache: cache, daylight: true);
      final img = await _render(tester, painter.paintStatic);
      expect(cityBigTreeCells(), hasLength(4));
      for (final cell in cityBigTreeCells()) {
        final centre = cityBigTreeCanopy(stage, cell).center;
        expect(_near(img.at(centre.dx.round(), centre.dy.round()), _leafDayMid, 2), isTrue, reason: '$cell');
      }
    });

    testWidgets('halo pixels: only at night, only inside the canopy box, reaching 8 px past a flower', (tester) async {
      final stage = _stage();
      final withHalo = await _render(tester, (c) => paintCityBigTrees(c, stage, _look(), daylight: false));
      final noHalo = await _render(tester, (c) => paintCityBigTrees(c, stage, _look(), daylight: false, glow: false));
      final dayHalo = await _render(tester, (c) => paintCityBigTrees(c, stage, _look(), daylight: true));
      final dayPlain = await _render(tester, (c) => paintCityBigTrees(c, stage, _look(), daylight: true, glow: false));
      expect(cityBigTreeCells(), hasLength(4));

      final boxes = [for (final cell in cityBigTreeCells()) cityBigTreeCanopy(stage, cell)];
      final flowers = [for (final cell in cityBigTreeCells()) ...cityBigTreeFlowerCentres(stage, cell)];
      expect(flowers.length, greaterThanOrEqualTo(4 * 8), reason: 'at least 8 flowers on each tree');
      final perBox = List.filled(4, 0);
      var farthest = 0.0;
      for (var y = 0; y < _size.height; y++) {
        for (var x = 0; x < _size.width; x++) {
          if (withHalo.at(x, y) == noHalo.at(x, y)) continue;
          final p = Offset(x + 0.5, y + 0.5);
          final inside = boxes.indexWhere((b) => b.contains(p));
          expect(inside, isNonNegative, reason: 'halo pixel $x,$y outside every canopy box');
          perBox[inside]++;
          final gap = flowers.map((f) => (f - p).distance).reduce(math.min);
          farthest = math.max(farthest, gap - cityBigFlowerRadiusUnits);
        }
      }
      expect(listEquals(dayHalo.rgba, dayPlain.rgba), isTrue, reason: 'by day the glow switch changes nothing');
      for (var i = 0; i < 4; i++) {
        expect(perBox[i], greaterThan(300), reason: 'tree $i has a visible halo');
      }
      expect(farthest, lessThanOrEqualTo(cityBigHaloUnits + 1.5));
      expect(farthest, greaterThanOrEqualTo(cityBigHaloUnits - 3));
    });

    testWidgets('the night flowers use the glow colours, none of them near white', (tester) async {
      final stage = _stage();
      final night = await _render(tester, (c) => paintCityBigTrees(c, stage, _look(), daylight: false));
      final seen = List.filled(_glowColours.length, 0);
      for (final cell in cityBigTreeCells()) {
        for (final f in cityBigTreeFlowerCentres(stage, cell)) {
          final c = night.at(f.dx.round(), f.dy.round());
          expect(c.$1 > 230 && c.$2 > 230 && c.$3 > 230, isFalse, reason: 'near white at $f');
          for (var i = 0; i < _glowColours.length; i++) {
            if (_near(c, _glowColours[i], 6)) seen[i]++;
          }
        }
      }
      for (var i = 0; i < _glowColours.length; i++) {
        expect(seen[i], greaterThan(0), reason: 'glow colour $i is on some flower');
      }
    });
  });

  group('static cache', () {
    Future<CityPainter> pump(WidgetTester tester, {required bool daylight}) async {
      await tester.pumpWidget(const SizedBox.shrink());
      await pumpHostLook(
        tester,
        HostLook.tv,
        overrides: [cityLifeProvider.overrideWithValue(false)],
        screen: Center(
          child: SizedBox.fromSize(
            size: const Size(960, 540),
            child: CityMapView(snapshot: cityDemoSnapshot(), daylight: daylight),
          ),
        ),
      );
      tester.view.physicalSize = const Size(960, 540);
      tester.view.devicePixelRatio = 1.0;
      tester.element(find.byType(CityMapView)).markNeedsBuild();
      await tester.pump();
      final painter = tester
          .widgetList<CustomPaint>(find.descendant(of: find.byType(CityMapView), matching: find.byType(CustomPaint)))
          .map((paint) => paint.painter)
          .whereType<CityPainter>()
          .first;
      await untilBuilt(tester, painter.cache, const Size(960, 540), () {});
      return painter;
    }

    testWidgets('built once for a size, not per frame; a daylight toggle builds a new image', (tester) async {
      final night = await pump(tester, daylight: false);
      final nightCache = night.cache;
      expect(nightCache.buildCount, 1);
      for (var i = 0; i < 5; i++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
      expect(nightCache.buildCount, 1, reason: 'later frames only copy the image');
      expect(cityBigTreeCells(), hasLength(4), reason: 'the layer being cached has the big trees');

      await tester.pumpWidget(const SizedBox.shrink());
      final day = await pump(tester, daylight: true);
      expect(day.daylight, isTrue);
      expect(day.cache, isNot(same(nightCache)));
      expect(day.cache.buildCount, 1);
    });
  });
}

/// Reads a road theme's main colour for the glow colour check.
abstract final class CityRoadThemeProbe {
  static Color mainOf(int slot) => _mains[slot];
  static const _mains = <Color>[
    Color(0xFF2468CE),
    Color(0xFFF58427),
    Color(0xFF8B5CF6),
    Color(0xFF3CE2C8),
    Color(0xFFFF5FA2),
    Color(0xFFFFD23F),
  ];
}
