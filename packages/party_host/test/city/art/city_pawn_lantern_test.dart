import 'dart:typed_data' show Uint8List;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/src/city/art/city_dusk_cutout.dart';
import 'package:party_host/src/city/art/city_layout.dart';
import 'package:party_host/src/city/art/city_overlay_painter.dart';
import 'package:party_host/src/city/art/city_pawn_sprites.dart';
import 'package:party_host/src/city/art/city_scene.dart';
import 'package:party_host/src/city/rules.dart';
import 'package:toy_look/toy_look.dart';

import 'city_art_support.dart';

/// The night lantern pool under a Toy Pawn (batch 4C): a warm radial pool on the ground under each present pawn, at
/// night only, half a tile wide, at most 0.06 alpha so the ground lifts less than the 0.08 pale-ground cap and no
/// byte passes 235. The sprites are tiny stand-ins so the probes read the pool and not a pawn.

const _size = ui.Size(960, 540);
const _backdrop = 100;
const _colors = ['blue', 'orange', 'purple', 'teal', 'pink', 'yellow'];
const _accessories = ['ears', 'antenna', 'bow', 'cap', 'tuft', 'crown'];
const _faces = ['smile', 'blink', 'happy', 'oops'];

/// The pool hue as the lighting standard clamps the warm white to 232 a channel: red 232, blue 214.
const _hueRed = 232;
const _hueBlue = 214;
const _peak = 0.06;

Future<ui.Image> _dot() async {
  final recorder = ui.PictureRecorder();
  ui.Canvas(recorder).drawRect(const Rect.fromLTWH(0, 0, 4, 4), Paint()..color = const Color(0xFF000000));
  final picture = recorder.endRecording();
  final image = await picture.toImage(4, 4);
  picture.dispose();
  return image;
}

Future<CityPawnSprites> _sprites() async {
  final image = await _dot();
  const rect = Rect.fromLTWH(190, 296, 4, 4);
  final set = <String, CityPawnSprite>{};
  void put(String key) => set[key] = (image: image, rect: rect);
  put('shadow');
  for (final c in _colors) {
    put('body_$c');
    put('acc_ears_$c');
  }
  for (final f in _faces) {
    put('face_$f');
  }
  put('acc_cap');
  return CityPawnSprites(
    day: Map.of(set),
    night: {...set, 'lantern': (image: image, rect: rect)},
    colors: _colors,
    accessories: _accessories,
    faces: _faces,
  );
}

CityLayout _layout() => CityLayout.compute(size: _size, board: standardBoard(), rules: CityRules.standard);

CityScene _scene({int tile = 5, bool withToken = true, bool absent = false}) {
  final roadId = boardFor(2).districts[0].id;
  return CityScene(
    roads: const [],
    tokens: [
      if (withToken) CityTokenScene(playerId: 'p0', seat: 0, roadId: roadId, tilePosition: tile, absent: absent),
    ],
    gate: null,
    hasRoadworksCone: false,
    strip: const [],
  );
}

CityOverlayPainter _painter(CityScene scene, {CityPawnSprites? pawns, double? nightMix, bool newLook = true}) =>
    CityOverlayPainter(
      layout: _layout(),
      scene: scene,
      look: ToyLook.build(palette: ToyPalette.sunny, tv: false),
      newLook: newLook,
      pawns: pawns,
      nightMix: nightMix,
      showNames: false,
    );

/// Draws [painter] on a flat grey screen and returns its bytes.
Future<Uint8List> _render(WidgetTester tester, CityOverlayPainter painter) async {
  final bytes = await tester.runAsync(() async {
    final recorder = ui.PictureRecorder();
    final canvas = ui.Canvas(recorder, ui.Offset.zero & _size);
    canvas.drawRect(
      ui.Offset.zero & _size,
      Paint()..color = const Color.fromARGB(255, _backdrop, _backdrop, _backdrop),
    );
    painter.paint(canvas, _size);
    final image = await recorder.endRecording().toImage(960, 540);
    return (await image.toByteData())!.buffer.asUint8List();
  });
  return bytes!;
}

({int r, int g, int b}) _at(Uint8List bytes, Offset p) {
  final i = 4 * (p.dy.round() * 960 + p.dx.round());
  return (r: bytes[i], g: bytes[i + 1], b: bytes[i + 2]);
}

void main() {
  final layout = _layout();
  final tileWidth = layout.stage.tileWidth;
  final scene = _scene();
  final foot = _painter(scene).tokenFoot(scene.tokens.single);

  /// What a pool of [alpha] at its centre leaves on the grey: red and blue, from the hue and the backdrop.
  int red(double fraction, double mix) => (_backdrop + _peak * mix * (1 - fraction) * (_hueRed - _backdrop)).round();
  int blue(double fraction, double mix) => (_backdrop + _peak * mix * (1 - fraction) * (_hueBlue - _backdrop)).round();

  group('lantern pool', () {
    testWidgets('at night the ground under a present pawn is lit, falling off to nothing at half a tile', (
      tester,
    ) async {
      final pawns = await tester.runAsync(_sprites);
      final bytes = await _render(tester, _painter(scene, pawns: pawns, nightMix: 1));
      // Half way out to the side (0.25 tile of 0.5): half the peak.
      final half = _at(bytes, foot + Offset(0.25 * tileWidth, 0));
      expect(half.r, inInclusiveRange(red(0.5, 1) - 1, red(0.5, 1) + 1));
      expect(half.b, inInclusiveRange(blue(0.5, 1) - 1, blue(0.5, 1) + 1));
      expect(half.r, greaterThan(_backdrop + 2), reason: 'visibly lit');
      // The pool lies flat on the ground: 0.1 tile straight below the foot is 0.4 of its height (0.25 tile).
      final below = _at(bytes, foot + Offset(0, 0.1 * tileWidth));
      expect(below.r, inInclusiveRange(red(0.4, 1) - 1, red(0.4, 1) + 1));
      // Past the pool: the grey is untouched, to the side and below.
      expect(_at(bytes, foot + Offset(0.55 * tileWidth, 0)).r, _backdrop);
      expect(_at(bytes, foot + Offset(0, 0.3 * tileWidth)).r, _backdrop);
    });

    testWidgets('the pool never lifts a pale ground past the cap: no byte over 235, lift under 0.08', (tester) async {
      final pawns = await tester.runAsync(_sprites);
      final bytes = await _render(tester, _painter(scene, pawns: pawns, nightMix: 1));
      var most = 0;
      for (var dx = -0.5; dx <= 0.5; dx += 0.05) {
        for (var dy = -0.25; dy <= 0.25; dy += 0.05) {
          final p = _at(bytes, foot + Offset(dx * tileWidth, dy * tileWidth));
          if (dx.abs() < 0.1 && dy.abs() < 0.1) continue; // the pawn's own stand-in pixels
          most = [most, p.r - _backdrop].reduce((a, b) => a > b ? a : b);
        }
      }
      expect(most, lessThanOrEqualTo((0.08 * 255).floor()));
      expect(_hueRed, lessThanOrEqualTo(235));
    });

    testWidgets('the pool fades with the dusk ease: half way is half the light', (tester) async {
      final pawns = await tester.runAsync(_sprites);
      final bytes = await _render(tester, _painter(scene, pawns: pawns, nightMix: 0.5));
      final half = _at(bytes, foot + Offset(0.25 * tileWidth, 0));
      expect(half.r, inInclusiveRange(red(0.5, 0.5) - 1, red(0.5, 0.5) + 1));
    });

    testWidgets('no pool by day, without the sprites, without New look, or without a pawn', (tester) async {
      final pawns = await tester.runAsync(_sprites);
      final spot = foot + Offset(0.25 * tileWidth, 0);
      expect(_at(await _render(tester, _painter(scene, pawns: pawns, nightMix: 0)), spot).r, _backdrop);
      // The code pawn stands there, so these two compare whole frames: night draws what the day draws.
      final codeDay = await _render(tester, _painter(scene, nightMix: 0));
      final codeNight = await _render(tester, _painter(scene, nightMix: 1));
      expect(codeNight, orderedEquals(codeDay), reason: 'no sprites loaded: no pool');
      final oldDay = await _render(tester, _painter(scene, pawns: pawns, nightMix: 0, newLook: false));
      final oldNight = await _render(tester, _painter(scene, pawns: pawns, nightMix: 1, newLook: false));
      expect(oldNight, orderedEquals(oldDay), reason: 'New look off: no pool');
      final empty = _scene(withToken: false);
      expect(_at(await _render(tester, _painter(empty, pawns: pawns, nightMix: 1)), spot).r, _backdrop);
    });

    testWidgets('an absent player has no lantern pool', (tester) async {
      final pawns = await tester.runAsync(_sprites);
      final gone = _scene(absent: true);
      final bytes = await _render(tester, _painter(gone, pawns: pawns, nightMix: 1));
      expect(_at(bytes, foot + Offset(0.25 * tileWidth, 0)).r, _backdrop);
    });
  });

  group('the dusk cut-out', () {
    testWidgets('a pawn move leaves the cut-out painter alone and repaints the overlay', (tester) async {
      final pawns = await tester.runAsync(_sprites);
      CityDuskCutoutPainter cutout() =>
          CityDuskCutoutPainter(layout: layout, sprites: null, tint: const Color(0x66000020));
      expect(cutout().shouldRepaint(cutout()), isFalse);
      final a = _painter(_scene(tile: 3), pawns: pawns, nightMix: 1);
      final b = _painter(_scene(tile: 4), pawns: pawns, nightMix: 1);
      expect(b.shouldRepaint(a), isTrue, reason: 'the pawn moved on the overlay');
    });
  });
}
