import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/src/city/art/city_grid.dart';
import 'package:party_host/src/city/art/city_house_sprites_provider.dart';
import 'package:party_host/src/city/art/city_layout.dart';
import 'package:party_host/src/city/art/city_life_painter.dart';
import 'package:party_host/src/city/art/city_life_sky.dart';
import 'package:party_host/src/city/art/city_prop_layer.dart';
import 'package:party_host/src/city/art/city_prop_sprites.dart';
import 'package:party_host/src/city/city_demo_snapshot.dart';
import 'package:toy_look/toy_look.dart';

/// Batch 3D: the sky of the New look in the life layer, above the tint: four clouds that drift slowly sideways within their
/// band, the moon with its glow at night only, and about 30 small faint stars at night, never inside the board's outline.
/// Reduced motion (no clock) = nothing drifts or twinkles. Lighting standard: T1 frozen, T2 time, T3 shade, T5 glow cap.

const _size = Size(1920, 1080);
const _manifestPath = '../../assets/images/city/props/manifest.json';
const _side = 800;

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
    skip: cityPropSkippedSprites,
  );
}

CityLayout _layout() {
  final snapshot = cityDemoSnapshot();
  return CityLayout.compute(size: _size, board: snapshot.board, rules: snapshot.rules);
}

typedef _Img = ({Uint8List rgba, int width, int height});

Future<_Img> _render(void Function(Canvas canvas) paint) async {
  final recorder = ui.PictureRecorder();
  paint(Canvas(recorder));
  final picture = recorder.endRecording();
  final image = await picture.toImage(_size.width.round(), _size.height.round());
  picture.dispose();
  final data = (await image.toByteData())!;
  return (rgba: data.buffer.asUint8List(), width: image.width, height: image.height);
}

({int r, int g, int b, int a}) _at(_Img img, Offset p) {
  final i = (p.dy.round() * img.width + p.dx.round()) * 4;
  return (r: img.rgba[i], g: img.rgba[i + 1], b: img.rgba[i + 2], a: img.rgba[i + 3]);
}

/// The board's projected outline: the diamond through the four outer corners of the 13 x 13 grid.
bool _insideOutline(CityStage stage, Offset p) {
  final top = stage.project(0, 0);
  final bottom = stage.project(13, 13);
  final right = stage.project(13, 0);
  final left = stage.project(0, 13);
  final centre = Offset((left.dx + right.dx) / 2, (top.dy + bottom.dy) / 2);
  final halfW = (right.dx - left.dx) / 2;
  final halfH = (bottom.dy - top.dy) / 2;
  return (p.dx - centre.dx).abs() / halfW + (p.dy - centre.dy).abs() / halfH <= 1;
}

List<CityPropPlacement> _clouds(CityPropSprites s) => [
  for (final p in s.placements)
    if (p.sprite == 'cloud') p,
];

CityPropPlacement _moon(CityPropSprites s) => s.placements.singleWhere((p) => p.sprite == 'moon');

/// Where a sky placement sits on the screen, from the manifest's rule: grid (0, 0, z0) projected, plus dx/dy sprite px times
/// the px-per-sprite-px factor.
Offset _skyPoint(CityStage stage, CityPropPlacement p) =>
    stage.project(0, 0) + Offset(p.dx, p.dy) * (stage.tileWidth / 384);

void main() {
  late CityPropSprites sprites;
  setUpAll(() async => sprites = await _props());

  test('the manifest has 4 clouds and one night-only moon with a glow; the still layers never draw them', () {
    expect(_clouds(sprites), hasLength(4));
    final moon = _moon(sprites);
    expect(moon.nightOnly, isTrue);
    expect(moon.glow, isNotNull);
    for (final name in ['cloud', 'moon']) {
      expect(cityStillPropNames, isNot(contains(name)));
      expect(cityGroundPropNames, isNot(contains(name)));
    }
    expect(cityStillProps(sprites).where((p) => p.layer == 'sky'), isEmpty);
    expect(cityGroundProps(sprites).where((p) => p.layer == 'sky'), isEmpty);
  });

  test('the provider still decodes only what it needs: sky sprites load, the plaza slab does not', () {
    expect(cityPropSkippedSprites, {'plaza_slab'});
    expect(sprites.spriteFor('cloud', daylight: true), isNotNull);
    expect(sprites.spriteFor('cloud', daylight: false), isNotNull);
    expect(sprites.spriteFor('moon', daylight: false), isNotNull);
    expect(sprites.spriteFor('moon', daylight: true), isNull);
    expect(sprites.spriteFor('plaza_slab', daylight: true), isNull);
  });

  test('a still cloud sits where the manifest says: the projected (0,0) plus dx/dy times the factor', () {
    final stage = _layout().stage;
    final clouds = _clouds(sprites);
    for (var i = 0; i < clouds.length; i++) {
      final pose = cityCloudPose(stage, sprites, clouds[i], i, t: 12.3, moving: false);
      final want = _skyPoint(stage, clouds[i]);
      expect((pose.pos - want).distance, lessThan(1e-6), reason: clouds[i].key);
      expect(pose.alpha, 1);
    }
  });

  test('clouds drift sideways slowly, wrap within their band, and are unseen at the wrap', () {
    final stage = _layout().stage;
    final clouds = _clouds(sprites);
    final tile = stage.tileWidth;
    for (var i = 0; i < clouds.length; i++) {
      final band = cityCloudBand(stage, sprites, clouds[i]);
      expect(band.width, greaterThan(tile), reason: 'a band is wider than a tile');
      expect(band.width, lessThan(tile * 4), reason: 'a band stays inside its corner');
      final home = _skyPoint(stage, clouds[i]);
      expect(band.center.dx, closeTo(home.dx, 1e-6));
      var wraps = 0;
      var minX = double.infinity;
      var maxX = -double.infinity;
      var maxStep = 0.0;
      var previous = cityCloudPose(stage, sprites, clouds[i], i, t: 0, moving: true);
      for (var step = 1; step <= 1200; step++) {
        final pose = cityCloudPose(stage, sprites, clouds[i], i, t: step * 0.5, moving: true);
        expect(pose.pos.dy, closeTo(home.dy, 1e-6), reason: 'drift is sideways only');
        expect(pose.pos.dx, inInclusiveRange(band.left - 1e-6, band.right + 1e-6), reason: '${clouds[i].key} at $step');
        expect(pose.alpha, inInclusiveRange(0, 1));
        minX = math.min(minX, pose.pos.dx);
        maxX = math.max(maxX, pose.pos.dx);
        final move = pose.pos.dx - previous.pos.dx;
        if (move < -band.width * 0.8) {
          wraps++;
          expect(math.max(pose.alpha, previous.alpha), lessThan(0.05), reason: 'the jump back is not seen');
        } else {
          maxStep = math.max(maxStep, move.abs());
        }
        previous = pose;
      }
      expect(wraps, greaterThanOrEqualTo(1), reason: '${clouds[i].key} wraps within 600 s');
      expect(maxX - minX, greaterThan(band.width * 0.9), reason: 'it crosses most of its band');
      expect(maxStep / 0.5, lessThan(tile * 0.05), reason: 'slow: under 5 percent of a tile a second');
      expect(maxStep, greaterThan(0), reason: 'it does move');
    }
  });

  test('the clouds do not drift into the board: every band point stays outside the outline', () {
    final stage = _layout().stage;
    final clouds = _clouds(sprites);
    for (var i = 0; i < clouds.length; i++) {
      final band = cityCloudBand(stage, sprites, clouds[i]);
      for (var k = 0; k <= 20; k++) {
        final x = band.left + band.width * k / 20;
        expect(_insideOutline(stage, Offset(x, band.top)), isFalse, reason: '${clouds[i].key} at $k');
      }
    }
  });

  test('night uses the night cloud set, day the day set, dusk crosses the two', () async {
    final stage = _layout().stage;
    final cloud = _clouds(sprites).first;
    final point = _skyPoint(stage, cloud);
    for (final (mix, wantRed, wantBlue) in [(0.0, true, false), (1.0, false, true)]) {
      final img = await _render((c) => paintCitySky(c, stage, sprites, t: 0, nightMix: mix, moving: false));
      final px = _at(img, point);
      expect(px.r == 255, wantRed, reason: 'mix $mix');
      expect(px.b == 255, wantBlue, reason: 'mix $mix');
    }
    final dusk = _at(await _render((c) => paintCitySky(c, stage, sprites, t: 0, nightMix: 0.5, moving: false)), point);
    expect(dusk.r, greaterThan(0));
    expect(dusk.b, greaterThan(0));
  });

  test('the moon and its glow show at night only', () async {
    final stage = _layout().stage;
    final moon = _moon(sprites);
    final point = _skyPoint(stage, moon);
    // A point inside the glow (radius = diameter / 2 times the factor times the scale) but outside the stub moon image.
    final probe = point + const Offset(-150, 0);
    final glowRadius = moon.glow!.diameterPx * (stage.tileWidth / 384) * moon.scale / 2;
    expect(150, lessThan(glowRadius));
    final day = await _render((c) => paintCitySky(c, stage, sprites, t: 0, nightMix: 0, moving: false));
    expect(_at(day, point).a, 0, reason: 'no moon by day');
    expect(_at(day, probe).a, 0, reason: 'no glow by day');
    final night = await _render((c) => paintCitySky(c, stage, sprites, t: 0, nightMix: 1, moving: false));
    final moonPx = _at(night, point);
    expect((moonPx.b, moonPx.a), (255, 255), reason: 'the night moon sprite');
    final glow = _at(night, probe);
    // Spec: alpha 0.55 at the centre falling off by power 1.5 across the radius: 0.55 * (1 - 150 / 238.1) ^ 1.5 = 0.124.
    expect(glow.a, inInclusiveRange(24, 40));
    expect(glow.b, greaterThan(glow.r), reason: 'a blue-white glow');
    expect(glow.r, lessThanOrEqualTo(toyLightChannelMax), reason: 'T5: no channel past the light cap');
    expect(glow.g, lessThanOrEqualTo(toyLightChannelMax));
    expect(glow.b, lessThanOrEqualTo(toyLightChannelMax));
    final dusk = await _render((c) => paintCitySky(c, stage, sprites, t: 0, nightMix: 0.5, moving: false));
    expect(_at(dusk, probe).a, lessThan(glow.a), reason: 'the glow fades in with dusk');
    expect(_at(dusk, probe).a, greaterThan(0));
  });

  test('about 30 stars: seeded, small, faint, inside the sky area and never inside the board outline', () {
    final stage = _layout().stage;
    final stars = cityStars(stage);
    expect(stars, hasLength(30));
    expect(cityStars(stage).map((s) => s.pos).toList(), stars.map((s) => s.pos).toList(), reason: 'seeded');
    final area = stage.rect.intersect(Offset.zero & _size);
    for (final star in stars) {
      expect(_insideOutline(stage, star.pos), isFalse, reason: 'star at ${star.pos}');
      expect(area.contains(star.pos), isTrue);
      expect(star.radius, lessThanOrEqualTo(2.5 * stage.unit), reason: 'small');
      expect(star.radius, greaterThan(0));
      expect(star.alpha, inInclusiveRange(0.1, 0.5), reason: 'faint');
    }
    expect({for (final s in stars) s.pos}, hasLength(30), reason: 'no two on one spot');
  });

  test('stars show at night only, and every star pixel drawn lies outside the board outline', () async {
    final stage = _layout().stage;
    final day = await _render((c) => paintCityStars(c, stage, t: 3, nightMix: 0, moving: true));
    expect(day.rgba.any((b) => b != 0), isFalse, reason: 'no star by day');
    for (final t in [0.0, 2.3, 5.1]) {
      final night = await _render((c) => paintCityStars(c, stage, t: t, nightMix: 1, moving: true));
      var lit = 0;
      for (var y = 0; y < night.height; y++) {
        for (var x = 0; x < night.width; x++) {
          if (night.rgba[(y * night.width + x) * 4 + 3] == 0) continue;
          lit++;
          expect(_insideOutline(stage, Offset(x + 0.5, y + 0.5)), isFalse, reason: 'star pixel at $x,$y (t $t)');
        }
      }
      expect(lit, greaterThan(30), reason: 'stars are drawn at night (t $t)');
    }
  });

  test('stars twinkle with a clock, and stand still without one (reduced motion)', () async {
    final stage = _layout().stage;
    final a = await _render((c) => paintCityStars(c, stage, t: 0, nightMix: 1, moving: true));
    final b = await _render((c) => paintCityStars(c, stage, t: 1.7, nightMix: 1, moving: true));
    expect(b.rgba, isNot(orderedEquals(a.rgba)), reason: 'twinkle');
    final still0 = await _render((c) => paintCityStars(c, stage, t: 0, nightMix: 1, moving: false));
    final still1 = await _render((c) => paintCityStars(c, stage, t: 1.7, nightMix: 1, moving: false));
    expect(still1.rgba, orderedEquals(still0.rgba));
  });

  test('reduced motion: the whole sky is the same picture at every time, day and night (T1)', () async {
    final stage = _layout().stage;
    for (final mix in [0.0, 1.0]) {
      final first = await _render((c) => paintCitySky(c, stage, sprites, t: 0, nightMix: mix, moving: false));
      for (final t in [1.0, 37.0, 91.5]) {
        final other = await _render((c) => paintCitySky(c, stage, sprites, t: t, nightMix: mix, moving: false));
        expect(other.rgba, orderedEquals(first.rgba), reason: 'mix $mix at $t');
      }
    }
    final a = await _render((c) => paintCitySky(c, stage, sprites, t: 0, nightMix: 0, moving: true));
    final b = await _render((c) => paintCitySky(c, stage, sprites, t: 40, nightMix: 0, moving: true));
    expect(b.rgba, isNot(orderedEquals(a.rgba)), reason: 'with a clock the clouds drift');
  });

  test('T2: day and night paint the sky differently', () async {
    final stage = _layout().stage;
    final day = await _render((c) => paintCitySky(c, stage, sprites, t: 0, nightMix: 0, moving: false));
    final night = await _render((c) => paintCitySky(c, stage, sprites, t: 0, nightMix: 1, moving: false));
    expect(night.rgba, isNot(orderedEquals(day.rgba)));
  });

  test('the life painter draws the sky with props loaded and the moon only at night; nothing without props', () async {
    final stage = _layout().stage;
    final moon = _moon(sprites);
    final point = _skyPoint(stage, moon);
    final look = ToyLook.build(palette: ToyPalette.sunny, tv: false);
    Future<_Img> life({required bool daylight, required bool loaded}) => _render(
      (canvas) => CityLifePainter(
        layout: _layout(),
        look: look,
        daylight: daylight,
        propsLoaded: loaded,
        props: loaded ? sprites : null,
      ).paint(canvas, _size),
    );
    final night = _at(await life(daylight: false, loaded: true), point);
    expect((night.r, night.b), (0, 255), reason: 'night moon over the life layer');
    final day = _at(await life(daylight: true, loaded: true), point);
    expect(day.b == 255 && day.r == 0 && day.g == 0, isFalse, reason: 'no moon by day');
    final cloudPoint = _skyPoint(stage, _clouds(sprites).first);
    final dayCloud = _at(await life(daylight: true, loaded: true), cloudPoint);
    expect((dayCloud.r, dayCloud.b), (255, 0), reason: 'day cloud');
    final off = _at(await life(daylight: false, loaded: false), point);
    expect(off.b == 255 && off.r == 0 && off.g == 0, isFalse, reason: 'props not loaded: no sky');
  });

  test('T3: the sky code builds no ToyLook of its own', () {
    final text = File('lib/src/city/art/city_life_sky.dart').readAsStringSync();
    expect(text.contains('ToyLook('), isFalse);
  });
}
