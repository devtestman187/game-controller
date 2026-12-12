import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/src/city/art/city_big_trees.dart';
import 'package:party_host/src/city/art/city_grid.dart';
import 'package:party_host/src/city/art/city_layout.dart';
import 'package:party_host/src/city/art/city_life_lamps.dart';
import 'package:party_host/src/city/art/city_life_painter.dart';
import 'package:party_host/src/city/art/city_life_plants.dart';
import 'package:party_host/src/city/art/city_marks.dart';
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
  _Img(this.rgba, this.width, this.height);
  final Uint8List rgba;
  final int width;
  final int height;
  int alpha(int x, int y) => rgba[(y * width + x) * 4 + 3];
  (int, int, int) at(int x, int y) {
    final i = (y * width + x) * 4;
    return (rgba[i], rgba[i + 1], rgba[i + 2]);
  }
}

Future<_Img> _render(WidgetTester tester, void Function(Canvas canvas) draw, {Size size = _size}) async {
  final recorder = ui.PictureRecorder();
  draw(Canvas(recorder));
  final picture = recorder.endRecording();
  final image = await tester.runAsync(() => picture.toImage(size.width.round(), size.height.round()));
  final data = await tester.runAsync(() => image!.toByteData());
  final result = _Img(Uint8List.fromList(data!.buffer.asUint8List()), image!.width, image.height);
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

/// The box of every pixel [img] paints at all (alpha above zero), measured from the picture.
Rect _paintedBounds(_Img img) {
  var left = img.width, top = img.height, right = -1, bottom = -1;
  for (var y = 0; y < img.height; y++) {
    for (var x = 0; x < img.width; x++) {
      if (img.alpha(x, y) == 0) continue;
      left = math.min(left, x);
      right = math.max(right, x);
      top = math.min(top, y);
      bottom = math.max(bottom, y);
    }
  }
  expect(right, greaterThanOrEqualTo(0), reason: 'something is painted');
  return Rect.fromLTRB(left.toDouble(), top.toDouble(), right + 1.0, bottom + 1.0);
}

/// The night rim: 60% of #3CE0FF over the night water #1B6FB8, worked out by hand per channel
/// (0.4 * 27 + 0.6 * 60, 0.4 * 111 + 0.6 * 224, 0.4 * 184 + 0.6 * 255).
const _rimNightOnWater = Color.fromARGB(255, 47, 179, 227);

/// How many of 16 rays from the painted box's centre meet [rim] in their outer 30%, before the painted edge.
int _raysWithRim(_Img img, Rect bounds, Color rim, {int tolerance = 4}) {
  var hits = 0;
  for (var k = 0; k < 16; k++) {
    final angle = k * 2 * math.pi / 16;
    final dir = Offset(math.cos(angle), math.sin(angle));
    var edge = 0.0;
    for (var r = 0.0; r < bounds.width; r += 0.5) {
      final p = bounds.center + dir * r;
      final x = p.dx.floor(), y = p.dy.floor();
      if (x < 0 || y < 0 || x >= img.width || y >= img.height) break;
      if (img.alpha(x, y) > 200) edge = r;
    }
    var found = false;
    for (var r = edge * 0.7; r <= edge; r += 0.5) {
      final p = bounds.center + dir * r;
      if (_near(img.at(p.dx.floor(), p.dy.floor()), rim, tolerance)) found = true;
    }
    if (found) hits++;
  }
  return hits;
}

/// Whether the point [p] is inside the diamond whose bounding box is [bounds].
bool _inDiamond(Offset p, Rect bounds) {
  final c = bounds.center;
  return (p.dx - c.dx).abs() / (bounds.width / 2) + (p.dy - c.dy).abs() / (bounds.height / 2) < 1;
}

Rect _diamondBounds(CityStage stage, CityCell cell) {
  final d = stage.diamond(cell);
  return Rect.fromLTRB(d[3].dx, d[0].dy, d[1].dx, d[2].dy);
}

void main() {
  group('oval and rim', () {
    testWidgets('the painted pond is an oval: width over height between 1.6 and 2.4, round-cornered', (tester) async {
      final stage = _stage();
      for (final daylight in [true, false]) {
        // The shape is the water's: the day shadow of the rim (4d1) lies outside it and is measured in its own test.
        final img = await _render(tester, (c) => paintCityPond(c, stage, _look(), daylight: daylight, shadows: false));
        final bounds = _paintedBounds(img);
        final ratio = bounds.width / bounds.height;
        expect(ratio, inInclusiveRange(1.6, 2.4), reason: 'daylight $daylight box $bounds');
        // An ellipse fills pi / 4 (0.785) of its box; a box-like or notched shape fills far more or less.
        var filled = 0;
        for (var y = bounds.top.floor(); y < bounds.bottom.ceil(); y++) {
          for (var x = bounds.left.floor(); x < bounds.right.ceil(); x++) {
            if (img.alpha(x, y) > 127) filled++;
          }
        }
        expect(filled / (bounds.width * bounds.height), inInclusiveRange(0.72, 0.82), reason: 'daylight $daylight');
        // The four corners of the box stay empty.
        final cw = bounds.width * 0.12, ch = bounds.height * 0.12;
        for (final corner in [
          Rect.fromLTWH(bounds.left, bounds.top, cw, ch),
          Rect.fromLTWH(bounds.right - cw, bounds.top, cw, ch),
          Rect.fromLTWH(bounds.left, bounds.bottom - ch, cw, ch),
          Rect.fromLTWH(bounds.right - cw, bounds.bottom - ch, cw, ch),
        ]) {
          for (var y = corner.top.floor(); y < corner.bottom.ceil(); y++) {
            for (var x = corner.left.floor(); x < corner.right.ceil(); x++) {
              expect(img.alpha(x, y), 0, reason: 'corner pixel $x,$y daylight $daylight');
            }
          }
        }
      }
    });

    testWidgets('a light rim runs all round the pond inside the ink edge, by day (#BFF3FF)', (tester) async {
      final stage = _stage();
      final img = await _render(tester, (c) => paintCityPond(c, stage, _look(), daylight: true));
      expect(_raysWithRim(img, _paintedBounds(img), _shineDay), 16);
    });

    testWidgets('a light rim runs all round the pond inside the ink edge, at night (#3CE0FF at 60%)', (tester) async {
      final stage = _stage();
      final img = await _render(tester, (c) => paintCityPond(c, stage, _look(), daylight: false));
      expect(_raysWithRim(img, _paintedBounds(img), _rimNightOnWater), 16);
    });

    testWidgets('the ink edge is the outermost painted ring, by day and at night', (tester) async {
      final stage = _stage();
      final ink = _look().colors.ink;
      for (final daylight in [true, false]) {
        final img = await _render(tester, (c) => paintCityPond(c, stage, _look(), daylight: daylight));
        final bounds = _paintedBounds(img);
        final mid = bounds.center.dy.floor();
        var x = bounds.left.floor();
        while (img.alpha(x, mid) < 200) {
          x++;
        }
        final (r, g, b) = img.at(x, mid);
        final want = ((ink.r * 255).round(), (ink.g * 255).round(), (ink.b * 255).round());
        expect(
          (r - want.$1).abs() + (g - want.$2).abs() + (b - want.$3).abs(),
          lessThan(40),
          reason: 'daylight $daylight',
        );
      }
    });
  });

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

    test('guard: the pond cells cover every point of the painted outline, so a radius change without the cells fails', () {
      // A guard: it passes on the code as it is. The outline is convex, so a point is inside it when it is on the same
      // side of every edge. A bigger or moved outline reaches a tile that is not in the cell list and fails here.
      final cells = cityPondCells().toSet();
      final shape = cityPondShape();
      bool inside(Offset p) {
        var side = 0;
        for (var i = 0; i < shape.length; i++) {
          final a = shape[i], b = shape[(i + 1) % shape.length];
          final cross = (b.dx - a.dx) * (p.dy - a.dy) - (b.dy - a.dy) * (p.dx - a.dx);
          if (cross == 0) continue;
          final s = cross > 0 ? 1 : -1;
          if (side == 0) {
            side = s;
          } else if (s != side) {
            return false;
          }
        }
        return true;
      }

      // The outline lies inside the 2 by 2 block of tiles from 6 to 8 on each axis; sample that block at 0.01 steps.
      var checked = 0;
      for (var i = 0; i <= 200; i++) {
        for (var j = 0; j <= 200; j++) {
          final p = Offset(6 + i * 0.01, 11 + j * 0.01);
          if (!inside(p)) continue;
          checked++;
          expect(
            cells.contains((gx: p.dx.floor(), gy: p.dy.floor())),
            isTrue,
            reason: 'pond point $p is on no pond cell',
          );
        }
      }
      expect(checked, greaterThan(1000), reason: 'the sample covers the pond');
    });

    test('the lamp spot list is identical to today', () {
      final now = [
        for (final s in cityLampSpots())
          (s.roadId, s.tileIndex, s.cell.gx, s.cell.gy, s.open.gx, s.open.gy, s.gx, s.gy),
      ];
      expect(now, _lampSpotsToday);
    });
  });

  group('size and overlap', () {
    test('the overlap check does flag a box on a road tile', () {
      final road = _diamondBounds(_stage(), cityRoadCells.values.first.first);
      expect(_inDiamond(road.center, road), isTrue);
      expect(_inDiamond(road.centerRight + const Offset(1, 0), road), isFalse, reason: 'past a corner');
      expect(_inDiamond(road.topLeft + const Offset(1, 1), road), isFalse, reason: 'the bounding box corner is not');
    });

    for (final screen in <(Size, double)>[
      (const Size(1920, 1080), 1.0),
      (const Size(960, 540), 1.0),
      (const Size(960, 540), 2.0),
    ]) {
      testWidgets('the painted pond, rim and ink included, touches no road, Plaza, house, big tree, bush, lamp, '
          'name bar or HUD room at ${screen.$1} x${screen.$2}', (tester) async {
        final snapshot = cityDemoSnapshot();
        final layout = CityLayout.compute(size: screen.$1, board: snapshot.board, rules: snapshot.rules);
        final stage = layout.stage;
        final img = await _render(tester, (c) => paintCityPond(c, stage, _look(), daylight: true), size: screen.$1);
        final night = await _render(tester, (c) => paintCityPond(c, stage, _look(), daylight: false), size: screen.$1);
        final box = _paintedBounds(img).expandToInclude(_paintedBounds(night));
        final diamonds = {
          for (final e in cityRoadCells.entries)
            for (var i = 0; i < e.value.length; i++) 'road ${e.key} $i': _diamondBounds(stage, e.value[i]),
          for (var gx = 5; gx <= 7; gx++)
            for (var gy = 5; gy <= 7; gy++) 'plaza $gx,$gy': _diamondBounds(stage, (gx: gx, gy: gy)),
        };
        final pills = cityNamePillRects(stage, phone: false, pixelRatio: screen.$2);
        final rects = {
          for (final corner in cityDistrictBlocks.keys) 'houses $corner': layout.districtRect(corner),
          for (var i = 0; i < pills.length; i++) 'name bar $i': pills[i],
          for (final s in cityLampSpots())
            'lamp ${s.roadId} ${s.tileIndex}': Rect.fromPoints(
              stage.project(s.gx, s.gy),
              stage.project(s.gx, s.gy, 0.4),
            ).inflate(0.175 * stage.tileWidth),
          for (var i = 0; i < cityHudRooms.length; i++) 'hud $i': cityScreenRect(stage, cityHudRooms[i]),
          for (final cell in cityBigTreeCells()) 'big tree $cell': cityBigTreeCanopy(stage, cell),
          for (final bush in cityBushes()) 'bush ${bush.index}': cityBushBox(stage, bush),
        };
        expect(cityBushes(), isNotEmpty);
        expect(box.width, greaterThan(1.2 * stage.tileWidth), reason: 'a pond at least 1.2 tiles wide: $box');
        expect(stage.rect.contains(box.topLeft) && stage.rect.contains(box.bottomRight), isTrue, reason: '$box');
        // An oval does not fill its box, so the check is on the painted pixels themselves (rim and ink included):
        // each pixel that either picture paints, against each diamond and each rectangle.
        final hits = <String>{};
        for (var y = box.top.floor(); y < box.bottom.ceil(); y++) {
          for (var x = box.left.floor(); x < box.right.ceil(); x++) {
            if (img.alpha(x, y) == 0 && night.alpha(x, y) == 0) continue;
            final p = Offset(x + 0.5, y + 0.5);
            for (final e in diamonds.entries) {
              if (_inDiamond(p, e.value)) hits.add(e.key);
            }
            for (final e in rects.entries) {
              if (e.value.contains(p)) hits.add(e.key);
            }
          }
        }
        expect(hits, isEmpty, reason: 'pond painted in $box');
      });
    }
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

  group('pond ripples', () {
    // Expected values come from the spec (one ring every 3-5 s, in the pond's own colours), written out here.
    const pondCentre = Offset(7.0, 12.0);
    const dayRing = 0xBFF3FF; // the day shine #BFF3FF
    const nightRing = 0x3CE0FF; // the night glint #3CE0FF

    /// Whether [p] is inside the convex outline [shape] (the same side-of-every-edge test as the guard above).
    bool insideOutline(Offset p, List<Offset> shape) {
      var side = 0;
      for (var i = 0; i < shape.length; i++) {
        final a = shape[i], b = shape[(i + 1) % shape.length];
        final cross = (b.dx - a.dx) * (p.dy - a.dy) - (b.dy - a.dy) * (p.dx - a.dx);
        if (cross == 0) continue;
        final s = cross > 0 ? 1 : -1;
        if (side == 0) {
          side = s;
        } else if (s != side) {
          return false;
        }
      }
      return true;
    }

    test('every ring point stays inside the water outline, from 0 to 12 s in steps of 0.1 s', () {
      final shape = cityPondShape();
      var rings = 0;
      for (var i = 0; i <= 120; i++) {
        for (final ring in cityPondRipples(i * 0.1)) {
          rings++;
          for (var k = 0; k < 36; k++) {
            final p = pondCentre + Offset.fromDirection(k * 2 * math.pi / 36, ring.radiusTiles);
            expect(insideOutline(p, shape), isTrue, reason: 'ring point $p at ${i * 0.1} s');
          }
        }
      }
      expect(rings, greaterThan(0));
    });

    test('a ring starts every 3 to 5 s and grows while it fades', () {
      final starts = <double>[];
      var wasVisible = false;
      for (var i = 0; i <= 300; i++) {
        final t = i * 0.1;
        final visible = cityPondRipples(t).isNotEmpty;
        if (visible && !wasVisible) starts.add(t);
        wasVisible = visible;
      }
      expect(starts.length, greaterThanOrEqualTo(6), reason: 'starts $starts');
      for (var i = 1; i < starts.length; i++) {
        expect(starts[i] - starts[i - 1], inInclusiveRange(3.0, 5.0), reason: 'gap between starts $starts');
      }
      final early = cityPondRipples(starts.first + 0.2).first;
      final late = cityPondRipples(starts.first + 1.0).first;
      expect(late.radiusTiles, greaterThan(early.radiusTiles), reason: 'grows');
      expect(late.alpha, lessThan(early.alpha), reason: 'fades');
    });

    test('at most two rings at once', () {
      for (var i = 0; i <= 100; i++) {
        expect(cityPondRipples(i * 0.1).length, lessThanOrEqualTo(2));
      }
    });

    test('a clock at 0 shows no ring, like the still map; the first ring starts at 1 s', () {
      for (final t in [0.0, 0.5, 0.9]) {
        expect(cityPondRipples(t), isEmpty, reason: 'no ring at $t s');
      }
      expect(cityPondRipples(1.2), isNotEmpty, reason: 'the first ring is out by 1.2 s');
    });

    testWidgets('no clock: no ripple is drawn, by day or at night', (tester) async {
      final snapshot = cityDemoSnapshot();
      final layout = CityLayout.compute(size: _size, board: snapshot.board, rules: snapshot.rules);
      for (final daylight in [true, false]) {
        final log = _CallLog();
        CityLifePainter(layout: layout, look: _look(), daylight: daylight).paint(log, _size);
        final ripples = log.calls.where((c) => c == 'stroke:$dayRing' || c == 'stroke:$nightRing');
        expect(ripples, isEmpty, reason: 'daylight $daylight');
      }
    });

    testWidgets('with a clock, the ring is clipped and drawn in the look colour, before the big tree sprites', (
      tester,
    ) async {
      final snapshot = cityDemoSnapshot();
      final layout = CityLayout.compute(size: _size, board: snapshot.board, rules: snapshot.rules);
      final sprites = CityBigTreeSprites.record(layout.stage, _look(), daylight: true, pixelRatio: 1.0);
      addTearDown(sprites.dispose);
      for (final (daylight, colour) in [(true, dayRing), (false, nightRing)]) {
        final clock = CityLifeClock()..tick(const Duration(seconds: 2));
        final log = _CallLog();
        CityLifePainter(
          layout: layout,
          clock: clock,
          look: _look(),
          daylight: daylight,
          bigTrees: sprites,
        ).paint(log, _size);
        final ring = log.calls.indexOf('stroke:$colour');
        expect(ring, greaterThan(0), reason: 'a ring at 2 s, daylight $daylight');
        expect(log.calls[ring - 1], 'clipPath', reason: 'the ring is clipped to the water');
        expect(log.calls.indexOf('drawImageRect'), greaterThan(ring), reason: 'ripples before sprites');
      }
    });
  });
}

/// A canvas that logs the calls the life layer makes: the names of save, clip and image draws, and 'stroke:' with the
/// colour's rgb value for each stroked path. Anything else is accepted and ignored.
class _CallLog implements ui.Canvas {
  final calls = <String>[];

  @override
  int save() {
    calls.add('save');
    return 0;
  }

  @override
  void clipPath(ui.Path path, {bool doAntiAlias = true}) => calls.add('clipPath');

  @override
  void drawPath(ui.Path path, ui.Paint paint) {
    if (paint.style == ui.PaintingStyle.stroke) calls.add('stroke:${paint.color.toARGB32() & 0xFFFFFF}');
  }

  @override
  void drawImageRect(ui.Image image, ui.Rect source, ui.Rect destination, ui.Paint paint) => calls.add('drawImageRect');

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}
