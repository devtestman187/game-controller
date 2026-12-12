import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/src/city/art/city_grid.dart';
import 'package:party_host/src/city/art/city_props.dart';
import 'package:toy_look/toy_look.dart';

import '../../support/pixels.dart';

/// Map redesign 3c-2: the houses have a coloured roof and white window trim. The district wall colours stay as
/// they were, because the wall colour tells the districts apart and the label bars match it.
///
/// The roof colour is the art table's day roof, #E8453C (art-research.md, line 80). The trim is the table's day
/// trim, #FFFFFF. The walls are the colours the old code drew, read from a render before the change (cog-hill
/// #FFA14C, candy-harbour #FF7DA1, pepper-park #43D3B3, lantern-ridge #F5CE33).

/// The screen the props are drawn on: a half-scale stage, as in city_props_test.dart.
const _width = 960;
const _height = 540;
final _roomSize = ui.Size(_width.toDouble(), _height.toDouble());

/// How far a channel may be from the spec colour (anti-aliasing), 0 to 255.
const _tolerance = 2;

/// The art table's day roof colour.
const _roofRgb = (0xE8, 0x45, 0x3C);

/// The wall colour of each district as the old code drew it, at one interior point of the front house's right wall.
const _wallRgb = {
  'cog-hill': (0xFF, 0xA1, 0x4C),
  'candy-harbour': (0xFF, 0x7D, 0xA1),
  'pepper-park': (0x43, 0xD3, 0xB3),
  'lantern-ridge': (0xF5, 0xCE, 0x33),
};

/// A channel value at or above this counts as white.
const _whiteFloor = 0xF0;

/// The window around a window slit that must hold the white trim: a radius in pixels.
const _trimWindowRadius = 12;

/// The front house of a district is 0.3 tiles tall (index 3 of the house heights, 0.5 times 0.6).
const _frontHouseHeightTiles = 0.3;

/// The front house's right wall, at [share] of its length and [heightTiles] up, in screen pixels.
ui.Offset _frontWall(CityStage stage, CityCell block, double share, double heightTiles) =>
    stage.project(block.gx + 2.0, block.gy + 1.0 + share, heightTiles);

/// The front house's roof centre, on its top at [_frontHouseHeightTiles].
ui.Offset _frontRoof(CityStage stage, CityCell block) =>
    stage.project(block.gx + 1.5, block.gy + 1.5, _frontHouseHeightTiles);

/// Paints the district at [corner] on a [_width] by [_height] canvas and reads the picture back.
Future<Pixels> _render(WidgetTester tester, String corner) async {
  final stage = CityStage.fit(_roomSize);
  final look = ToyLook.build(palette: ToyPalette.sunny, tv: true);
  final bytes = await tester.runAsync(() async {
    final recorder = ui.PictureRecorder();
    paintCityDistrict(ui.Canvas(recorder), stage, corner, look);
    final image = await recorder.endRecording().toImage(_width, _height);
    final data = await image.toByteData();
    image.dispose();
    return data;
  });
  if (bytes == null) fail('the houses drew no pixels');
  return Pixels(bytes.buffer.asUint8List(), _width);
}

/// The red, green and blue channels of an RGB value.
(int, int, int) _channels(int rgb) => ((rgb >> 16) & 0xFF, (rgb >> 8) & 0xFF, rgb & 0xFF);

/// Whether [rgb] is within [_tolerance] of [expected] on every channel.
bool _near(int rgb, (int, int, int) expected) {
  final (r, g, b) = _channels(rgb);
  return (r - expected.$1).abs() <= _tolerance &&
      (g - expected.$2).abs() <= _tolerance &&
      (b - expected.$3).abs() <= _tolerance;
}

/// How many pixels in the square of [_trimWindowRadius] around [centre] are white.
int _whiteNear(Pixels pixels, ui.Offset centre) {
  var white = 0;
  for (var y = centre.dy.round() - _trimWindowRadius; y <= centre.dy.round() + _trimWindowRadius; y++) {
    for (var x = centre.dx.round() - _trimWindowRadius; x <= centre.dx.round() + _trimWindowRadius; x++) {
      final (r, g, b) = _channels(pixels.at(x, y));
      if (r >= _whiteFloor && g >= _whiteFloor && b >= _whiteFloor) white++;
    }
  }
  return white;
}

void main() {
  final stage = CityStage.fit(_roomSize);

  testWidgets('the house roofs are the art table red, not the district colour', (tester) async {
    for (final corner in cityDistrictBlocks.keys) {
      final pixels = await _render(tester, corner);
      final roof = _frontRoof(stage, cityDistrictBlocks[corner]!);
      final pixel = pixels.at(roof.dx.round(), roof.dy.round());
      expect(_near(pixel, _roofRgb), isTrue, reason: '$corner roof pixel ${_channels(pixel)}');
    }
  });

  testWidgets('the roof pixel differs from the wall pixel of the same house', (tester) async {
    for (final corner in cityDistrictBlocks.keys) {
      final pixels = await _render(tester, corner);
      final block = cityDistrictBlocks[corner]!;
      final roof = _frontRoof(stage, block);
      final wall = _frontWall(stage, block, 0.5, 0.07);
      final roofPixel = _channels(pixels.at(roof.dx.round(), roof.dy.round()));
      final wallPixel = _channels(pixels.at(wall.dx.round(), wall.dy.round()));
      expect(roofPixel, isNot(equals(wallPixel)), reason: corner);
    }
  });

  testWidgets('the white trim is round the window slits of the front house', (tester) async {
    for (final corner in cityDistrictBlocks.keys) {
      final pixels = await _render(tester, corner);
      final block = cityDistrictBlocks[corner]!;
      for (final share in [0.3, 0.7]) {
        // The slit's middle height: the band from 35% to 65% of the wall, centred at half the house's height.
        final slit = _frontWall(stage, block, share, _frontHouseHeightTiles * 0.5);
        expect(
          _whiteNear(pixels, slit),
          greaterThanOrEqualTo(1),
          reason: '$corner slit at $share has no white trim within $_trimWindowRadius px',
        );
      }
    }
  });

  testWidgets('the district wall colours are unchanged', (tester) async {
    for (final corner in cityDistrictBlocks.keys) {
      final pixels = await _render(tester, corner);
      final wall = _frontWall(stage, cityDistrictBlocks[corner]!, 0.5, 0.07);
      final pixel = pixels.at(wall.dx.round(), wall.dy.round());
      final (r, g, b) = _channels(pixel);
      expect(_near(pixel, _wallRgb[corner]!), isTrue, reason: '$corner wall pixel $r,$g,$b');
    }
  });
}
