import 'dart:async';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:toy_look/toy_look.dart';

/// The fixed lamp set. Its field bytes and lit key were recorded from the City glow code before the move (slice 5a
/// probe, party_host at 38fc3860): FNV-1a 32 hash 1694139539, byte sum 43764, length 10816.
const _lamps = [
  ToyGlowLamp(gx: 3.5, gy: 4.5, hue: ui.Color(0xFFFFC040), rankMajor: 0, rankMinor: 2),
  ToyGlowLamp(gx: 4.5, gy: 4.5, hue: ui.Color(0xFFFF9020), rankMajor: 0, rankMinor: 3),
  ToyGlowLamp(gx: 9.5, gy: 2.5, hue: ui.Color(0xFF40C0FF), rankMajor: 1, rankMinor: 0),
  ToyGlowLamp(gx: 9.5, gy: 2.5, hue: ui.Color(0xFF60E0A0), rankMajor: 1, rankMinor: 1),
  ToyGlowLamp(gx: 1.5, gy: 10.5, hue: ui.Color(0xFFFF80A0), rankMajor: 2, rankMinor: 0),
];

bool _pale(int tx, int ty) => (tx + ty) % 3 == 0;

int _fnv1a(Uint8List bytes) {
  var h = 0x811c9dc5;
  for (final b in bytes) {
    h = ((h ^ b) * 0x01000193) & 0xffffffff;
  }
  return h;
}

Future<ui.Image> _decodeRgba(Uint8List bytes, int w, int h) {
  final done = Completer<ui.Image>();
  ui.decodeImageFromPixels(bytes, w, h, ui.PixelFormat.rgba8888, done.complete);
  return done.future;
}

void main() {
  test('the field for the fixed lamp set has the recorded size, hash and sum', () {
    final bytes = buildToyGlowField(lit: _lamps, isPale: _pale, gridSize: 13);
    expect(bytes.length, 10816);
    expect(_fnv1a(bytes), 1694139539);
    expect(bytes.fold<int>(0, (a, b) => a + b), 43764);
  });

  test('sampled texels of the fixed lamp set equal the recorded RGBA values', () {
    final bytes = buildToyGlowField(lit: _lamps, isPale: _pale, gridSize: 13);
    // Texel index = row * 52 + column, four bytes each (premultiplied RGBA).
    const expected = {
      950: [216, 163, 54, 216],
      951: [171, 129, 43, 171],
      558: [54, 163, 216, 216],
      2190: [216, 108, 136, 216],
      1000: [135, 101, 34, 135],
      2195: [0, 0, 0, 0],
    };
    expected.forEach((texel, rgba) {
      expect(bytes.sublist(texel * 4, texel * 4 + 4), rgba, reason: 'texel $texel');
    });
  });

  test('the lit key is the recorded string and does not depend on input order', () {
    const recorded =
        '0:2:3.5:4.5:4294950976|0:3:4.5:4.5:4294938656|1:0:9.5:2.5:4282433791|1:1:9.5:2.5:4284539040|2:0:1.5:10.5:4294934688';
    expect(toyGlowLitKey(_lamps), recorded);
    expect(toyGlowLitKey(_lamps.reversed.toList()), recorded);
  });

  test('the thin and pale constants keep their recorded values', () {
    expect(toyGlowThinDistanceTiles, 1.5);
    expect(toyGlowThinScale, 0.3);
    expect(toyGlowPaleAlpha, 0.6);
  });

  testWidgets('the field image decodes to a 52 by 52 image and rebuilds only when the lit set changes', (tester) async {
    int? seenW;
    int? seenH;
    int? seenLength;
    final field = ToyGlowFieldImage(
      gridSize: 13,
      decode: (bytes, w, h) {
        seenW = w;
        seenH = h;
        seenLength = bytes.length;
        return _decodeRgba(bytes, w, h);
      },
    );
    addTearDown(field.dispose);
    await tester.runAsync(() => field.update(_lamps, _pale));
    expect(seenW, 52);
    expect(seenH, 52);
    expect(seenLength, 10816);
    expect(field.image, isNotNull);
    expect(field.image!.width, 52);
    expect(field.rebuildCount, 1);
    await tester.runAsync(() => field.update(_lamps.reversed.toList(), _pale));
    expect(field.rebuildCount, 1);
  });
}
