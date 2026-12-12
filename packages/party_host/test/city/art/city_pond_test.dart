import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/src/city/art/city_big_trees.dart';
import 'package:party_host/src/city/art/city_grid.dart';
import 'package:party_host/src/city/art/city_layout.dart';
import 'package:party_host/src/city/art/city_life_lamps.dart';
import 'package:party_host/src/city/art/city_life_plants.dart';
import 'package:party_host/src/city/art/city_painter.dart';
import 'package:party_host/src/city/art/city_pond.dart';
import 'package:party_host/src/city/art/city_props.dart';
import 'package:party_host/src/city/city_demo_snapshot.dart';
import 'package:toy_look/toy_look.dart';

/// Map redesign 3b: one pond on open cells, in the static layer. Colours are the art table's (art-research.md,
/// landmark palettes), written out here.

const _size = Size(1920, 1080);

const _blocks = <CityCell>[(gx: 0, gy: 0), (gx: 11, gy: 0), (gx: 11, gy: 11), (gx: 0, gy: 11)];

/// Today's lamp list (the same literal list 3a pinned): road, tile index, road tile, open cell, lamp gx, gy.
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

const _waterDay = Color(0xFF35C4F0);
const _deepDay = Color(0xFF1B8FD0);
const _shineDay = Color(0xFFBFF3FF);
const _waterNight = Color(0xFF1B6FB8);
const _glintNight = Color(0xFF3CE0FF);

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

/// How many pixels of [img] inside [box] are near [want].
int _count(_Img img, Rect box, Color want, {int tolerance = 4}) {
  var n = 0;
  for (var y = box.top.floor(); y < box.bottom.ceil(); y++) {
    for (var x = box.left.floor(); x < box.right.ceil(); x++) {
      if (_near(img.at(x, y), want, tolerance)) n++;
    }
  }
  return n;
}

/// The pond's screen box (with a margin for its ink edge).
Rect _pondBox(CityStage stage) {
  final points = [for (final p in cityPondShape()) stage.project(p.dx, p.dy)];
  expect(points, isNotEmpty);
  var box = Rect.fromPoints(points.first, points.first);
  for (final p in points) {
    box = box.expandToInclude(Rect.fromPoints(p, p));
  }
  return box.inflate(4 * stage.unit);
}

void main() {
  group('placement', () {
    test('the pond lies on at least four open cells: no road, house, Plaza, tree, bush, lamp or big tree', () {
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
        ...cityBigTreeCells(),
      };
      final cells = cityPondCells();
      expect(cells.length, greaterThanOrEqualTo(4));
      expect(cells.toSet(), hasLength(cells.length));
      for (final cell in cells) {
        expect(closed.contains(cell), isFalse, reason: '$cell is not open');
        expect(cell.gx, inInclusiveRange(0, 12));
        expect(cell.gy, inInclusiveRange(0, 12));
        expect(isCityPlazaCell(cell), isFalse);
      }
    });

    test('the outline and the midpoints of its edges stay inside the pond cells', () {
      final cells = cityPondCells().toSet();
      final shape = cityPondShape();
      expect(shape.length, greaterThanOrEqualTo(6));
      for (var i = 0; i < shape.length; i++) {
        final a = shape[i], b = shape[(i + 1) % shape.length];
        for (final t in [0.0, 0.25, 0.5, 0.75]) {
          final p = Offset.lerp(a, b, t)!;
          expect(cells.contains((gx: p.dx.floor(), gy: p.dy.floor())), isTrue, reason: 'edge point $p');
        }
      }
    });

    test('the lamp spot list is identical to today', () {
      final now = [
        for (final s in cityLampSpots())
          (s.roadId, s.tileIndex, s.cell.gx, s.cell.gy, s.open.gx, s.open.gy, s.gx, s.gy),
      ];
      expect(now, _lampSpotsToday);
    });
  });

  group('paint', () {
    testWidgets('by day: water, deep water and shine; nothing outside the pond', (tester) async {
      final stage = _stage();
      final box = _pondBox(stage);
      final img = await _render(tester, (c) => paintCityPond(c, stage, _look(), daylight: true));
      expect(_count(img, box, _waterDay), greaterThan(400), reason: 'water');
      expect(_count(img, box, _deepDay), greaterThan(150), reason: 'deep');
      expect(_count(img, box, _shineDay), greaterThan(20), reason: 'shine');
      expect(_count(img, box, _waterNight), 0, reason: 'no night colour by day');
      final whole = Rect.fromLTWH(0, 0, _size.width, _size.height);
      final all = _count(img, whole, _waterDay) + _count(img, whole, _deepDay) + _count(img, whole, _shineDay);
      final inBox = _count(img, box, _waterDay) + _count(img, box, _deepDay) + _count(img, box, _shineDay);
      expect(all, inBox, reason: 'pond colours only in the pond box');
    });

    testWidgets('at night: night water and glints, no day colours, nothing near white', (tester) async {
      final stage = _stage();
      final box = _pondBox(stage);
      final img = await _render(tester, (c) => paintCityPond(c, stage, _look(), daylight: false));
      expect(_count(img, box, _waterNight), greaterThan(400), reason: 'water');
      expect(_count(img, box, _glintNight), greaterThan(8), reason: 'glints');
      // Tolerance 1: an edge pixel blended from water and glint may come near, but never match.
      expect(_count(img, box, _waterDay, tolerance: 1), 0);
      expect(_count(img, box, _shineDay, tolerance: 1), 0);
      for (var y = box.top.floor(); y < box.bottom.ceil(); y++) {
        for (var x = box.left.floor(); x < box.right.ceil(); x++) {
          final c = img.at(x, y);
          expect(c.$1 > 230 && c.$2 > 230 && c.$3 > 230, isFalse, reason: 'near white at $x,$y');
        }
      }
    });

    testWidgets('day and night pictures differ', (tester) async {
      final stage = _stage();
      final day = await _render(tester, (c) => paintCityPond(c, stage, _look(), daylight: true));
      final night = await _render(tester, (c) => paintCityPond(c, stage, _look(), daylight: false));
      var differing = 0;
      for (var i = 0; i < day.rgba.length; i += 4) {
        if (day.rgba[i] != night.rgba[i] || day.rgba[i + 1] != night.rgba[i + 1]) differing++;
      }
      expect(differing, greaterThan(1000));
    });

    testWidgets('the static layer holds the pond, by day and at night', (tester) async {
      final stage = _stage();
      final box = _pondBox(stage);
      final snapshot = cityDemoSnapshot();
      final layout = CityLayout.compute(size: _size, board: snapshot.board, rules: snapshot.rules);
      for (final daylight in [true, false]) {
        final cache = CityStaticCache();
        addTearDown(cache.dispose);
        final painter = CityPainter(
          layout: layout,
          board: snapshot.board,
          look: _look(),
          cache: cache,
          daylight: daylight,
        );
        final img = await _render(tester, painter.paintStatic);
        final want = daylight ? _waterDay : _waterNight;
        expect(_count(img, box, want), greaterThan(400), reason: 'daylight $daylight');
      }
    });
  });
}
