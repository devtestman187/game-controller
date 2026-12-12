import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/src/city/art/city_road_patterns.dart';
import 'package:party_host/src/city/art/city_road_theme.dart';

/// Map redesign batch 3, job 3-0 (3): the dots road pattern repeats without a seam at a 40 px tile.
///
/// Two by two repeats of the real dots tile are drawn through the repeating shader the road layer uses. Each dot is
/// round with radius 40 / 6 = 6.67 px. The half-dots on a tile edge and the quarter-dots in a corner must join into
/// whole circles across the seams, so the joined centres are accent (edge joins) or cream (corner join).

const _tile = 40;
const _mosaic = 80;

// Teal (slot 3) colours as RGB, from city_road_theme.dart: main ground, accent (edge dots), cream (centre and corners).
const _main = 0x3CE2C8;
const _accent = 0xFF6F91;
const _cream = 0xFFF3D6;

const _theme = CityRoadTheme(3, RoadPattern.dots);

/// Draws the dots tile repeated over a 2 by 2 block of tiles and reads back its RGBA pixels.
Future<ByteData> _mosaicPixels() async {
  final shader = CityRoadPatterns().shaderFor(RoadPattern.dots, _theme, _tile.toDouble());
  final recorder = ui.PictureRecorder();
  final canvas = ui.Canvas(recorder);
  canvas.drawRect(ui.Rect.fromLTWH(0, 0, _mosaic.toDouble(), _mosaic.toDouble()), ui.Paint()..shader = shader);
  final picture = recorder.endRecording();
  final image = await picture.toImage(_mosaic, _mosaic);
  final bytes = await image.toByteData();
  return bytes!;
}

/// The RGB of the mosaic pixel that contains the point (x, y).
int _rgb(ByteData pixels, double x, double y) {
  final i = (y.floor() * _mosaic + x.floor()) * 4;
  return (pixels.getUint8(i) << 16) | (pixels.getUint8(i + 1) << 8) | pixels.getUint8(i + 2);
}

/// The centre and a ring of radius 4 (inside the 6.67 px dot) are [colour].
void _expectWholeDot(ByteData pixels, double cx, double cy, int colour, String label) {
  expect(_rgb(pixels, cx, cy), colour, reason: '$label: centre ($cx, $cy)');
  for (var k = 0; k < 8; k++) {
    final a = k * math.pi / 4;
    final x = cx + 4 * math.cos(a);
    final y = cy + 4 * math.sin(a);
    expect(_rgb(pixels, x, y), colour, reason: '$label: radius 4 ring, ${k * 45} degrees, at ($x, $y)');
  }
}

/// A ring of radius 9 (outside every dot) is ground colour, so the joined dot is one circle of the expected size.
void _expectGroundRing(ByteData pixels, double cx, double cy, String label) {
  for (var k = 0; k < 8; k++) {
    final a = k * math.pi / 4;
    final x = cx + 9 * math.cos(a);
    final y = cy + 9 * math.sin(a);
    expect(_rgb(pixels, x, y), _main, reason: '$label: radius 9 ring, ${k * 45} degrees, at ($x, $y)');
  }
}

void main() {
  testWidgets(
    'dots tile joins into whole circles at a 40 px repeat (fails if the dot offsets are moved off the tile edge)',
    (tester) async {
      final pixels = (await tester.runAsync(_mosaicPixels))!;

      // Edge joins: the accent half-dots at the top/bottom and left/right edges of each tile meet at the seams.
      _expectWholeDot(pixels, 40, 20, _accent, 'vertical seam join');
      _expectGroundRing(pixels, 40, 20, 'vertical seam join');
      _expectWholeDot(pixels, 20, 40, _accent, 'horizontal seam join');
      _expectGroundRing(pixels, 20, 40, 'horizontal seam join');

      // Corner join: four quarter-dots (cream) meet at the tile corner.
      _expectWholeDot(pixels, 40, 40, _cream, 'corner join');
      _expectGroundRing(pixels, 40, 40, 'corner join');

      // The tile centre dot is cream and whole, and its ring is ground.
      _expectWholeDot(pixels, 20, 20, _cream, 'tile centre');
      _expectGroundRing(pixels, 20, 20, 'tile centre');
    },
  );
}
