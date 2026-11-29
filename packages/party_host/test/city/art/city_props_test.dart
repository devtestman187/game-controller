import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/src/city/art/city_grid.dart';
import 'package:party_host/src/city/art/city_marks.dart';
import 'package:party_host/src/city/art/city_props.dart';
import 'package:toy_look/toy_look.dart';

import '../../support/pixels.dart';

/// The screen the props are drawn on in the pixel tests: a half-scale stage, 0.5 screen pixels per unit.
const _width = 960;
const _height = 540;
final _roomSize = ui.Size(_width.toDouble(), _height.toDouble());

/// How far a channel of a pixel may be from the colour it should be, 0 to 255; a colour drawn on an
/// antialiased edge is not exact, an interior pixel is.
const _colourTolerance = 2;

/// The look the props are drawn in.
final _look = ToyLook.build(palette: ToyPalette.sunny, tv: true);

/// A district is a block this many tiles square, as city_props.dart lays it out.
const _districtTiles = 2.0;

/// The lamp's top, in tiles above its outer corner, and its pole width and disc radius in design units, as
/// city_props.dart draws them.
const _lampHeightTiles = 0.5;
const _lampPoleUnits = 6.0;
const _lampDiscUnits = 14.0;

/// How many points along the pole are checked against each name pill.
const _poleSamples = 10;

/// The frames the name pills are checked on: the TV and the tablet, each with its device pixel ratio.
const _pillFrames = [
  (name: 'TV', size: ui.Size(960, 540), pixelRatio: 2.0),
  (name: 'tablet', size: ui.Size(960, 600), pixelRatio: 1.333),
];

/// The point on [rect] nearest to [point]; [point] itself when it lies inside the rectangle.
ui.Offset _nearestOnRect(ui.Offset point, ui.Rect rect) =>
    ui.Offset(math.min(math.max(point.dx, rect.left), rect.right), math.min(math.max(point.dy, rect.top), rect.bottom));

/// Whether [cell] lies in the 2x2 district block whose top-left tile is [corner].
bool _inBlock(CityCell cell, CityCell corner) =>
    cell.gx >= corner.gx && cell.gx <= corner.gx + 1 && cell.gy >= corner.gy && cell.gy <= corner.gy + 1;

/// Whether [cell] lies in the open 5x5 centre the trees keep off, tile indices 4 to 8.
bool _inCentre(CityCell cell) => cell.gx >= 4 && cell.gx <= 8 && cell.gy >= 4 && cell.gy <= 8;

/// Paints with [paint] onto a [_width] by [_height] canvas and reads the picture back.
Future<Pixels> _render(WidgetTester tester, void Function(ui.Canvas canvas, CityStage stage) paint) async {
  final bytes = await tester.runAsync(() async {
    final recorder = ui.PictureRecorder();
    paint(ui.Canvas(recorder), CityStage.fit(_roomSize));
    final image = await recorder.endRecording().toImage(_width, _height);
    final data = await image.toByteData();
    image.dispose();
    return data;
  });
  if (bytes == null) fail('the props drew no pixels');
  return Pixels(bytes.buffer.asUint8List(), _width);
}

void main() {
  group('cityTreeCells', () {
    test('places 18 distinct trees', () {
      final trees = cityTreeCells();
      expect(trees, hasLength(18));
      expect(trees.toSet(), hasLength(18));
    });

    test('keeps every tree off every road and lane tile', () {
      final road = {for (final cells in cityRoadCells.values) ...cells};
      for (final tree in cityTreeCells()) {
        expect(road.contains(tree), isFalse, reason: 'tree at (${tree.gx}, ${tree.gy}) is on a road');
      }
    });

    test('keeps every tree off every district block and the open 5x5 centre', () {
      for (final tree in cityTreeCells()) {
        final inBlock = cityDistrictBlocks.values.any((corner) => _inBlock(tree, corner));
        expect(inBlock, isFalse, reason: 'tree at (${tree.gx}, ${tree.gy}) is in a district block');
        expect(_inCentre(tree), isFalse, reason: 'tree at (${tree.gx}, ${tree.gy}) is in the centre');
      }
    });

    test('keeps every tree on the 13x13 board', () {
      for (final tree in cityTreeCells()) {
        expect(tree.gx, inInclusiveRange(0, cityGridSide - 1));
        expect(tree.gy, inInclusiveRange(0, cityGridSide - 1));
      }
    });

    test('sorts the trees back to front by gx + gy', () {
      final depths = [for (final tree in cityTreeCells()) tree.gx + tree.gy];
      for (var i = 1; i < depths.length; i++) {
        expect(depths[i], greaterThanOrEqualTo(depths[i - 1]), reason: 'tree $i is in front of the one before it');
      }
    });

    test('gives the same trees on every call', () {
      expect(cityTreeCells(), equals(cityTreeCells()));
    });
  });

  group('paintCityDistrict', () {
    testWidgets('paints each district in its colour family, and the four colours differ', (tester) async {
      final tops = <int>{};
      for (final corner in cityDistrictBlocks.keys) {
        final pixels = await _render(tester, (canvas, s) => paintCityDistrict(canvas, s, corner, _look));
        final stage = CityStage.fit(_roomSize);
        final block = cityDistrictBlocks[corner]!;
        // The front house's roof, a little off its middle and clear of the lamp at the outer corner: it is drawn
        // last, so nothing covers it.
        final roof = stage.project(block.gx + 1.3, block.gy + 1.8, 0.3);
        final pixel = pixels.at(roof.dx.round(), roof.dy.round());
        final expected = argb(cityLighten(CityPalette.districtColour(corner), 0.45));
        expect(colourGap(pixel, expected), lessThanOrEqualTo(_colourTolerance), reason: corner);
        tops.add(pixel);
      }
      expect(tops, hasLength(4));
    });

    testWidgets('draws the gold lamp centre on the outer corner of every district', (tester) async {
      final stage = CityStage.fit(_roomSize);
      for (final corner in cityDistrictBlocks.keys) {
        final pixels = await _render(tester, (canvas, s) => paintCityDistrict(canvas, s, corner, _look));
        final block = cityDistrictBlocks[corner]!;
        // The outer corner is the block's corner on the board's edge. The lamp's gold centre sits on the top of
        // its pole, away from the window slits, which are on the house walls.
        final outerGx = block.gx == 0 ? 0.0 : block.gx + _districtTiles;
        final outerGy = block.gy == 0 ? 0.0 : block.gy + _districtTiles;
        final top = stage.project(outerGx, outerGy, _lampHeightTiles);
        final pixel = pixels.at(top.dx.round(), top.dy.round());
        expect(colourGap(pixel, argb(CityPalette.gold)), lessThanOrEqualTo(_colourTolerance), reason: corner);
      }
    });
  });

  group('district lamps and name pills', () {
    for (final frame in _pillFrames) {
      test('keeps every district lamp clear of every name pill on the ${frame.name}', () {
        final stage = CityStage.fit(frame.size);
        final pills = cityNamePillRects(stage, phone: false, pixelRatio: frame.pixelRatio);
        expect(pills, hasLength(5), reason: 'the Plaza and the four districts');
        for (final corner in cityDistrictBlocks.keys) {
          final block = cityDistrictBlocks[corner]!;
          final outerGx = block.gx == 0 ? 0.0 : block.gx + _districtTiles;
          final outerGy = block.gy == 0 ? 0.0 : block.gy + _districtTiles;
          final base = stage.project(outerGx, outerGy);
          final top = stage.project(outerGx, outerGy, _lampHeightTiles);
          final discRadius = _lampDiscUnits * stage.unit;
          final poleHalfWidth = _lampPoleUnits * stage.unit / 2;
          final disc = ui.Rect.fromCircle(center: top, radius: discRadius);
          expect(stage.rect.contains(disc.topLeft) && stage.rect.contains(disc.bottomRight), isTrue, reason: corner);
          for (final pill in pills) {
            for (var step = 0; step <= _poleSamples; step++) {
              final point = base + (top - base) * (step / _poleSamples);
              final gap = (point - _nearestOnRect(point, pill)).distance;
              expect(gap, greaterThan(poleHalfWidth), reason: '$corner pole on the ${frame.name}');
            }
            final discGap = (top - _nearestOnRect(top, pill)).distance;
            expect(discGap, greaterThan(discRadius), reason: '$corner disc on the ${frame.name}');
          }
        }
      });
    }

    test('draws no district pill on the phone frame, only the Plaza', () {
      final stage = CityStage.fit(_roomSize);
      expect(cityNamePillRects(stage, phone: true, pixelRatio: 2.0), hasLength(1));
    });
  });

  testWidgets('paints a tree with a green crown beside its cell', (tester) async {
    final cell = cityTreeCells().first;
    final pixels = await _render(tester, (canvas, s) => paintCityTree(canvas, s, cell, _look));
    final stage = CityStage.fit(_roomSize);
    final base = stage.centreOf(cell);
    final half = stage.tileWidth / 2;
    var green = 0;
    for (var y = (base.dy - stage.tileWidth).floor(); y <= base.dy.ceil(); y++) {
      for (var x = (base.dx - half).floor(); x <= (base.dx + half).ceil(); x++) {
        if (colourGap(pixels.at(x, y), argb(CityPalette.good)) <= _colourTolerance) green++;
      }
    }
    expect(green, greaterThan(0));
  });
}
