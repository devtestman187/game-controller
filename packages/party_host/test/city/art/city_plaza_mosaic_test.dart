import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/src/city/art/city_grid.dart';
import 'package:party_host/src/city/art/city_tiles.dart';
import 'package:toy_look/toy_look.dart';

import '../../support/pixels.dart';

/// Map redesign 2b: the Plaza's eight tiles around the fountain are a rainbow mosaic in the six character
/// slot road colours, and the fountain tile stays cream.

const _renderWidth = 960;
const _renderHeight = 540;
const _renderSize = ui.Size(960, 540);

/// Tolerance per channel, as the tile tests use: the look's shader shades a body.
const _colourTolerance = 24;

/// The mosaic's channel cap: no pixel on a Plaza tile top is brighter than this in any channel.
const _pale = 235;

/// The six slot road colours (Blue, Orange, Purple, Teal, Pink, Yellow), as the mosaic shows them: each main
/// hex from the theme table, with any channel above [_pale] held at [_pale]. Written out here as literals.
const _slotHexes = <int>[
  0x2468CE, // Blue
  0xEB8427, // Orange (F58427, red held at 235)
  0x8B5CEB, // Purple (8B5CF6, blue held at 235)
  0x3CE2C8, // Teal
  0xEB5FA2, // Pink (FF5FA2, red held at 235)
  0xEBD23F, // Yellow (FFD23F, red held at 235)
];

/// Points this close to the fountain's centre are the fountain's own paint (ring, pillar, star), not mosaic.
const _fountainClearPx = 24.0;

final _look = ToyLook.build(palette: ToyPalette.sunny, tv: true);
final _stage = CityStage.fit(_renderSize);

/// The Plaza's nine cells, 5 to 7 on each axis, and the eight that are not the fountain tile.
final _plazaCells = [
  for (var gx = 5; gx <= 7; gx++)
    for (var gy = 5; gy <= 7; gy++) (gx: gx, gy: gy),
];
final _mosaicCells = _plazaCells.where((cell) => cell != cityPlazaFountainCell).toList();

/// Draws [paint] on a backdrop-filled screen of [_renderSize] and reads back its pixels.
Future<Pixels> _render(WidgetTester tester, void Function(ui.Canvas canvas) paint) async {
  final bytes = await tester.runAsync(() async {
    final recorder = ui.PictureRecorder();
    final canvas = ui.Canvas(recorder, ui.Offset.zero & _renderSize);
    canvas.drawRect(ui.Offset.zero & _renderSize, ui.Paint()..color = CityPalette.backdrop);
    paint(canvas);
    final image = await recorder.endRecording().toImage(_renderWidth, _renderHeight);
    return (await image.toByteData())!.buffer.asUint8List();
  });
  return Pixels(bytes!, _renderWidth);
}

/// The top diamond of [cell] at the given share inside its corners: (0, 0) is the top corner, (1, 1) is the bottom.
ui.Offset _onTop(CityCell cell, double u, double v) => _stage.project(cell.gx + u, cell.gy + v);

/// Every pixel's colour in the box round the nine Plaza diamonds, as a list of 0xRRGGBB.
Iterable<int> _plazaPixels(Pixels pixels) sync* {
  var left = double.infinity, top = double.infinity, right = -double.infinity, bottom = -double.infinity;
  for (final cell in _plazaCells) {
    for (final corner in _stage.diamond(cell)) {
      left = math.min(left, corner.dx);
      top = math.min(top, corner.dy);
      right = math.max(right, corner.dx);
      bottom = math.max(bottom, corner.dy);
    }
  }
  for (var y = top.floor(); y <= bottom.ceil(); y++) {
    for (var x = left.floor(); x <= right.ceil(); x++) {
      yield pixels.at(x, y);
    }
  }
}

void main() {
  testWidgets('the eight non-fountain Plaza tiles show all six slot road colours', (tester) async {
    final pixels = await _render(tester, (canvas) => paintCityPlaza(canvas, _stage, _look));
    final seen = _plazaPixels(pixels).toList();
    for (final hex in _slotHexes) {
      final gaps = [for (final pixel in seen) colourGap(pixel, hex)];
      expect(
        gaps.reduce(math.min),
        lessThanOrEqualTo(_colourTolerance),
        reason: 'slot colour ${hex.toRadixString(16)}',
      );
    }
  });

  testWidgets('no pixel on the eight non-fountain Plaza tile tops is above 235 in any channel', (tester) async {
    final pixels = await _render(tester, (canvas) => paintCityPlaza(canvas, _stage, _look));
    final fountain = _stage.centreOf(cityPlazaFountainCell);
    for (final cell in _mosaicCells) {
      for (final u in [0.1, 0.3, 0.5, 0.7, 0.9]) {
        for (final v in [0.1, 0.3, 0.5, 0.7, 0.9]) {
          final point = _onTop(cell, u, v);
          // The fountain's gold star reaches over the next tile's corner; it is not mosaic, so such points are skipped.
          if ((point - fountain).distance < _fountainClearPx) continue;
          final pixel = pixels.at(point.dx.round(), point.dy.round());
          final channels = [(pixel >> 16) & 0xFF, (pixel >> 8) & 0xFF, pixel & 0xFF];
          for (final channel in channels) {
            expect(channel, lessThanOrEqualTo(_pale), reason: 'cell $cell at ($u, $v)');
          }
        }
      }
    }
  });

  testWidgets('the fountain tile top is unchanged from HEAD where the fountain does not cover it', (tester) async {
    final pixels = await _render(tester, (canvas) => paintCityPlaza(canvas, _stage, _look));
    // HEAD's pixels on the fountain tile (6, 6), read from the plain cream render before this change.
    final headPixels = <(ui.Offset, int)>[(_stage.project(6.1, 6.9), 0xFFF5E2), (_stage.project(6.25, 6.25), 0xFFF6E3)];
    for (final (point, hex) in headPixels) {
      final pixel = pixels.at(point.dx.round(), point.dy.round());
      expect(colourGap(pixel, hex), lessThanOrEqualTo(_colourTolerance), reason: 'at $point');
    }
  });
}
