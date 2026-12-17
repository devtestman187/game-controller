import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/src/city/art/city_sprite_target.dart';

/// The decode size: the bucket function and the per-device target. Expected values are worked by hand from the spec
/// (cover tile width = 129.5 x max(w / 1920, h / 1080) logical px; title/lobby zoom 1.2 of the fit; map screen tile width
/// 80 logical px; buckets 128, 192, 256, 384, 512, capped at the manifest's tile width).

void main() {
  group('citySpriteBucket', () {
    test('the buckets are the five sizes of the plan', () {
      expect(citySpriteBuckets, [128, 192, 256, 384, 512]);
    });

    test('rounds up to the next bucket, and an exact fit stays', () {
      expect(citySpriteBucket(1, 512), 128);
      expect(citySpriteBucket(128, 512), 128);
      expect(citySpriteBucket(128.1, 512), 192);
      expect(citySpriteBucket(192, 512), 192);
      expect(citySpriteBucket(240, 512), 256);
      expect(citySpriteBucket(256.5, 512), 384);
      expect(citySpriteBucket(384, 512), 384);
      expect(citySpriteBucket(385, 512), 512);
    });

    test('never goes above the manifest tile width', () {
      expect(citySpriteBucket(600, 512), 512);
      expect(citySpriteBucket(400, 384), 384);
      expect(citySpriteBucket(200, 256), 256);
      expect(citySpriteBucket(300, 256), 256);
      expect(citySpriteBucket(129, 128), 128);
    });
  });

  group('citySpriteTargetPx', () {
    // 1920 x 1080 at 1x: fit tile 129.5, x1.2 = 155.4 physical; map screen 80. The cover zoom is larger: bucket 192.
    test('the title zoom wins when it is larger than the map screen', () {
      expect(citySpriteTargetPx(screen: const ui.Size(1920, 1080), devicePixelRatio: 1, manifestTilePx: 384), 192);
    });

    // iPhone host, 956 x 440 logical at 3x (2868 x 1320 physical): fit tile 129.5 x 0.40741 = 52.76 logical = 158.3
    // physical; x1.2 = 190; the map screen 80 x 3 = 240 is larger: bucket 256.
    test('the map screen wins on the iPhone host and the target is 256', () {
      expect(citySpriteTargetPx(screen: const ui.Size(956, 440), devicePixelRatio: 3, manifestTilePx: 384), 256);
    });

    // 1280 x 800 at 2x: fit unit 0.6667, tile 86.3 logical = 172.7 physical, x1.2 = 207 (bucket 256); map 160 -> 256.
    test('a tablet at 2x gets 256', () {
      expect(citySpriteTargetPx(screen: const ui.Size(1280, 800), devicePixelRatio: 2, manifestTilePx: 384), 256);
    });

    // 2560 x 1600 at 2x: fit unit 1.3333, tile 172.7 logical = 345.3 physical, x1.2 = 414.4: bucket 512, capped to 384.
    test('a big screen is capped at the manifest tile width', () {
      expect(citySpriteTargetPx(screen: const ui.Size(2560, 1600), devicePixelRatio: 2, manifestTilePx: 384), 384);
      expect(citySpriteTargetPx(screen: const ui.Size(2560, 1600), devicePixelRatio: 2, manifestTilePx: 512), 512);
    });

    test('a manifest smaller than the need caps the pawns at 256', () {
      expect(citySpriteTargetPx(screen: const ui.Size(956, 440), devicePixelRatio: 3, manifestTilePx: 256), 256);
      expect(citySpriteTargetPx(screen: const ui.Size(956, 440), devicePixelRatio: 3, manifestTilePx: 128), 128);
    });

    test('the target holds at least the tile width of the largest zoom, or the whole source', () {
      for (final (size, dpr) in [
        (const ui.Size(956, 440), 3.0),
        (const ui.Size(1920, 1080), 1.0),
        (const ui.Size(1280, 800), 2.0),
        (const ui.Size(1024, 768), 2.0),
        (const ui.Size(1000, 1000), 2.0),
        (const ui.Size(800, 360), 2.625),
        (const ui.Size(2560, 1600), 2.0),
      ]) {
        // The title map and the night lobby draw the stage at the cover fit: the larger of the two ratios.
        final unit = size.width / 1920 > size.height / 1080 ? size.width / 1920 : size.height / 1080;
        final cover = 129.5 * unit * dpr * 1.2;
        final map = 80 * dpr;
        final largest = cover > map ? cover : map;
        final target = citySpriteTargetPx(screen: size, devicePixelRatio: dpr, manifestTilePx: 384);
        expect(target, anyOf(greaterThanOrEqualTo(largest), 384), reason: '$size at $dpr');
        expect(citySpriteBuckets, contains(target));
      }
    });

    // A square screen: the cover fit is 0.9259 (1000 / 1080), tile 129.5 x 0.9259 x 2 x 1.2 = 287.8 physical: bucket 384.
    test('a square screen is sized by the cover fit, not the contain fit', () {
      expect(citySpriteTargetPx(screen: const ui.Size(1000, 1000), devicePixelRatio: 2, manifestTilePx: 512), 384);
    });
  });

  group('citySpritePawnTargetPx', () {
    // The pawn's head diameter in physical px, from the cover fit (title zoom 1.2) and the map screen's 80 px tile:
    // head 30 units in radius; at least 24 logical px. The source holds 126 head px per manifest tile.
    for (final (size, dpr) in [
      (const ui.Size(956, 440), 3.0),
      (const ui.Size(1280, 800), 2.0),
      (const ui.Size(1024, 768), 2.0),
    ]) {
      test('the head is covered on $size at $dpr', () {
        final unit = size.width / 1920 > size.height / 1080 ? size.width / 1920 : size.height / 1080;
        final title = 60 * unit * 1.2 < 24 ? 24 : 60 * unit * 1.2;
        final mapScreen = 60 * 80 / 129.5 < 24 ? 24 : 60 * 80 / 129.5;
        final headPhysical = (title > mapScreen ? title : mapScreen) * dpr;
        final target = citySpritePawnTargetPx(screen: size, devicePixelRatio: dpr, manifestTilePx: 512);
        expect(target * 126 / 512, greaterThanOrEqualTo(headPhysical), reason: '$size at $dpr');
      });
    }

    // 1024 x 768 at 2x: cover fit 0.7111, head 60 x 0.7111 x 1.2 = 51.2 logical = 102.4 physical; x 512 / 126 = 416: 512.
    test('a 1024 x 768 tablet gets the 512 pawn bucket', () {
      expect(citySpritePawnTargetPx(screen: const ui.Size(1024, 768), devicePixelRatio: 2, manifestTilePx: 512), 512);
    });
  });
}
