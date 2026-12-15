import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/src/city/art/city_grid.dart';
import 'package:party_host/src/city/art/city_house_sprites.dart';
import 'package:party_host/src/city/art/city_layout.dart';
import 'package:party_host/src/city/art/city_life_painter.dart';
import 'package:party_host/src/city/art/city_painter.dart';
import 'package:party_host/src/city/city_demo_snapshot.dart';
import 'package:toy_look/toy_look.dart';

/// Slice B1: the manifest v2 parser, the day or night pick in the still layer, and the life layer's glows and smoke,
/// which stay off only while the house images are drawn.

const _size = Size(1920, 1080);
const _kinds = ['cog', 'candy', 'pepper', 'lantern'];
const _side = 128;

/// The anchor of the fixture images and the offset that completes the (320, 468) every real entry sums to.
const _anchor = Offset(64, 100);

ToyLook _look() => ToyLook.build(palette: ToyPalette.sunny, tv: false);

Map<String, Object?> _entry(String file, {num offsetX = 256, num offsetY = 368}) => {
  'file': file,
  'anchorX': 64,
  'anchorY': 100,
  'offsetX': offsetX,
  'offsetY': offsetY,
};

String _manifest({Map<String, Object?>? badEntry}) => jsonEncode({
  'version': 2,
  'tilePx': 384,
  'canvasPx': 640,
  'sets': {
    for (final set in ['day', 'night'])
      set: {
        for (final kind in _kinds)
          for (var i = 0; i < 4; i++)
            '${kind}_$i': badEntry != null && kind == 'pepper' && i == 3 ? badEntry : _entry('$set/${kind}_$i.webp'),
      },
  },
});

Future<ui.Image> _solid(Color colour) async {
  final recorder = ui.PictureRecorder();
  Canvas(recorder).drawRect(const Rect.fromLTWH(0, 0, 128, 128), Paint()..color = colour);
  final picture = recorder.endRecording();
  final image = await picture.toImage(_side, _side);
  picture.dispose();
  return image;
}

/// The day set is solid red, the night set solid blue.
Future<CityHouseSprites> fixtureSprites() async {
  final day = await _solid(const Color(0xFFFF0000));
  final night = await _solid(const Color(0xFF0000FF));
  return CityHouseSprites.fromManifest(_manifest(), (file) async => file.startsWith('day/') ? day : night);
}

CityPainter _painter({required bool daylight, CityHouseSprites? sprites}) {
  final snapshot = cityDemoSnapshot();
  final cache = CityStaticCache();
  addTearDown(cache.dispose);
  return CityPainter(
    layout: CityLayout.compute(size: _size, board: snapshot.board, rules: snapshot.rules),
    board: snapshot.board,
    look: _look(),
    cache: cache,
    daylight: daylight,
    houseSprites: sprites,
  );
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

/// The middle of the first cog-hill house's image on screen: the tile centre, then up by the anchor's lead over the
/// image's middle row, at 129.5 / 384 screen px per image px (the 1920x1080 stage has unit 1.0).
Offset _firstHouseMiddle() {
  final stage = CityStage.fit(_size);
  final block = cityDistrictBlocks['cog-hill']!;
  final centre = stage.centreOf((gx: block.gx, gy: block.gy));
  return Offset(centre.dx, centre.dy + (_side / 2 - _anchor.dy) * 129.5 / 384);
}

void main() {
  group('manifest v2', () {
    test('parses both sets, the anchors, and the tile size', () async {
      final sprites = await fixtureSprites();
      expect(sprites.tilePx, 384);
      final day = sprites.spriteFor('pepper-hill', 3, daylight: true)!;
      final night = sprites.spriteFor('lantern-hill', 0, daylight: false)!;
      expect(day.anchor, const Offset(64, 100));
      expect(night.anchor, const Offset(64, 100));
      expect(identical(day.image, night.image), isFalse, reason: 'the two sets hold their own images');
      expect(sprites.spriteFor('cog-hill', 4, daylight: true), isNull);
    });

    test('an entry whose anchor plus offset is not (320, 468) fails the load', () async {
      final tiny = await _solid(const Color(0xFF000000));
      expect(
        () => CityHouseSprites.fromManifest(
          _manifest(badEntry: _entry('day/pepper_3.webp', offsetX: 255)),
          (f) async => tiny,
        ),
        throwsFormatException,
      );
    });

    test('a fractional offset fails the load: offsets are whole pixels', () async {
      final tiny = await _solid(const Color(0xFF000000));
      expect(
        () => CityHouseSprites.fromManifest(
          _manifest(badEntry: _entry('day/pepper_3.webp', offsetX: 256.5)),
          (f) async => tiny,
        ),
        throwsFormatException,
      );
    });

    test('the decoded bytes count both sets', () async {
      final sprites = await fixtureSprites();
      // 2 sets x 16 houses x 128 x 128 x 4 bytes.
      expect(sprites.decodedBytes, 2 * 16 * 128 * 128 * 4);
    });
  });

  group('the still layer picks the set by daylight', () {
    test('day draws the day set', () async {
      final sprites = await fixtureSprites();
      final image = await _render(_painter(daylight: true, sprites: sprites).paintStatic);
      final c = _at(image, _firstHouseMiddle());
      expect((c.r, c.g, c.b), (255, 0, 0));
    });

    test('night draws the night set', () async {
      final sprites = await fixtureSprites();
      final image = await _render(_painter(daylight: false, sprites: sprites).paintStatic);
      final c = _at(image, _firstHouseMiddle());
      expect((c.r, c.g, c.b), (0, 0, 255));
    });

    test('no sprites: neither set shows, the painter draws its own house', () async {
      for (final daylight in [true, false]) {
        final image = await _render(_painter(daylight: daylight).paintStatic);
        final c = _at(image, _firstHouseMiddle());
        expect((c.r, c.g, c.b), isNot(anyOf((255, 0, 0), (0, 0, 255))), reason: 'daylight $daylight');
      }
    });
  });

  group('the life layer', () {
    CityLifePainter life({required bool daylight, required bool spritesLoaded}) {
      final snapshot = cityDemoSnapshot();
      return CityLifePainter(
        layout: CityLayout.compute(size: _size, board: snapshot.board, rules: snapshot.rules),
        daylight: daylight,
        spritesLoaded: spritesLoaded,
      );
    }

    CityLayout layout() {
      final snapshot = cityDemoSnapshot();
      return CityLayout.compute(size: _size, board: snapshot.board, rules: snapshot.rules);
    }

    Future<({Uint8List rgba, int width})> paint(CityLifePainter p) => _render((canvas) => p.paint(canvas, _size));

    test('night: the window glows show with the painted houses and go with the sprites', () async {
      final window = lifeFrame(0, layout()).districts['cog-hill']!.windows.first;
      final painted = _at(await paint(life(daylight: false, spritesLoaded: false)), window.center);
      final sprites = _at(await paint(life(daylight: false, spritesLoaded: true)), window.center);
      expect(painted.a, greaterThan(100), reason: 'a lit window over the painted house');
      expect(sprites.a, 0, reason: 'the sprite carries its own windows');
    });

    test('the chimney smoke shows with the painted houses and goes with the sprites, by day too', () async {
      for (final daylight in [true, false]) {
        final puffs = lifeFrame(0, layout()).districts['cog-hill']!.puffs.where((p) => !p.ring).toList()
          ..sort((a, b) => b.alpha.compareTo(a.alpha));
        final puff = puffs.first;
        final painted = _at(await paint(life(daylight: daylight, spritesLoaded: false)), puff.pos);
        final sprites = _at(await paint(life(daylight: daylight, spritesLoaded: true)), puff.pos);
        expect(painted.a, greaterThan(0), reason: 'smoke with the painted houses, daylight $daylight');
        expect(sprites.a, 0, reason: 'no smoke with the sprites, daylight $daylight');
      }
    });

    test('a change of the flag repaints', () {
      expect(
        life(daylight: true, spritesLoaded: true).shouldRepaint(life(daylight: true, spritesLoaded: false)),
        isTrue,
      );
    });
  });
}
