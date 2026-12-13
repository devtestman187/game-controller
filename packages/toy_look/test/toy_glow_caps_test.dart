import 'dart:async';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:toy_look/toy_look.dart';

/// The same fixed lamp set as toy_glow_field_test.dart (grid 13, four texels per tile: 52 texels a row).
const _lamps = [
  ToyGlowLamp(gx: 3.5, gy: 4.5, hue: ui.Color(0xFFFFC040), rankMajor: 0, rankMinor: 2),
  ToyGlowLamp(gx: 4.5, gy: 4.5, hue: ui.Color(0xFFFF9020), rankMajor: 0, rankMinor: 3),
  ToyGlowLamp(gx: 9.5, gy: 2.5, hue: ui.Color(0xFF40C0FF), rankMajor: 1, rankMinor: 0),
  ToyGlowLamp(gx: 9.5, gy: 2.5, hue: ui.Color(0xFF60E0A0), rankMajor: 1, rankMinor: 1),
  ToyGlowLamp(gx: 1.5, gy: 10.5, hue: ui.Color(0xFFFF80A0), rankMajor: 2, rankMinor: 0),
];

/// A crowded corner: three full lamps and a flower-like halo lamp inside the 2x2 tile window at tiles 5-6.
const _crowd = [
  ToyGlowLamp(gx: 5.0, gy: 5.0, hue: ui.Color(0xFFFFC040), rankMajor: 0, rankMinor: 0),
  ToyGlowLamp(gx: 6.6, gy: 5.0, hue: ui.Color(0xFFFFC040), rankMajor: 0, rankMinor: 1),
  ToyGlowLamp(gx: 5.8, gy: 6.4, hue: ui.Color(0xFFFF9020), rankMajor: 0, rankMinor: 2),
  ToyGlowLamp(gx: 6.2, gy: 5.9, hue: ui.Color(0xFFFF80A0), rankMajor: 1, rankMinor: 0),
];

/// Tile (6, 6) is pale: (6 + 6) % 3 == 0. Other tiles are not.
bool _pale(int tx, int ty) => (tx + ty) % 3 == 0;

/// Texels per row of the 13-tile grid.
const _size = 52;

/// Alpha bytes for the 25% and 15% caps (63/255 and 38/255; 25% of 255 is 63.75, so the byte cap is 63).
const _maxLiftByte = 63;
const _paleMaxLiftByte = 38;

/// Base pixels (RGB bytes) the composite test lays glow over: pure black (the worst case for a lift), a navy night
/// ground, and a pale light ground.
const _bases = <List<int>>[
  [0, 0, 0],
  [12, 14, 30],
  [250, 240, 215],
];

/// Window total of 64 texels at the 255-scale cap.
const _windowCapTotal = 64 * _maxLiftByte;

int _fnv1a(Uint8List bytes) {
  var h = 0x811c9dc5;
  for (final b in bytes) {
    h = ((h ^ b) * 0x01000193) & 0xffffffff;
  }
  return h;
}

Uint8List _field(List<ToyGlowLamp> lit, {ToyGlowCaps? caps}) =>
    buildToyGlowField(lit: lit, isPale: _pale, gridSize: 13, caps: caps);

/// The alpha byte of each texel in the 2x2 tile window (texel columns and rows 20 to 27).
List<int> _windowAlpha(Uint8List bytes) {
  final out = <int>[];
  for (var iy = 20; iy < 28; iy++) {
    for (var ix = 20; ix < 28; ix++) {
      out.add(bytes[(iy * _size + ix) * 4 + 3]);
    }
  }
  return out;
}

int _sum(List<int> values) => values.fold<int>(0, (a, b) => a + b);

/// HSV value (max channel over 255) of an RGB byte triple, 0 to 1.
double _value(List<int> rgb) => rgb.reduce((a, b) => a > b ? a : b) / 255;

/// srcOver of one premultiplied glow texel (RGBA bytes) over an RGB base: glow + base * (1 - alpha).
List<int> _over(List<int> glow, List<int> base) {
  final keep = (255 - glow[3]) / 255;
  return [for (var c = 0; c < 3; c++) (glow[c] + base[c] * keep).round()];
}

void main() {
  test('the default caps: channel 235, lift 63/255 (25 percent), pale 38/255 (15 percent)', () {
    const caps = ToyGlowCaps();
    expect(caps.channelMax, 235);
    expect(caps.maxLift, 63 / 255);
    expect(caps.paleMaxLift, 38 / 255);
  });

  test('caps null (off) gives the recorded field hash, length and sum, byte for byte', () {
    final bytes = _field(_lamps);
    expect(bytes.length, 10816);
    expect(_fnv1a(bytes), 1694139539);
    expect(_sum(bytes), 43764);
  });

  test('caps on: no colour channel is above 235', () {
    final bytes = _field(_lamps, caps: const ToyGlowCaps());
    for (var i = 0; i < bytes.length; i++) {
      if (i % 4 == 3) continue;
      expect(bytes[i] <= 235, isTrue, reason: 'byte $i is ${bytes[i]}');
    }
  });

  test('caps on: no texel lifts more than 25 percent (alpha 63 of 255)', () {
    final bytes = _field(_lamps, caps: const ToyGlowCaps());
    for (var o = 3; o < bytes.length; o += 4) {
      expect(bytes[o] <= _maxLiftByte, isTrue, reason: 'texel ${o ~/ 4} alpha ${bytes[o]}');
    }
  });

  test('caps on: a pale tile lifts no more than 15 percent (alpha 38 of 255)', () {
    final bytes = _field(_lamps, caps: const ToyGlowCaps());
    var checked = 0;
    for (var iy = 0; iy < _size; iy++) {
      for (var ix = 0; ix < _size; ix++) {
        final tx = ix ~/ 4;
        final ty = iy ~/ 4;
        if (!_pale(tx, ty)) continue;
        checked++;
        final alpha = bytes[(iy * _size + ix) * 4 + 3];
        expect(alpha <= _paleMaxLiftByte, isTrue, reason: 'texel ($ix, $iy) alpha $alpha');
      }
    }
    expect(checked, greaterThan(0));
  });

  test('caps off: the same lamps lift well past 25 percent (the caps are what hold it down)', () {
    final bytes = _field(_lamps);
    expect(bytes[950 * 4 + 3], 216);
    expect(bytes[950 * 4 + 3] > _maxLiftByte, isTrue);
  });

  test(
    'composite (srcOver): one layer lifts V by at most 25 percent (15 on pale), over black, navy and pale bases',
    () {
      final bytes = _field(_lamps, caps: const ToyGlowCaps());
      var checked = 0;
      for (var iy = 0; iy < _size; iy++) {
        for (var ix = 0; ix < _size; ix++) {
          final o = (iy * _size + ix) * 4;
          final glow = [for (var c = 0; c < 4; c++) bytes[o + c]];
          for (var c = 0; c < 3; c++) {
            expect(glow[c] <= 235, isTrue, reason: 'texel ($ix, $iy) channel $c is ${glow[c]}');
          }
          final limit = _pale(ix ~/ 4, iy ~/ 4) ? 0.15 : 0.25;
          for (final base in _bases) {
            final once = _over(glow, base);
            final lift = _value(once) - _value(base);
            expect(lift <= limit, isTrue, reason: 'texel ($ix, $iy) base $base lift $lift');
            checked++;
          }
        }
      }
      expect(checked, greaterThan(0));
    },
  );

  test('composite (srcOver): a stack of two layers lifts by no more than the sum of their alphas', () {
    final bytes = _field(_lamps, caps: const ToyGlowCaps());
    var checked = 0;
    for (var iy = 0; iy < _size; iy++) {
      for (var ix = 0; ix < _size; ix++) {
        final o = (iy * _size + ix) * 4;
        final glow = [for (var c = 0; c < 4; c++) bytes[o + c]];
        for (final base in _bases) {
          final stacked = _over(glow, _over(glow, base));
          final lift = _value(stacked) - _value(base);
          expect(lift <= 2 * glow[3] / 255 + 1e-9, isTrue, reason: 'texel ($ix, $iy) base $base lift $lift');
          checked++;
        }
      }
    }
    expect(checked, greaterThan(0));
  });

  test('the same worst 2x2 window exceeds the caps with caps off (the cap bites)', () {
    final window = _windowAlpha(_field(_crowd));
    expect(window.reduce((a, b) => a > b ? a : b) > _maxLiftByte, isTrue);
    expect(_sum(window) > _windowCapTotal, isTrue, reason: 'window total ${_sum(window)}');
  });

  testWidgets('the field image passes its caps to the build', (tester) async {
    Uint8List? seen;
    final field = ToyGlowFieldImage(
      gridSize: 13,
      caps: const ToyGlowCaps(),
      decode: (bytes, w, h) {
        seen = bytes;
        final done = Completer<ui.Image>();
        ui.decodeImageFromPixels(bytes, w, h, ui.PixelFormat.rgba8888, done.complete);
        return done.future;
      },
    );
    addTearDown(field.dispose);
    await tester.runAsync(() => field.update(_lamps, _pale));
    expect(seen, isNotNull);
    for (var o = 3; o < seen!.length; o += 4) {
      expect(seen![o] <= _maxLiftByte, isTrue, reason: 'texel ${o ~/ 4} alpha ${seen![o]}');
    }
  });
}
