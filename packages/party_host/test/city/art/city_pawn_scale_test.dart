import 'dart:typed_data' show ByteData;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/src/city/art/city_character.dart';
import 'package:party_host/src/city/art/city_pawn_sprites.dart';
import 'package:toy_look/toy_look.dart';

/// The same Toy Pawn drawn from sprites decoded at 256 px per tile (the manifest) and at 128 px per tile (every rect, the
/// anchor and the image size halved). The head is the same size on screen in both, so the pictures must agree.
///
/// The expected numbers are literals from the art geometry, not from the production formula: the body stand-in covers
/// canvas x 129..255 and y 137..332 with the anchor at (192, 300) and a head radius of 63 canvas px at 256 px per tile.
/// At a head radius of 30 screen px that puts the body at x 70..130 and y 72.4..165.2 around the foot (100, 150).

const _side = 200;
const _foot = Offset(100, 150);
const _headRadius = 30.0;
const _seat = 7; // dotted ring, body slot 1 (orange), antenna (no layer here), badge "8"

final _look = ToyLook.build(palette: ToyPalette.sunny, tv: false);

const _bodyRgb = [0x20, 0xF0, 0x10]; // the orange body stand-in, 0xFF20F010

Future<ui.Image> _solid(Color color, Rect rect) async {
  final recorder = ui.PictureRecorder();
  ui.Canvas(recorder).drawRect(Rect.fromLTWH(0, 0, rect.width, rect.height), Paint()..color = color);
  final picture = recorder.endRecording();
  final image = await picture.toImage(rect.width.round(), rect.height.round());
  picture.dispose();
  return image;
}

/// The body set at [s] of the 256 px manifest: 1 for 256 px per tile, 0.5 for 128 px per tile.
Future<CityPawnSprites> _sprites(double s) async {
  final day = <String, CityPawnSprite>{};
  Future<void> put(String key, Rect rect, Color color) async {
    final scaled = Rect.fromLTWH(rect.left * s, rect.top * s, rect.width * s, rect.height * s);
    day[key] = (image: await _solid(color, scaled), rect: scaled);
  }

  await put('body_orange', const Rect.fromLTWH(129, 137, 126, 195), const Color(0xFF20F010));
  return CityPawnSprites(
    day: day,
    night: const {},
    colors: const ['blue', 'orange', 'purple', 'teal', 'pink', 'yellow'],
    accessories: const ['ears', 'antenna', 'bow', 'cap', 'tuft', 'crown'],
    faces: const ['smile', 'blink', 'happy', 'oops'],
    tilePx: (256 * s).round(),
    canvasPx: (384 * s).round(),
    anchor: Offset(192 * s, 300 * s),
  );
}

Future<ByteData> _render(WidgetTester tester, double s) async {
  final data = await tester.runAsync(() async {
    final pawns = await _sprites(s);
    final recorder = ui.PictureRecorder();
    paintCityCharacter(
      ui.Canvas(recorder),
      foot: _foot,
      headRadius: _headRadius,
      seat: _seat,
      look: _look,
      pawns: pawns,
    );
    final image = await recorder.endRecording().toImage(_side, _side);
    final bytes = await image.toByteData();
    image.dispose();
    pawns.dispose();
    return bytes;
  });
  if (data == null) fail('nothing was drawn');
  return data;
}

Color _px(ByteData bytes, int x, int y) {
  final i = (y * _side + x) * 4;
  return Color.fromARGB(bytes.getUint8(i + 3), bytes.getUint8(i), bytes.getUint8(i + 1), bytes.getUint8(i + 2));
}

bool _isBody(ByteData bytes, int x, int y) {
  final i = (y * _side + x) * 4;
  if (bytes.getUint8(i + 3) < 128) return false;
  return (bytes.getUint8(i) - _bodyRgb[0]).abs() <= 3 &&
      (bytes.getUint8(i + 1) - _bodyRgb[1]).abs() <= 3 &&
      (bytes.getUint8(i + 2) - _bodyRgb[2]).abs() <= 3;
}

/// The first and last columns and rows whose pixels are body colour (half-covered edges left out).
({int left, int top, int right, int bottom}) _bodyBounds(ByteData bytes) {
  var left = _side, top = _side, right = -1, bottom = -1;
  for (var y = 0; y < _side; y++) {
    for (var x = 0; x < _side; x++) {
      if (!_isBody(bytes, x, y)) continue;
      if (x < left) left = x;
      if (x > right) right = x;
      if (y < top) top = y;
      if (y > bottom) bottom = y;
    }
  }
  return (left: left, top: top, right: right, bottom: bottom);
}

Matcher _within1(int want) => inInclusiveRange(want - 1, want + 1);

void main() {
  for (final (s, label) in [(1.0, '256 px per tile'), (0.5, '128 px per tile')]) {
    group('pawn sprites at $label', () {
      testWidgets('the body spans x 70..129 and y 72..164 (literal, within 1 px)', (tester) async {
        final bytes = await _render(tester, s);
        final b = _bodyBounds(bytes);
        expect(b.left, _within1(70), reason: 'left edge');
        expect(b.right, _within1(129), reason: 'right edge');
        expect(b.top, _within1(72), reason: 'top edge');
        expect(b.bottom, _within1(164), reason: 'bottom edge');
      });

      testWidgets('the badge disc is centred at (124, 126.4) with radius 12', (tester) async {
        final bytes = await _render(tester, s);
        // Inside the disc, away from the digit: all opaque.
        for (final (x, y) in [(115, 126), (133, 126), (124, 117), (124, 135)]) {
          expect(_px(bytes, x, y).a, greaterThan(0.5), reason: 'inside at ($x, $y)');
        }
        // Just outside the disc on the right: clear.
        expect(_px(bytes, 138, 126).a, lessThan(0.5), reason: 'outside at (138, 126)');
      });

      testWidgets('the dotted ring has ink at its 3 o\'clock point (137.2, 102.4)', (tester) async {
        final bytes = await _render(tester, s);
        var inked = false;
        for (var y = 100; y <= 104; y++) {
          for (var x = 135; x <= 139; x++) {
            final c = _px(bytes, x, y);
            if (c.a > 0.5 &&
                (c.r * 255 - _look.colors.ink.r * 255).abs() <= 6 &&
                (c.g * 255 - _look.colors.ink.g * 255).abs() <= 6 &&
                (c.b * 255 - _look.colors.ink.b * 255).abs() <= 6) {
              inked = true;
            }
          }
        }
        expect(inked, isTrue);
      });
    });
  }
}
