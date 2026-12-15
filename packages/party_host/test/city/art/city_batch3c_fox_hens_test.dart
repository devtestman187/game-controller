import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/src/city/art/city_layout.dart';
import 'package:party_host/src/city/art/city_life_animals.dart';
import 'package:party_host/src/city/art/city_life_painter.dart';
import 'package:party_host/src/city/art/city_prop_layer.dart';
import 'package:party_host/src/city/art/city_prop_sprites.dart';
import 'package:party_host/src/city/city_demo_snapshot.dart';
import 'package:toy_look/toy_look.dart';

/// Batch 3C: the fox and the two hens in the life layer, above the tint, with a little code motion (the hens peck, the
/// fox sways). Day set by day, night set at night, the two crossing in between. Reduced motion (no clock) = no motion.

const _size = Size(1920, 1080);
const _manifestPath = '../../assets/images/city/props/manifest.json';
const _side = 200;

/// The caps from the slice: the fox sways at most 3 degrees, a hen tilts at most 0.35 rad (about 20 degrees).
const _foxCapRad = 0.0523599;
const _henCapRad = 0.35;

const _dayRed = Color(0xFFFF0000);
const _nightBlue = Color(0xFF0000FF);

Future<ui.Image> _solid(Color colour) async {
  final recorder = ui.PictureRecorder();
  ui.Canvas(recorder).drawRect(Rect.fromLTWH(0, 0, _side.toDouble(), _side.toDouble()), Paint()..color = colour);
  final picture = recorder.endRecording();
  final image = await picture.toImage(_side, _side);
  picture.dispose();
  return image;
}

Future<CityPropSprites> _props() async {
  final day = await _solid(_dayRed);
  final night = await _solid(_nightBlue);
  return CityPropSprites.fromManifest(
    File(_manifestPath).readAsStringSync(),
    (file) async => file.startsWith('day/') ? day : night,
  );
}

CityLayout _layout() {
  final snapshot = cityDemoSnapshot();
  return CityLayout.compute(size: _size, board: snapshot.board, rules: snapshot.rules);
}

Future<({Uint8List rgba, int width})> _render(void Function(Canvas canvas) paint) async {
  final recorder = ui.PictureRecorder();
  paint(Canvas(recorder));
  final picture = recorder.endRecording();
  final image = await picture.toImage(_size.width.round(), _size.height.round());
  picture.dispose();
  final data = (await image.toByteData())!;
  return (rgba: data.buffer.asUint8List(), width: image.width);
}

({int r, int g, int b, int a}) _at(({Uint8List rgba, int width}) img, Offset p) {
  final i = (p.dy.round() * img.width + p.dx.round()) * 4;
  return (r: img.rgba[i], g: img.rgba[i + 1], b: img.rgba[i + 2], a: img.rgba[i + 3]);
}

List<CityPropPlacement> _animals(CityPropSprites sprites) => [
  for (final p in sprites.placements)
    if (p.sprite == 'fox' || p.sprite == 'hen') p,
];

void main() {
  late CityPropSprites sprites;
  setUpAll(() async => sprites = await _props());

  test('the manifest has one fox and two hens, and the still layer never draws them', () {
    expect(_animals(sprites).where((p) => p.sprite == 'fox'), hasLength(1));
    expect(_animals(sprites).where((p) => p.sprite == 'hen'), hasLength(2));
    expect(cityStillPropNames, isNot(contains('fox')));
    expect(cityStillPropNames, isNot(contains('hen')));
    final ids = cityStillProps(sprites).map((p) => p.sprite).toSet();
    expect(ids, isNot(contains('fox')));
    expect(ids, isNot(contains('hen')));
  });

  test('anchor stays on its projected point at every phase', () {
    final stage = _layout().stage;
    for (final p in _animals(sprites)) {
      final point = stage.project(p.gx, p.gy, p.z);
      final index = _animals(sprites).indexOf(p);
      for (var step = 0; step < 1200; step++) {
        final t = step * 0.05;
        final angle = p.sprite == 'fox' ? cityFoxAngle(t) : cityHenPeckAngle(t, index);
        final moved = MatrixUtils.transformPoint(cityTurnAbout(point, angle), point);
        expect((moved - point).distance, lessThan(1e-9), reason: '${p.key} at $t');
      }
    }
  });

  test('anchor pixel stays the sprite colour at every phase when drawn', () async {
    final stage = _layout().stage;
    for (final p in _animals(sprites)) {
      final point = stage.project(p.gx, p.gy, p.z);
      for (final t in [0.0, 0.7, 1.3, 2.9, 4.4, 7.1, 11.3]) {
        final img = await _render(
          (canvas) => paintCityFoxAndHens(canvas, stage, sprites, t: t, nightMix: 0, moving: true),
        );
        final c = _at(img, point);
        expect((c.r, c.b, c.a), (255, 0, 255), reason: '${p.key} at $t');
      }
    }
  });

  test('motion is bounded: fox at most 3 degrees, hens at most 0.35 rad, and they do move', () {
    var foxMax = 0.0;
    var henMax = 0.0;
    for (var step = 0; step < 4000; step++) {
      final t = step * 0.05;
      foxMax = foxMax > cityFoxAngle(t).abs() ? foxMax : cityFoxAngle(t).abs();
      for (final h in [0, 1]) {
        henMax = henMax > cityHenPeckAngle(t, h).abs() ? henMax : cityHenPeckAngle(t, h).abs();
      }
    }
    expect(foxMax, lessThanOrEqualTo(_foxCapRad));
    expect(foxMax, greaterThan(0.01));
    expect(henMax, lessThanOrEqualTo(_henCapRad));
    expect(henMax, greaterThan(0.1));
  });

  test('hens peck for a short moment every few seconds, staggered', () {
    var tilted0 = 0;
    var both = 0;
    const steps = 4000;
    for (var step = 0; step < steps; step++) {
      final t = step * 0.05;
      final a = cityHenPeckAngle(t, 0).abs() > 1e-9;
      final b = cityHenPeckAngle(t, 1).abs() > 1e-9;
      if (a) tilted0++;
      if (a && b) both++;
    }
    expect(tilted0, lessThan(steps ~/ 3), reason: 'a peck is short');
    expect(tilted0, greaterThan(0), reason: 'a hen does peck');
    expect(both, 0, reason: 'the two hens never peck at the same moment');
  });

  test('night uses the night set, day the day set, dusk crosses the two', () async {
    final stage = _layout().stage;
    final fox = _animals(sprites).singleWhere((p) => p.sprite == 'fox');
    final point = stage.project(fox.gx, fox.gy, fox.z);
    for (final (mix, wantRed, wantBlue) in [(0.0, true, false), (1.0, false, true)]) {
      final img = await _render(
        (canvas) => paintCityFoxAndHens(canvas, stage, sprites, t: 0, nightMix: mix, moving: true),
      );
      final c = _at(img, point);
      expect(c.r == 255, wantRed, reason: 'mix $mix');
      expect(c.b == 255, wantBlue, reason: 'mix $mix');
    }
    final dusk = await _render(
      (canvas) => paintCityFoxAndHens(canvas, stage, sprites, t: 0, nightMix: 0.5, moving: true),
    );
    final c = _at(dusk, point);
    expect(c.r, greaterThan(0));
    expect(c.b, greaterThan(0));
  });

  test('reduced motion: no motion at any time', () async {
    final stage = _layout().stage;
    final still = await _render(
      (canvas) => paintCityFoxAndHens(canvas, stage, sprites, t: 0, nightMix: 0, moving: false),
    );
    for (final t in [1.3, 2.9, 7.1]) {
      final other = await _render(
        (canvas) => paintCityFoxAndHens(canvas, stage, sprites, t: t, nightMix: 0, moving: false),
      );
      expect(other.rgba, orderedEquals(still.rgba), reason: 'at $t');
    }
  });

  test('the life painter draws the fox with props loaded, by day red and at night blue, and none without', () async {
    final stage = _layout().stage;
    final fox = _animals(sprites).singleWhere((p) => p.sprite == 'fox');
    final point = stage.project(fox.gx, fox.gy, fox.z);
    final look = ToyLook.build(palette: ToyPalette.sunny, tv: false);
    Future<({Uint8List rgba, int width})> life({required bool daylight, required bool loaded}) => _render(
      (canvas) => CityLifePainter(
        layout: _layout(),
        look: look,
        daylight: daylight,
        propsLoaded: loaded,
        props: loaded ? sprites : null,
      ).paint(canvas, _size),
    );
    final day = _at(await life(daylight: true, loaded: true), point);
    expect((day.r, day.b), (255, 0));
    final night = _at(await life(daylight: false, loaded: true), point);
    expect((night.r, night.b), (0, 255));
    final off = _at(await life(daylight: true, loaded: false), point);
    expect(off.r == 255 && off.b == 0 && off.g == 0, isFalse, reason: 'props not loaded: nothing drawn');
  });
}
