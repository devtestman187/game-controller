import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/src/city/art/city_grid.dart';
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

/// The pixel index [value] rounds down to, kept within 0 to [last], so a box that runs off the screen is cut short.
int _clampToRoom(double value, int last) => value.floor().clamp(0, last).toInt();

/// How many pixels in the box around [block] are gold: the lamp's centre, or a window slit, one tile beyond
/// the block's corners on every side.
int _goldAround(Pixels pixels, CityStage stage, CityCell block) {
  final corners = [
    for (final dx in [0.0, 2.0])
      for (final dy in [0.0, 2.0]) stage.project(block.gx + dx, block.gy + dy),
  ];
  final margin = stage.tileWidth;
  final left = corners.map((p) => p.dx).reduce((a, b) => a < b ? a : b) - margin;
  final right = corners.map((p) => p.dx).reduce((a, b) => a > b ? a : b) + margin;
  final top = corners.map((p) => p.dy).reduce((a, b) => a < b ? a : b) - margin;
  final bottom = corners.map((p) => p.dy).reduce((a, b) => a > b ? a : b) + margin;
  var count = 0;
  for (var y = _clampToRoom(top, _height - 1); y <= _clampToRoom(bottom, _height - 1); y++) {
    for (var x = _clampToRoom(left, _width - 1); x <= _clampToRoom(right, _width - 1); x++) {
      if (colourGap(pixels.at(x, y), argb(CityPalette.gold)) <= _colourTolerance) count++;
    }
  }
  return count;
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
        // The front house's roof, a little off its middle: it is drawn last, so nothing covers it.
        final roof = stage.project(block.gx + 1.6, block.gy + 1.5, 0.3);
        final pixel = pixels.at(roof.dx.round(), roof.dy.round());
        final expected = argb(cityLighten(CityPalette.districtColour(corner), 0.45));
        expect(colourGap(pixel, expected), lessThanOrEqualTo(_colourTolerance), reason: corner);
        tops.add(pixel);
      }
      expect(tops, hasLength(4));
    });

    testWidgets('draws a gold lamp near every district', (tester) async {
      final stage = CityStage.fit(_roomSize);
      for (final corner in cityDistrictBlocks.keys) {
        final pixels = await _render(tester, (canvas, s) => paintCityDistrict(canvas, s, corner, _look));
        expect(_goldAround(pixels, stage, cityDistrictBlocks[corner]!), greaterThan(0), reason: corner);
      }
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
