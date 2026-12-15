import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/src/city/art/city_prop_sprites.dart';

/// The prop art folder in the game_assets package, read from party_host's test directory.
const _manifestPath = '../../assets/images/city/props/manifest.json';

Future<ui.Image> _tiny() async {
  final recorder = ui.PictureRecorder();
  ui.Canvas(recorder).drawRect(const ui.Rect.fromLTWH(0, 0, 4, 4), ui.Paint());
  final picture = recorder.endRecording();
  final image = await picture.toImage(4, 4);
  picture.dispose();
  return image;
}

Future<ui.Image> _sized(int width, int height) async {
  final recorder = ui.PictureRecorder();
  ui.Canvas(recorder).drawRect(ui.Rect.fromLTWH(0, 0, width.toDouble(), height.toDouble()), ui.Paint());
  final picture = recorder.endRecording();
  final image = await picture.toImage(width, height);
  picture.dispose();
  return image;
}

Future<CityPropSprites> _parsed(List<String> decoded) async {
  final image = await _tiny();
  addTearDown(image.dispose);
  return CityPropSprites.fromManifest(File(_manifestPath).readAsStringSync(), (file) async {
    decoded.add(file);
    return image;
  });
}

CityPropPlacement _placement(CityPropSprites sprites, String key) =>
    sprites.placements.singleWhere((placement) => placement.key == key);

void main() {
  test('the manifest parses: sizes, 105 placements, 24 day and 25 night sprites', () async {
    final decoded = <String>[];
    final sprites = await _parsed(decoded);
    expect(sprites.tilePx, 384);
    expect(sprites.canvasPx, 1280);
    expect(sprites.placements, hasLength(105));
    expect(decoded, hasLength(49));
    expect(decoded, contains('night/moon.webp'));
    expect(sprites.spriteFor('lamp', daylight: true), isNotNull);
    expect(sprites.spriteFor('moon', daylight: false), isNotNull);
    expect(sprites.spriteFor('moon', daylight: true), isNull, reason: 'the moon is night only');
    expect(sprites.spriteFor('nothing', daylight: true), isNull);
  });

  test('a lamp: anchors per set and the plain placement fields', () async {
    final sprites = await _parsed([]);
    expect(sprites.spriteFor('lamp', daylight: true)!.anchor, const ui.Offset(79, 144));
    expect(sprites.spriteFor('lamp', daylight: false)!.anchor, const ui.Offset(63, 171));
    final lamp = _placement(sprites, 'lamp_0');
    expect(lamp.sprite, 'lamp');
    expect(lamp.gx, 8.8);
    expect(lamp.gy, 2.5);
    expect(lamp.z, 0.0);
    expect(lamp.layer, isNull);
    expect(lamp.space, isNull);
    expect(lamp.nightOnly, isFalse);
    expect(lamp.glow, isNull);
  });

  test('a post stands raised on the plaza', () async {
    final post = _placement(await _parsed([]), 'post_0');
    expect(post.sprite, 'post');
    expect(post.gx, 5.17);
    expect(post.gy, 5.17);
    expect(post.z, 0.1);
  });

  test('the moon is night only, in the sky, and carries a glow', () async {
    final moon = _placement(await _parsed([]), 'moon_0');
    expect(moon.sprite, 'moon');
    expect(moon.nightOnly, isTrue);
    expect(moon.layer, 'sky');
    expect(moon.space, 'screen');
    expect(moon.dx, -2149.8);
    expect(moon.dy, 165.7);
    expect(moon.scale, 1.0);
    final glow = moon.glow!;
    expect(glow.color, const [150, 172, 255]);
    expect(glow.alpha, 0.55);
    expect(glow.power, 1.5);
    expect(glow.diameterPx, 1412.0);
  });

  test('a cloud is a screen-space sky placement with its own scale', () async {
    final cloud = _placement(await _parsed([]), 'cloud_1');
    expect(cloud.layer, 'sky');
    expect(cloud.space, 'screen');
    expect(cloud.dx, 1364.0);
    expect(cloud.dy, 106.4);
    expect(cloud.scale, 0.72);
    expect(cloud.nightOnly, isFalse);
    expect(cloud.glow, isNull);
  });

  test('a ground placement keeps its layer', () async {
    final bed = _placement(await _parsed([]), 'bed_0');
    expect(bed.layer, 'ground');
    expect(bed.space, isNull);
  });

  test('dispose frees each shared image once, and a failed decode frees what was decoded', () async {
    final first = await _tiny();
    final images = <ui.Image>[];
    final sprites = await CityPropSprites.fromManifest(File(_manifestPath).readAsStringSync(), (file) async {
      final image = await _tiny();
      images.add(image);
      return image;
    });
    expect(images.map((image) => image.debugDisposed), everyElement(isFalse));
    sprites.dispose();
    expect(images.map((image) => image.debugDisposed), everyElement(isTrue));
    first.dispose();

    final partial = <ui.Image>[];
    var calls = 0;
    await expectLater(
      CityPropSprites.fromManifest(File(_manifestPath).readAsStringSync(), (file) async {
        if (++calls == 5) throw const FormatException('decode failed');
        final image = await _tiny();
        partial.add(image);
        return image;
      }),
      throwsFormatException,
    );
    expect(partial, hasLength(4));
    expect(partial.map((image) => image.debugDisposed), everyElement(isTrue));
  });

  test('decodedBytes sums width x height x 4 over the day and night images', () async {
    final day = await _sized(4, 4);
    final night = await _sized(3, 5);
    addTearDown(day.dispose);
    addTearDown(night.dispose);
    final sprites = CityPropSprites(
      day: {'lamp': (image: day, anchor: const ui.Offset(1, 1))},
      night: {'moon': (image: night, anchor: const ui.Offset(1, 1))},
      placements: const [],
    );
    // 4 x 4 x 4 = 64 bytes for the day lamp, 3 x 5 x 4 = 60 bytes for the night moon.
    expect(sprites.decodedBytes, 124);
  });
}
