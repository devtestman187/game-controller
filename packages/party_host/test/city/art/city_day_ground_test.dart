import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/src/city/art/city_layout.dart';
import 'package:party_host/src/city/art/city_painter.dart';
import 'package:party_host/src/city/city_demo_snapshot.dart';
import 'package:toy_look/toy_look.dart';

/// Map redesign 4d1: the day ground (grass about #5CCB5F, checker contrast cut to 25% of the old one) and the violet
/// static shadows (#3B3A8C at 35%) in the cached static layer. Night stays as it was. Every expected colour here is a
/// literal worked out by hand from the plan, not read from the code.

const _size = Size(1920, 1080);

/// The new light grass, and the dark square: the old pair was #7ACB5A / #63B94A, so 25% of that gap is
/// (-6, -5, -4) below the light one.
const _grassLight = (92, 203, 95);
const _grassDark = (86, 198, 91);

/// #3B3A8C at 35% (alpha 0x59 = 89 of 255) over each grass square, per channel by hand:
/// light: 0.651 * 92 + 0.349 * 59 = 80, 0.651 * 203 + 0.349 * 58 = 152, 0.651 * 95 + 0.349 * 140 = 111;
/// dark: 0.651 * 86 + 0.349 * 59 = 77, 0.651 * 198 + 0.349 * 58 = 149, 0.651 * 91 + 0.349 * 140 = 108.
const _shadowOnLight = (80, 152, 111);
const _shadowOnDark = (77, 149, 108);

ToyLook _look() => ToyLook.build(palette: ToyPalette.sunny, tv: false);

Future<(Uint8List, int)> _renderStatic(WidgetTester tester, {required bool daylight}) async {
  final snapshot = cityDemoSnapshot();
  final layout = CityLayout.compute(size: _size, board: snapshot.board, rules: snapshot.rules);
  final cache = CityStaticCache();
  addTearDown(cache.dispose);
  final painter = CityPainter(layout: layout, board: snapshot.board, look: _look(), cache: cache, daylight: daylight);
  final recorder = ui.PictureRecorder();
  painter.paintStatic(Canvas(recorder));
  final picture = recorder.endRecording();
  final image = await tester.runAsync(() => picture.toImage(_size.width.round(), _size.height.round()));
  final data = await tester.runAsync(() => image!.toByteData());
  final bytes = Uint8List.fromList(data!.buffer.asUint8List());
  final width = image!.width;
  image.dispose();
  picture.dispose();
  return (bytes, width);
}

int _countNear(Uint8List rgba, (int, int, int) want, int tolerance) {
  var n = 0;
  for (var i = 0; i < rgba.length; i += 4) {
    if ((rgba[i] - want.$1).abs() <= tolerance &&
        (rgba[i + 1] - want.$2).abs() <= tolerance &&
        (rgba[i + 2] - want.$3).abs() <= tolerance) {
      n++;
    }
  }
  return n;
}

(int, int, int) _rgb(Color c) => ((c.r * 255).round(), (c.g * 255).round(), (c.b * 255).round());

void main() {
  testWidgets('by day the board is the new grass: #5CCB5F and a faint checker square #56C65B', (tester) async {
    final (rgba, _) = await _renderStatic(tester, daylight: true);
    expect(_countNear(rgba, _grassLight, 2), greaterThan(8000), reason: 'light squares');
    expect(_countNear(rgba, _grassDark, 2), greaterThan(8000), reason: 'dark squares');
    expect(_countNear(rgba, (0x7A, 0xCB, 0x5A), 2), 0, reason: 'the old light grass is gone');
    expect(_countNear(rgba, (0x63, 0xB9, 0x4A), 2), 0, reason: 'the old dark grass is gone');
  });

  testWidgets('by day the static layer carries violet shadows: #3B3A8C at 35% over the grass squares', (tester) async {
    final (rgba, _) = await _renderStatic(tester, daylight: true);
    final onLight = _countNear(rgba, _shadowOnLight, 3);
    final onDark = _countNear(rgba, _shadowOnDark, 3);
    expect(onLight + onDark, greaterThan(1500), reason: 'light $onLight dark $onDark');
    expect(onLight, greaterThan(300), reason: 'shadow on a light square');
    expect(onDark, greaterThan(300), reason: 'shadow on a dark square');
  });

  testWidgets('guard: the night board keeps its colours and has no day grass and no violet shadow', (tester) async {
    final (rgba, _) = await _renderStatic(tester, daylight: false);
    expect(_countNear(rgba, _rgb(CityPalette.board), 1), greaterThan(8000), reason: 'night light squares');
    expect(_countNear(rgba, _rgb(CityPalette.tray), 1), greaterThan(8000), reason: 'night dark squares');
    expect(_countNear(rgba, _grassLight, 2), 0);
    expect(_countNear(rgba, _grassDark, 2), 0);
    // A few night pixels (gradient edges) can land near these greens by chance; a shadow would be thousands.
    expect(_countNear(rgba, _shadowOnLight, 3), lessThan(30));
    expect(_countNear(rgba, _shadowOnDark, 3), lessThan(30));
  });
}
