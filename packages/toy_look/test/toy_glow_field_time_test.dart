import 'dart:async';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:toy_look/toy_look.dart';

const _lit = [
  ToyGlowLamp(gx: 3.5, gy: 4.5, hue: ui.Color(0xFFFFC040), rankMajor: 0, rankMinor: 2),
  ToyGlowLamp(gx: 9.5, gy: 2.5, hue: ui.Color(0xFF40C0FF), rankMajor: 1, rankMinor: 0),
];

const _litOne = [ToyGlowLamp(gx: 3.5, gy: 4.5, hue: ui.Color(0xFFFFC040), rankMajor: 0, rankMinor: 2)];

bool _pale(int tx, int ty) => (tx + ty) % 3 == 0;

Future<ui.Image> _decodeRgba(Uint8List bytes, int w, int h) {
  final done = Completer<ui.Image>();
  ui.decodeImageFromPixels(bytes, w, h, ui.PixelFormat.rgba8888, done.complete);
  return done.future;
}

void main() {
  testWidgets('a day-night-day sequence rebuilds once per change of time', (tester) async {
    var decodes = 0;
    final field = ToyGlowFieldImage(
      gridSize: 13,
      decode: (bytes, w, h) {
        decodes++;
        return _decodeRgba(bytes, w, h);
      },
    );
    addTearDown(field.dispose);
    Future<void> step(ToyTime time) => tester.runAsync(() => field.update(_lit, _pale, time: time));

    await step(ToyTime.day);
    expect(field.rebuildCount, 1);
    await step(ToyTime.day);
    expect(field.rebuildCount, 1);
    await step(ToyTime.night);
    expect(field.rebuildCount, 2);
    await step(ToyTime.night);
    expect(field.rebuildCount, 2);
    await step(ToyTime.day);
    expect(field.rebuildCount, 3);
    expect(decodes, 3);
  });

  testWidgets('a change of the lit set at the same time rebuilds once', (tester) async {
    final field = ToyGlowFieldImage(gridSize: 13, decode: _decodeRgba);
    addTearDown(field.dispose);

    await tester.runAsync(() => field.update(_lit, _pale, time: ToyTime.day));
    expect(field.rebuildCount, 1);
    await tester.runAsync(() => field.update(_litOne, _pale, time: ToyTime.day));
    expect(field.rebuildCount, 2);
    await tester.runAsync(() => field.update(_litOne, _pale, time: ToyTime.day));
    expect(field.rebuildCount, 2);
  });

  testWidgets('an omitted time after a timed call is one key change, then holds', (tester) async {
    // Documented outcome: the untimed key is the bare lit key, which differs from the timed key
    // ("day|..." or "night|..."), so the first untimed call rebuilds once; the next untimed call holds.
    final field = ToyGlowFieldImage(gridSize: 13, decode: _decodeRgba);
    addTearDown(field.dispose);

    await tester.runAsync(() => field.update(_lit, _pale, time: ToyTime.day));
    expect(field.rebuildCount, 1);
    await tester.runAsync(() => field.update(_lit, _pale));
    expect(field.rebuildCount, 2);
    await tester.runAsync(() => field.update(_lit, _pale));
    expect(field.rebuildCount, 2);
  });
}
