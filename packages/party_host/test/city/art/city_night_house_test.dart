import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/src/city/art/city_grid.dart';
import 'package:party_host/src/city/art/city_props.dart';
import 'package:toy_look/toy_look.dart';

import '../../support/pixels.dart';

/// Map redesign 4e: at night the house walls are the district colour darkened toward #5A4E7A, the roof tops are
/// darker than by day, and each window slit is lit gold inside a warm trim (not white). Day is unchanged: the day
/// walls are pinned in city_house_colour_test. The expected values are the directions the plan gives, not run output.

const _width = 960;
const _height = 540;
const _roomSize = ui.Size(960, 540);
final _look = ToyLook.build(palette: ToyPalette.sunny, tv: true);

/// The night wall target, #5A4E7A, as (red, green, blue).
const _nightTarget = (0x5A, 0x4E, 0x7A);

/// The front house is 0.3 tiles tall; its wall is sampled low (clear of the window trim), its roof at the centre.
const _frontHouseHeightTiles = 0.3;
const _wallSampleTiles = 0.07;

/// A channel value at or above this counts as white.
const _whiteFloor = 0xF0;

/// A warm pixel has red at least this far above blue.
const _warmMargin = 60;

/// The window around a slit that must hold the trim: a radius in pixels, as city_house_colour_test.
const _trimWindowRadius = 12;

/// How far a channel of the gold centre may be from the gold, 0 to 255 (anti-aliasing).
const _tolerance = 2;

/// The smallest gap, on the largest channel, between two districts' night walls.
const _minNightGap = 16;

Future<Pixels> _render(WidgetTester tester, String corner, {required bool daylight}) async {
  final stage = CityStage.fit(_roomSize);
  final bytes = await tester.runAsync(() async {
    final recorder = ui.PictureRecorder();
    paintCityDistrict(ui.Canvas(recorder), stage, corner, _look, daylight: daylight, shadows: false);
    final image = await recorder.endRecording().toImage(_width, _height);
    final data = await image.toByteData();
    image.dispose();
    return data;
  });
  if (bytes == null) fail('the houses drew no pixels');
  return Pixels(bytes.buffer.asUint8List(), _width);
}

(int, int, int) _channels(int rgb) => ((rgb >> 16) & 0xFF, (rgb >> 8) & 0xFF, rgb & 0xFF);

/// The red, green and blue of a palette colour, as 0 to 255 channels.
(int, int, int) _rgbOf(ui.Color colour) => _channels(colour.toARGB32());

int _sum(int rgb) {
  final (r, g, b) = _channels(rgb);
  return r + g + b;
}

int _gap(int a, int b) {
  final (ar, ag, ab) = _channels(a);
  final (br, bg, bb) = _channels(b);
  final gaps = [(ar - br).abs(), (ag - bg).abs(), (ab - bb).abs()];
  return gaps.reduce((x, y) => x > y ? x : y);
}

/// The front house's right wall at [share] of its length, [heightTiles] up, in screen pixels.
ui.Offset _wall(CityStage stage, CityCell block, double share, double heightTiles) =>
    stage.project(block.gx + 2.0, block.gy + 1.0 + share, heightTiles);

/// The front house's roof centre, on its top.
ui.Offset _roof(CityStage stage, CityCell block) =>
    stage.project(block.gx + 1.5, block.gy + 1.5, _frontHouseHeightTiles);

int _at(Pixels pixels, ui.Offset at) => pixels.at(at.dx.round(), at.dy.round());

/// The pixels in the square of [_trimWindowRadius] round [centre]: how many are white, and how many are warm.
(int white, int warm) _aroundSlit(Pixels pixels, ui.Offset centre) {
  var white = 0, warm = 0;
  for (var y = centre.dy.round() - _trimWindowRadius; y <= centre.dy.round() + _trimWindowRadius; y++) {
    for (var x = centre.dx.round() - _trimWindowRadius; x <= centre.dx.round() + _trimWindowRadius; x++) {
      final (r, g, b) = _channels(pixels.at(x, y));
      if (r >= _whiteFloor && g >= _whiteFloor && b >= _whiteFloor) white++;
      if (r - b >= _warmMargin) warm++;
    }
  }
  return (white, warm);
}

void main() {
  final stage = CityStage.fit(_roomSize);

  testWidgets('night walls are darker than day walls for each district', (tester) async {
    for (final corner in cityDistrictBlocks.keys) {
      final block = cityDistrictBlocks[corner]!;
      final day = await _render(tester, corner, daylight: true);
      final night = await _render(tester, corner, daylight: false);
      final dayWall = _at(day, _wall(stage, block, 0.5, _wallSampleTiles));
      final nightWall = _at(night, _wall(stage, block, 0.5, _wallSampleTiles));
      expect(_sum(nightWall), lessThan(_sum(dayWall)), reason: '$corner: night wall is not darker than day');
    }
  });

  testWidgets('night walls lean from the district colour toward #5A4E7A', (tester) async {
    for (final corner in cityDistrictBlocks.keys) {
      final block = cityDistrictBlocks[corner]!;
      final night = await _render(tester, corner, daylight: false);
      final wall = _channels(_at(night, _wall(stage, block, 0.5, _wallSampleTiles)));
      final colour = _rgbOf(CityPalette.districtColour(corner));
      final districtDistance =
          (colour.$1 - _nightTarget.$1).abs() +
          (colour.$2 - _nightTarget.$2).abs() +
          (colour.$3 - _nightTarget.$3).abs();
      final wallDistance =
          (wall.$1 - _nightTarget.$1).abs() + (wall.$2 - _nightTarget.$2).abs() + (wall.$3 - _nightTarget.$3).abs();
      expect(
        wallDistance,
        lessThan(districtDistance * 0.8),
        reason: '$corner night wall $wall is not clearly toward #5A4E7A from $colour',
      );
    }
  });

  testWidgets('the four districts still differ at night, pairwise', (tester) async {
    final walls = <String, int>{};
    for (final corner in cityDistrictBlocks.keys) {
      final block = cityDistrictBlocks[corner]!;
      final night = await _render(tester, corner, daylight: false);
      walls[corner] = _at(night, _wall(stage, block, 0.5, _wallSampleTiles));
    }
    final corners = walls.keys.toList();
    for (var i = 0; i < corners.length; i++) {
      for (var j = i + 1; j < corners.length; j++) {
        final gap = _gap(walls[corners[i]]!, walls[corners[j]]!);
        expect(
          gap,
          greaterThanOrEqualTo(_minNightGap),
          reason: '${corners[i]} and ${corners[j]} night walls look alike',
        );
      }
    }
  });

  testWidgets('night roof tops are darker than day roof tops', (tester) async {
    for (final corner in cityDistrictBlocks.keys) {
      final block = cityDistrictBlocks[corner]!;
      final day = await _render(tester, corner, daylight: true);
      final night = await _render(tester, corner, daylight: false);
      expect(
        _sum(_at(night, _roof(stage, block))),
        lessThan(_sum(_at(day, _roof(stage, block)))),
        reason: '$corner: night roof is not darker than day',
      );
    }
  });

  testWidgets('night window slits are lit gold, with a warm trim and no white', (tester) async {
    for (final corner in cityDistrictBlocks.keys) {
      final block = cityDistrictBlocks[corner]!;
      final night = await _render(tester, corner, daylight: false);
      for (final share in [0.3, 0.7]) {
        final slit = _wall(stage, block, share, _frontHouseHeightTiles * 0.5);
        final centre = _channels(_at(night, slit));
        final gold = _rgbOf(CityPalette.gold);
        expect(
          (centre.$1 - gold.$1).abs() <= _tolerance &&
              (centre.$2 - gold.$2).abs() <= _tolerance &&
              (centre.$3 - gold.$3).abs() <= _tolerance,
          isTrue,
          reason: '$corner slit at $share is not lit gold at night: $centre',
        );
        final (white, warm) = _aroundSlit(night, slit);
        expect(white, 0, reason: '$corner slit at $share has a white trim at night');
        expect(warm, greaterThanOrEqualTo(1), reason: '$corner slit at $share has no warm light at night');
      }
    }
  });
}
