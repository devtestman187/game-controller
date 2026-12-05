import 'dart:math' as math;
import 'dart:typed_data' show ByteData;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/src/city/art/city_character.dart';
import 'package:party_host/src/city/art/city_grid.dart';
import 'package:party_host/src/city/art/city_overlay_painter.dart' show cityTokenHeadUnits;
import 'package:toy_look/toy_look.dart';

/// The square the character is drawn in: wide enough for its accessories above the head.
const canvasSide = 200;

/// The tile centre the character stands on, and the head radius in canvas units (the spec's token head is 30).
const footPoint = Offset(100, 150);
const headRadius = 30.0;

/// The head's centre: the foot raised by 0.9 head radii, so 150 - 27 = 123.
const headCentre = Offset(100, 123);

/// The seat ring's radius: 1.24 head radii, so 30 * 1.24 = 37.2.
const ringRadius = headRadius * 1.24;

/// The ring is sampled every degree from 90 (straight below the head, screen y grows downward) to 180 (the
/// left), where no accessory or number badge is drawn.
const ringSampleFromDegrees = 90;
const ringSampleToDegrees = 180;

/// The tolerance on a colour gap (the sum of squared channel differences, channels 0 to 1): one 8-bit step per
/// channel is about 1.5e-5 in that sum, so 1e-4 allows for rounding.
const colourTolerance = 1e-4;

/// The number of bytes per pixel in raw RGBA.
const rgbaBytes = 4;

/// The three frames (logical size, pixel ratio): phone host, tablet, TV.
final _frames = [
  (name: 'phone host', size: const Size(1200, 540), ratio: 0.667),
  (name: 'tablet', size: const Size(960, 600), ratio: 1.333),
  (name: 'TV', size: const Size(960, 540), ratio: 2.0),
];

final testLook = ToyLook.build(palette: ToyPalette.sunny, tv: false);

/// Draws one character into a [canvasSide] square and reads the picture back as raw RGBA bytes.
Future<ByteData> _renderCharacter(WidgetTester tester, {required int seat, bool absent = false, Color? color}) async {
  final bytes = await tester.runAsync(() async {
    final recorder = ui.PictureRecorder();
    final canvas = ui.Canvas(recorder);
    paintCityCharacter(
      canvas,
      foot: footPoint,
      headRadius: headRadius,
      seat: seat,
      look: testLook,
      absent: absent,
      color: color,
    );
    final image = await recorder.endRecording().toImage(canvasSide, canvasSide);
    final data = await image.toByteData();
    image.dispose();
    return data;
  });
  if (bytes == null) fail('the character drew no pixels');
  return bytes;
}

Color _pixelAt(ByteData bytes, int x, int y) {
  final i = (y * canvasSide + x) * rgbaBytes;
  return Color.fromARGB(bytes.getUint8(i + 3), bytes.getUint8(i), bytes.getUint8(i + 1), bytes.getUint8(i + 2));
}

/// The sum of squared channel differences between [a] and [b], each channel 0 to 1.
double _colourGap(Color a, Color b) {
  final dr = a.r - b.r;
  final dg = a.g - b.g;
  final db = a.b - b.b;
  return dr * dr + dg * dg + db * db;
}

/// How many pixels on the ring are ink: opaque enough, and the ink's colour. The ring is drawn in the look's
/// ink, so its pixels match that colour and a shadow (40% alpha) does not count.
int _ringInkPixels(ByteData bytes) {
  var count = 0;
  for (var degrees = ringSampleFromDegrees; degrees <= ringSampleToDegrees; degrees++) {
    final radians = degrees * math.pi / 180;
    final x = (headCentre.dx + math.cos(radians) * ringRadius).round();
    final y = (headCentre.dy + math.sin(radians) * ringRadius).round();
    final pixel = _pixelAt(bytes, x, y);
    if (pixel.a > 0.5 && _colourGap(pixel, testLook.colors.ink) < colourTolerance) count++;
  }
  return count;
}

void main() {
  testWidgets('the head centre of seats 0 to 5 is nearest to that seat\'s own colour', (tester) async {
    for (var seat = 0; seat < 6; seat++) {
      final bytes = await _renderCharacter(tester, seat: seat);
      final centre = _pixelAt(bytes, headCentre.dx.round(), headCentre.dy.round());
      final own = _colourGap(centre, cityPlayerColour(seat));
      for (final other in [
        for (var s = 0; s < 6; s++)
          if (s != seat) s,
      ]) {
        expect(own, lessThan(_colourGap(centre, cityPlayerColour(other))), reason: 'seat $seat against seat $other');
      }
    }
  });

  testWidgets('a given color replaces the seat color for the head', (tester) async {
    const green = Color(0xFF2E8B2E);
    for (final seat in [0, 3]) {
      final chosen = await _renderCharacter(tester, seat: seat, color: green);
      final centre = _pixelAt(chosen, headCentre.dx.round(), headCentre.dy.round());
      expect(_colourGap(centre, green), lessThan(_colourGap(centre, cityPlayerColour(seat))), reason: 'seat $seat');
      for (var other = 0; other < 6; other++) {
        expect(_colourGap(centre, green), lessThan(_colourGap(centre, cityPlayerColour(other))), reason: 'vs $other');
      }
    }
  });

  testWidgets('seat 6 draws ink on its ring, and seat 0 draws none on the same arc', (tester) async {
    final seat6 = await _renderCharacter(tester, seat: 6);
    final seat0 = await _renderCharacter(tester, seat: 0);
    expect(_ringInkPixels(seat6), greaterThan(0));
    expect(_ringInkPixels(seat0), 0);
  });

  testWidgets('seats 0 and 1 draw different accessories above the head', (tester) async {
    final seat0 = await _renderCharacter(tester, seat: 0);
    final seat1 = await _renderCharacter(tester, seat: 1);
    final headTop = headCentre.dy.round() - headRadius.round();
    var differing = 0;
    for (var y = 0; y < headTop; y++) {
      for (var x = 0; x < canvasSide; x++) {
        if (_pixelAt(seat0, x, y) != _pixelAt(seat1, x, y)) differing++;
      }
    }
    expect(differing, greaterThan(0));
  });

  testWidgets('an absent seat changes the head centre to its colour mixed 60% toward the board', (tester) async {
    final present = _pixelAt(await _renderCharacter(tester, seat: 0), headCentre.dx.round(), headCentre.dy.round());
    final absent = _pixelAt(
      await _renderCharacter(tester, seat: 0, absent: true),
      headCentre.dx.round(),
      headCentre.dy.round(),
    );
    final expected = cityMix(cityPlayerColour(0), CityPalette.board, 0.6);
    expect(_colourGap(absent, present), greaterThan(colourTolerance));
    expect(_colourGap(absent, expected), lessThan(colourTolerance));
  });

  testWidgets('every seat 0 to 7 paints a number badge disc at the badge centre, where the shadow alone is faint', (
    tester,
  ) async {
    final badgeCentre = headCentre + const Offset(headRadius, headRadius) * cityBadgeOffsetShare;
    for (var seat = 0; seat < 8; seat++) {
      final bytes = await _renderCharacter(tester, seat: seat);
      final pixel = _pixelAt(bytes, badgeCentre.dx.round(), badgeCentre.dy.round());
      expect(pixel.a, greaterThan(0.5), reason: 'seat $seat draws an opaque badge at (124, 147), not the 40% shadow');
    }
  });

  test('the badge digit is at least 12 physical px on the 3 frames, for seats 1 to 8', () {
    for (final frame in _frames) {
      final head = cityTokenHeadUnits * CityStage.fit(frame.size).unit;
      final font = cityBadgeFontPx(headRadius: head, pixelRatio: frame.ratio);
      for (var seat = 1; seat <= 8; seat++) {
        expect(font * frame.ratio, greaterThanOrEqualTo(12 - 1e-9), reason: '${frame.name} seat $seat');
      }
    }
  });

  test('the phone-host badge digit is 12 / 0.667 = 17.99 logical px and its disc is centered where it was, 0.8 head radii out', () {
    final unit = CityStage.fit(_frames[0].size).unit;
    final head = cityTokenHeadUnits * unit;
    expect(cityBadgeFontPx(headRadius: head, pixelRatio: _frames[0].ratio), closeTo(12 / 0.667, 1e-9));
    final grown = cityBadgeRect(headCentre: Offset.zero, headRadius: head, pixelRatio: _frames[0].ratio);
    final before = cityBadgeRect(headCentre: Offset.zero, headRadius: head);
    expect(grown.center, before.center);
    expect(before.center, Offset(head, head) * cityBadgeOffsetShare);
    expect(grown.width / 2, closeTo(12 / 0.667 * cityBadgeGrownRadiusShare, 1e-9));
    expect(grown.width, greaterThan(before.width));
  });

  test('the TV and tablet badge is unchanged when its digit already passes 12 physical px', () {
    const head = 60.0;
    for (final ratio in [1.0, 1.333, 2.0]) {
      expect(cityBadgeFontPx(headRadius: head, pixelRatio: ratio), head * cityBadgeRadiusShare);
      expect(
        cityBadgeRect(headCentre: Offset.zero, headRadius: head, pixelRatio: ratio),
        cityBadgeRect(headCentre: Offset.zero, headRadius: head),
      );
    }
  });

  test('seats 6 and 7 repeat the colours of seats 0 and 1', () {
    expect(cityPlayerColour(6), cityPlayerColour(0));
    expect(cityPlayerColour(7), cityPlayerColour(1));
  });
}
