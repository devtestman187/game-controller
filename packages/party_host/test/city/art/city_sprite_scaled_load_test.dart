import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/src/city/art/city_grid.dart';
import 'package:party_host/src/city/art/city_house_sprites.dart';
import 'package:party_host/src/city/art/city_house_sprites_provider.dart';
import 'package:party_host/src/city/art/city_sprite_target.dart';

/// Fix B, loaders only: one time of day's set, decoded at the size the device draws. The real art is read through the
/// bundled assets (the loaders) and from the files on disk (the source widths the expected values come from).

const _assets = '../../assets/images/city';

Map<String, Object?> _json(String folder) =>
    jsonDecode(File('$_assets/$folder/manifest.json').readAsStringSync()) as Map<String, Object?>;

Map<String, Object?> _entries(String folder, String set) =>
    (_json(folder)['sets']! as Map<String, Object?>)[set]! as Map<String, Object?>;

/// The width of the source file on disk, read without decoding the pixels.
Future<int> _sourceWidth(String folder, String file) async {
  final buffer = await ui.ImmutableBuffer.fromUint8List(File('$_assets/$folder/$file').readAsBytesSync());
  final descriptor = await ui.ImageDescriptor.encoded(buffer);
  final width = descriptor.width;
  descriptor.dispose();
  buffer.dispose();
  return width;
}

/// A house manifest with 128 px fixture images, 4 districts x 4 houses in each set, tile width 384.
String _houseManifest() => jsonEncode({
  'version': 2,
  'tilePx': 384,
  'canvasPx': 640,
  'sets': {
    for (final set in ['day', 'night'])
      set: {
        for (final kind in ['cog', 'candy', 'pepper', 'lantern'])
          for (var i = 0; i < 4; i++)
            '${kind}_$i': {
              'file': '$set/${kind}_$i.webp',
              'anchorX': 64,
              'anchorY': 100,
              'offsetX': 256,
              'offsetY': 368,
            },
      },
  },
});

/// The fixture art: an opaque red box and a dark disc on a transparent 128 x 128 canvas, drawn at [scale].
void _art(Canvas canvas, double scale) {
  canvas
    ..scale(scale)
    ..drawRect(const Rect.fromLTWH(12, 24, 100, 76), Paint()..color = const Color(0xFFCC2200))
    ..drawCircle(const Offset(64, 40), 18, Paint()..color = const Color(0xFF111111));
}

Future<ui.Image> _fixture(int side, double scale) async {
  final recorder = ui.PictureRecorder();
  _art(Canvas(recorder), scale);
  final picture = recorder.endRecording();
  final image = await picture.toImage(side, side);
  picture.dispose();
  return image;
}

Future<ui.Image> _full(String file) => _fixture(128, 1);

Future<ui.Image> _scaled(String file, double scale) => _fixture((128 * scale).round(), scale);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('(a) one set only', () {
    test('fromManifest with daylight: true decodes no night file, and the night set is empty', () async {
      final asked = <String>[];
      final sprites = await CityHouseSprites.fromManifest(_houseManifest(), (file) {
        asked.add(file);
        return _full(file);
      }, daylight: true);
      addTearDown(sprites.dispose);
      expect(asked, hasLength(16));
      expect(asked.every((file) => file.startsWith('day/')), isTrue);
      expect(sprites.spriteFor('cog-hill', 0, daylight: true), isNotNull);
      expect(sprites.spriteFor('cog-hill', 0, daylight: false), isNull);
    });

    test('fromManifest with daylight: false decodes the night set only', () async {
      final asked = <String>[];
      final sprites = await CityHouseSprites.fromManifest(_houseManifest(), (file) {
        asked.add(file);
        return _full(file);
      }, daylight: false);
      addTearDown(sprites.dispose);
      expect(asked, hasLength(16));
      expect(asked.every((file) => file.startsWith('night/')), isTrue);
      expect(sprites.spriteFor('cog-hill', 0, daylight: true), isNull);
      expect(sprites.spriteFor('cog-hill', 0, daylight: false), isNotNull);
    });

    test('with no daylight given both sets load, as before', () async {
      final sprites = await CityHouseSprites.fromManifest(_houseManifest(), _full);
      addTearDown(sprites.dispose);
      expect(sprites.spriteFor('cog-hill', 0, daylight: true), isNotNull);
      expect(sprites.spriteFor('cog-hill', 0, daylight: false), isNotNull);
      expect(sprites.tilePx, 384);
    });

    test('the real loaders hold only the asked set', () async {
      final houses = await loadCityHouseSprites(daylight: true, targetTilePx: 128);
      final props = await loadCityPropSprites(daylight: true, targetTilePx: 128);
      final pawns = await loadCityPawnSprites(daylight: true, targetTilePx: 128);
      addTearDown(houses.dispose);
      addTearDown(props.dispose);
      addTearDown(pawns.dispose);
      for (final key in _entries('houses', 'night').keys) {
        expect(houses.spriteFor(key.split('_').first, int.parse(key.split('_').last), daylight: false), isNull);
      }
      expect(houses.spriteFor('cog-hill', 0, daylight: true), isNotNull);
      for (final key in _entries('props', 'night').keys) {
        expect(props.spriteFor(key, daylight: false), isNull, reason: 'prop night/$key');
      }
      expect(props.spriteFor('lamp', daylight: true), isNotNull);
      for (final key in _entries('pawns', 'night').keys) {
        expect(pawns.spriteFor(key, daylight: false), isNull, reason: 'pawn night/$key');
      }
      expect(pawns.spriteFor('shadow', daylight: true), isNotNull);
    });
  });

  group('(b) widths follow the scale', () {
    test('every house image is round(source width x s) wide, anchors and tile width scaled', () async {
      final sprites = await loadCityHouseSprites(daylight: false, targetTilePx: 128);
      addTearDown(sprites.dispose);
      const s = 128 / 384;
      expect(sprites.tilePx, 128);
      for (final entry in _entries('houses', 'night').entries) {
        final fields = entry.value! as Map<String, Object?>;
        final key = entry.key.split('_');
        final sprite = sprites.spriteFor(key.first, int.parse(key.last), daylight: false)!;
        final source = await _sourceWidth('houses', fields['file']! as String);
        expect(sprite.image.width, (source * s).round(), reason: entry.key);
        expect(sprite.image.width, lessThanOrEqualTo((source * s).ceil()), reason: entry.key);
        expect(sprite.anchor.dx, closeTo((fields['anchorX']! as int) * s, 1e-9), reason: entry.key);
        expect(sprite.anchor.dy, closeTo((fields['anchorY']! as int) * s, 1e-9), reason: entry.key);
      }
    });

    test('every prop image is round(source width x s) wide, and the tile and canvas widths are scaled', () async {
      final sprites = await loadCityPropSprites(daylight: false, targetTilePx: 128);
      addTearDown(sprites.dispose);
      const s = 128 / 384;
      expect(sprites.tilePx, 128);
      expect(sprites.canvasPx, (1280 * s).round());
      for (final entry in _entries('props', 'night').entries) {
        if (cityPropSkippedSprites.contains(entry.key)) continue;
        final fields = entry.value! as Map<String, Object?>;
        final sprite = sprites.spriteFor(entry.key, daylight: false)!;
        final source = await _sourceWidth('props', fields['file']! as String);
        expect(sprite.image.width, (source * s).round(), reason: entry.key);
        expect(sprite.anchor.dx, closeTo((fields['anchorX']! as num) * s, 1e-9), reason: entry.key);
        expect(sprite.anchor.dy, closeTo((fields['anchorY']! as num) * s, 1e-9), reason: entry.key);
      }
    });

    test('every pawn layer is round(source width x s) wide, and the rects, anchor and canvas are scaled', () async {
      final sprites = await loadCityPawnSprites(daylight: false, targetTilePx: 128);
      addTearDown(sprites.dispose);
      const s = 128 / 256;
      expect(sprites.tilePx, 128);
      expect(sprites.canvasPx, (384 * s).round());
      expect(sprites.anchor, const Offset(192 * s, 300 * s));
      for (final entry in _entries('pawns', 'night').entries) {
        final fields = entry.value! as Map<String, Object?>;
        final sprite = sprites.spriteFor(entry.key, daylight: false)!;
        final source = await _sourceWidth('pawns', fields['file']! as String);
        expect(sprite.image.width, (source * s).round(), reason: entry.key);
        expect(sprite.rect.left, closeTo((fields['x']! as num) * s, 1e-9), reason: entry.key);
        expect(sprite.rect.width, closeTo((fields['w']! as num) * s, 1e-9), reason: entry.key);
      }
    });

    test('a target at or above the manifest tile width changes nothing', () async {
      final sprites = await loadCityHouseSprites(daylight: true, targetTilePx: 512);
      addTearDown(sprites.dispose);
      expect(sprites.tilePx, 384);
      final fields = _entries('houses', 'day')['cog_0']! as Map<String, Object?>;
      expect(
        sprites.spriteFor('cog-hill', 0, daylight: true)!.image.width,
        await _sourceWidth('houses', fields['file']! as String),
      );
    });
  });

  test(
    '(c) the iPhone host target (956 x 440 logical, 3x = 2868 x 1320 px) holds the three groups under 8 MB',
    () async {
      const screen = ui.Size(956, 440);
      const dpr = 3.0;
      final houses = await loadCityHouseSprites(
        daylight: false,
        targetTilePx: citySpriteTargetPx(screen: screen, devicePixelRatio: dpr, manifestTilePx: 384),
      );
      final props = await loadCityPropSprites(
        daylight: false,
        targetTilePx: citySpriteTargetPx(screen: screen, devicePixelRatio: dpr, manifestTilePx: 384),
      );
      final pawns = await loadCityPawnSprites(
        daylight: false,
        targetTilePx: citySpriteTargetPx(screen: screen, devicePixelRatio: dpr, manifestTilePx: 256),
      );
      addTearDown(houses.dispose);
      addTearDown(props.dispose);
      addTearDown(pawns.dispose);
      final total = houses.decodedBytes + props.decodedBytes + pawns.decodedBytes;
      // ignore: avoid_print
      print(
        'bytes: houses ${houses.decodedBytes} props ${props.decodedBytes} pawns ${pawns.decodedBytes} total $total',
      );
      expect(total, lessThan(8 * 1000 * 1000));
    },
  );

  group('(f) a scaled decode draws the sprite where and as large as the full one', () {
    Future<({Uint8List alpha, int width})> render(CityHouseSprites sprites, CityStage stage, CityCell cell) async {
      final sprite = sprites.spriteFor('cog-hill', 0, daylight: true)!;
      final dest = sprites.destinationFor(sprite, stage, cell);
      final recorder = ui.PictureRecorder();
      Canvas(recorder).drawImageRect(
        sprite.image,
        Rect.fromLTWH(0, 0, sprite.image.width.toDouble(), sprite.image.height.toDouble()),
        dest,
        Paint()..filterQuality = FilterQuality.medium,
      );
      final picture = recorder.endRecording();
      final image = await picture.toImage(1920, 1080);
      picture.dispose();
      final data = (await image.toByteData())!;
      image.dispose();
      final rgba = data.buffer.asUint8List();
      return (alpha: Uint8List.fromList([for (var i = 3; i < rgba.length; i += 4) rgba[i]]), width: 1920);
    }

    ({int left, int top, int right, int bottom, double cx, double cy, int count}) measure(
      ({Uint8List alpha, int width}) img,
    ) {
      var left = 1 << 30, top = 1 << 30, right = -1, bottom = -1, count = 0;
      var sx = 0.0, sy = 0.0;
      for (var i = 0; i < img.alpha.length; i++) {
        if (img.alpha[i] < 128) continue;
        final x = i % img.width, y = i ~/ img.width;
        if (x < left) left = x;
        if (x > right) right = x;
        if (y < top) top = y;
        if (y > bottom) bottom = y;
        sx += x;
        sy += y;
        count++;
      }
      return (left: left, top: top, right: right, bottom: bottom, cx: sx / count, cy: sy / count, count: count);
    }

    test('the drawn box, its middle and its area match within a pixel (the full image is the reference)', () async {
      final stage = CityStage.fit(const ui.Size(cityStageWidth, cityStageHeight));
      const cell = (gx: 3, gy: 4);
      final full = await CityHouseSprites.fromManifest(_houseManifest(), _full, daylight: true);
      final small = await CityHouseSprites.fromManifest(
        _houseManifest(),
        _full,
        daylight: true,
        targetTilePx: 128,
        decodeScaled: _scaled,
      );
      addTearDown(full.dispose);
      addTearDown(small.dispose);
      expect(small.spriteFor('cog-hill', 0, daylight: true)!.image.width, 43, reason: 'round(128 x 128 / 384)');
      expect(small.tilePx, 128);

      final a = measure(await render(full, stage, cell));
      final b = measure(await render(small, stage, cell));
      expect(a.count, greaterThan(800), reason: 'the reference draws the 100 x 76 box at 0.337 (about 860 px)');
      expect((b.left - a.left).abs(), lessThanOrEqualTo(1), reason: 'left');
      expect((b.right - a.right).abs(), lessThanOrEqualTo(1), reason: 'right');
      expect((b.top - a.top).abs(), lessThanOrEqualTo(1), reason: 'top');
      expect((b.bottom - a.bottom).abs(), lessThanOrEqualTo(1), reason: 'bottom');
      // The middle of the drawn pixels moves by less than half a pixel; the area differs by under 3 percent (a 43 px
      // image stands for 42.67, and the edge is resampled).
      expect((b.cx - a.cx).abs(), lessThan(0.5), reason: 'centre x');
      expect((b.cy - a.cy).abs(), lessThan(0.5), reason: 'centre y');
      expect((b.count - a.count).abs() / a.count, lessThan(0.03), reason: 'area');
    });
  });
}
