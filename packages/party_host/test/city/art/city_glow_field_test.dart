import 'dart:async';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart' show debugPrint;
import 'package:flutter/painting.dart' show HSVColor;
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/src/city/art/city_glow_field.dart';

const _orange = ui.Color(0xFFFF8A2A);
const _blue = ui.Color(0xFF2E7BF0);
const _grid = 13;
const _tpt = 4;
const _w = _grid * _tpt;

bool _nonePale(int tx, int ty) => false;

int _offset(int ix, int iy) => (iy * _w + ix) * 4;

/// RGBA of the texel that holds the grid point ([gx], [gy]).
List<int> _texel(Uint8List bytes, double gx, double gy) {
  final o = _offset((gx * _tpt).floor(), (gy * _tpt).floor());
  return [bytes[o], bytes[o + 1], bytes[o + 2], bytes[o + 3]];
}

double _hueOf(List<int> px) {
  final a = px[3] / 255;
  // Premultiplied: divide the colour by alpha to get the hue colour back.
  final c = ui.Color.fromARGB(
    255,
    (px[0] / a).round().clamp(0, 255),
    (px[1] / a).round().clamp(0, 255),
    (px[2] / a).round().clamp(0, 255),
  );
  return HSVColor.fromColor(c).hue;
}

double _hueGap(double a, double b) {
  final d = (a - b).abs() % 360;
  return d > 180 ? 360 - d : d;
}

GlowLamp _lamp(double gx, double gy, ui.Color hue, int seat, int tile) =>
    GlowLamp(gx: gx, gy: gy, hue: hue, seat: seat, tileIndex: tile);

Future<ui.Image> _realImage(Uint8List bytes, int w, int h) {
  final done = Completer<ui.Image>();
  ui.decodeImageFromPixels(bytes, w, h, ui.PixelFormat.rgba8888, done.complete);
  return done.future;
}

void main() {
  test('buffer size is gridSize * texelsPerTile squared RGBA', () {
    final bytes = buildGlowField(lit: const [], isPale: _nonePale);
    expect(bytes.length, _w * _w * 4);
    expect(bytes.every((b) => b == 0), isTrue);
  });

  test('same lit set in two input orders gives identical bytes', () {
    final lamps = [
      _lamp(3, 3, _orange, 0, 0),
      _lamp(4.4, 3, _blue, 1, 0),
      _lamp(9, 8, _orange, 2, 2),
      _lamp(9.8, 8.2, _blue, 3, 4),
      _lamp(2, 10, _blue, 4, 2),
    ];
    final a = buildGlowField(lit: lamps, isPale: _nonePale);
    final b = buildGlowField(lit: lamps.reversed.toList(), isPale: _nonePale);
    final shuffled = [lamps[2], lamps[0], lamps[4], lamps[1], lamps[3]];
    final c = buildGlowField(lit: shuffled, isPale: _nonePale);
    expect(b, orderedEquals(a));
    expect(c, orderedEquals(a));
  });

  test('two-hue overlap keeps the stronger pool hue within 15 degrees', () {
    // Orange at x=5, blue at x=7: 2 tiles apart, pools of radius 1.2 overlap near x=6.
    final bytes = buildGlowField(lit: [_lamp(5, 6, _orange, 0, 0), _lamp(7, 6, _blue, 1, 0)], isPale: _nonePale);
    final orangeHue = HSVColor.fromColor(_orange).hue;
    final blueHue = HSVColor.fromColor(_blue).hue;
    // x=5.875 is closer to orange; x=6.125 is closer to blue. Both lie inside both pools.
    final nearOrange = _texel(bytes, 5.875, 5.875);
    final nearBlue = _texel(bytes, 6.125, 5.875);
    expect(nearOrange[3], greaterThan(0));
    expect(nearBlue[3], greaterThan(0));
    expect(_hueGap(_hueOf(nearOrange), orangeHue), lessThan(15));
    expect(_hueGap(_hueOf(nearBlue), blueHue), lessThan(15));
  });

  test('a lamp within 1.5 tiles of a higher-ranked lit lamp gets a 30 percent pool', () {
    final reference = buildGlowField(lit: [_lamp(4.4, 3, _blue, 1, 0)], isPale: _nonePale);
    final crowded = buildGlowField(lit: [_lamp(3, 3, _orange, 0, 0), _lamp(4.4, 3, _blue, 1, 0)], isPale: _nonePale);
    // The texel on the far side of the second lamp, out of reach of the first lamp's pool.
    final refAlpha = _texel(reference, 4.5, 3.1)[3];
    final thinAlpha = _texel(crowded, 4.5, 3.1)[3];
    expect(refAlpha, greaterThan(150));
    expect(thinAlpha / refAlpha, closeTo(0.3, 0.03));
  });

  test('lamps more than 1.5 tiles apart are not thinned', () {
    final reference = buildGlowField(lit: [_lamp(7, 6, _blue, 1, 0)], isPale: _nonePale);
    final pair = buildGlowField(lit: [_lamp(5, 6, _orange, 0, 0), _lamp(7, 6, _blue, 1, 0)], isPale: _nonePale);
    expect(_texel(pair, 7.1, 6.1)[3], _texel(reference, 7.1, 6.1)[3]);
  });

  test('pale tile texels have lower alpha than the same spot on a non-pale tile', () {
    final bytes = buildGlowField(lit: [_lamp(6, 6, _orange, 0, 0)], isPale: (tx, ty) => tx == 6);
    // Mirror texels around the lamp: x=5.875 is on tile 5 (not pale), x=6.125 on tile 6 (pale).
    final plain = _texel(bytes, 5.875, 5.875);
    final pale = _texel(bytes, 6.125, 5.875);
    expect(pale[3], lessThan(plain[3]));
    expect(pale[3] / plain[3], closeTo(0.6, 0.03));
  });

  test('premultiplied: no colour channel exceeds alpha', () {
    final bytes = buildGlowField(
      lit: [_lamp(5, 6, _orange, 0, 0), _lamp(7, 6, _blue, 1, 0)],
      isPale: (tx, ty) => tx > 6,
    );
    for (var i = 0; i < bytes.length; i += 4) {
      expect(bytes[i], lessThanOrEqualTo(bytes[i + 3]));
      expect(bytes[i + 1], lessThanOrEqualTo(bytes[i + 3]));
      expect(bytes[i + 2], lessThanOrEqualTo(bytes[i + 3]));
    }
  });

  test('stale decode is dropped: newer finishes first, older image is disposed', () async {
    await TestWidgetsFlutterBinding.ensureInitialized().runAsync(() async {
      final decodes = <Completer<ui.Image>>[];
      final field = GlowFieldImage(
        decode: (bytes, w, h) {
          final c = Completer<ui.Image>();
          decodes.add(c);
          return c.future;
        },
      );
      var changes = 0;
      field.onChanged = () => changes++;
      final first = field.update([_lamp(3, 3, _orange, 0, 0)], _nonePale);
      final second = field.update([_lamp(3, 3, _orange, 0, 0), _lamp(9, 9, _blue, 1, 0)], _nonePale);
      expect(decodes.length, 2);
      final newer = await _realImage(Uint8List(_w * _w * 4), _w, _w);
      final older = await _realImage(Uint8List(_w * _w * 4), _w, _w);
      decodes[1].complete(newer);
      await second;
      expect(field.image, same(newer));
      decodes[0].complete(older);
      await first;
      expect(field.image, same(newer));
      expect(older.debugDisposed, isTrue);
      expect(newer.debugDisposed, isFalse);
      expect(changes, 1);
      field.dispose();
    });
  });

  test('identical lit set twice rebuilds once, in any order', () async {
    await TestWidgetsFlutterBinding.ensureInitialized().runAsync(() async {
      var decodeCalls = 0;
      final field = GlowFieldImage(
        decode: (bytes, w, h) {
          decodeCalls++;
          return _realImage(bytes, w, h);
        },
      );
      final a = _lamp(3, 3, _orange, 0, 0);
      final b = _lamp(9, 9, _blue, 1, 2);
      await field.update([a, b], _nonePale);
      await field.update([b, a], _nonePale);
      expect(field.rebuildCount, 1);
      expect(decodeCalls, 1);
      await field.update([a], _nonePale);
      expect(field.rebuildCount, 2);
      field.dispose();
    });
  });

  test('building the field for 24 lamps takes at most 4 ms', () {
    final lamps = <GlowLamp>[
      for (var road = 0; road < 8; road++)
        for (var i = 0; i < 3; i++)
          _lamp(
            1.0 + (road * 1.5 + i * 0.7) % 11.0,
            1.0 + (road * 3 + i * 4) % 11.0,
            road.isEven ? _orange : _blue,
            road,
            i * 2,
          ),
    ];
    bool pale(int tx, int ty) => (tx + ty) % 5 == 0;
    buildGlowField(lit: lamps, isPale: pale); // warm-up
    var best = const Duration(days: 1);
    for (var run = 0; run < 5; run++) {
      final watch = Stopwatch()..start();
      buildGlowField(lit: lamps, isPale: pale);
      watch.stop();
      if (watch.elapsed < best) best = watch.elapsed;
    }
    debugPrint('glow field 24 lamps best of 5: ${best.inMicroseconds} us');
    expect(best.inMicroseconds, lessThanOrEqualTo(4000));
  });
}
