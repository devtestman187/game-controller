import 'dart:convert';
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rally_game/rally_game.dart';

/// The Rally art manifest (version 2, like the City props manifest): parse rules and the freeing of a half-loaded set.
/// The images are tiny ones made in code; no asset is read.

/// Where the anchor sits on the source canvas of every entry in these fixtures: anchor plus offset.
const _canvas = (x: 20, y: 30);

Map<String, Object?> _entry(String file, {Object anchorX = 4, Object anchorY = 6, Object? offsetX, Object? offsetY}) =>
    {
      'file': file,
      'anchorX': anchorX,
      'anchorY': anchorY,
      'offsetX': offsetX ?? (_canvas.x - (anchorX as num)),
      'offsetY': offsetY ?? (_canvas.y - (anchorY as num)),
    };

String _manifest({Object? version = 2, Map<String, Object?>? day, Map<String, Object?>? night, Object tilePx = 384}) =>
    jsonEncode({
      'version': version,
      'tilePx': tilePx,
      'sets': {
        'day': day ?? {'lamp': _entry('day/lamp.png'), 'fox': _entry('day/fox.png')},
        'night': night ?? {'lamp': _entry('night/lamp.png'), 'fox': _entry('night/fox.png')},
      },
    });

/// Makes a 2x2 image. Real time is needed for the raster.
Future<ui.Image> _makeImage(WidgetTester tester) async {
  final image = await tester.runAsync(() async {
    final recorder = ui.PictureRecorder();
    ui.Canvas(recorder).drawRect(const ui.Rect.fromLTWH(0, 0, 2, 2), ui.Paint()..color = const Color(0xFFFF0000));
    final picture = recorder.endRecording();
    final made = await picture.toImage(2, 2);
    picture.dispose();
    return made;
  });
  return image!;
}

/// A decoder that hands out a fresh image per call, remembers them, and throws on call number [failOn] (1-based).
class _Decoder {
  _Decoder(this.tester, {this.failOn});

  final WidgetTester tester;
  final int? failOn;
  final made = <ui.Image>[];
  final files = <String>[];

  Future<ui.Image> call(String file) async {
    files.add(file);
    if (files.length == failOn) throw StateError('decode failed: $file');
    final image = await _makeImage(tester);
    made.add(image);
    return image;
  }
}

void main() {
  testWidgets('a valid version 2 manifest loads: sprites by key, day and night, anchor as given', (tester) async {
    final decoder = _Decoder(tester);
    final set = await RallySpriteSet.fromManifest(_manifest(), decoder.call);
    expect(decoder.files, ['day/lamp.png', 'day/fox.png', 'night/lamp.png', 'night/fox.png']);
    expect(set.tilePx, 384);
    expect(set.spriteFor('lamp', daylight: true)!.anchor, const ui.Offset(4, 6));
    expect(set.spriteFor('fox', daylight: false)!.anchor, const ui.Offset(4, 6));
    expect(set.spriteFor('lamp', daylight: true)!.image, same(decoder.made[0]));
    expect(set.spriteFor('lamp', daylight: false)!.image, same(decoder.made[2]));
    expect(set.spriteFor('nope', daylight: true), isNull);
    set.dispose();
    for (final image in decoder.made) {
      expect(image.debugDisposed, isTrue);
    }
  });

  testWidgets('version 1 is refused and nothing is decoded', (tester) async {
    final decoder = _Decoder(tester);
    await expectLater(RallySpriteSet.fromManifest(_manifest(version: 1), decoder.call), throwsFormatException);
    expect(decoder.files, isEmpty);
  });

  testWidgets('a missing version is refused', (tester) async {
    final decoder = _Decoder(tester);
    await expectLater(RallySpriteSet.fromManifest(_manifest(version: null), decoder.call), throwsFormatException);
  });

  testWidgets('a fractional anchor is refused', (tester) async {
    final decoder = _Decoder(tester);
    final bad = _manifest(
      day: {'lamp': _entry('day/lamp.png', anchorX: 4.5, offsetX: 15.5)},
      night: {'lamp': _entry('night/lamp.png')},
    );
    await expectLater(RallySpriteSet.fromManifest(bad, decoder.call), throwsFormatException);
  });

  testWidgets('a whole number written with a fraction (4.0) is refused', (tester) async {
    final decoder = _Decoder(tester);
    final bad = _manifest(
      day: {'lamp': _entry('day/lamp.png', offsetY: 24.0)},
      night: {'lamp': _entry('night/lamp.png')},
    );
    await expectLater(RallySpriteSet.fromManifest(bad, decoder.call), throwsFormatException);
  });

  testWidgets('a missing offset is refused', (tester) async {
    final decoder = _Decoder(tester);
    final day = <String, Object?>{
      'lamp': {'file': 'day/lamp.png', 'anchorX': 4, 'anchorY': 6},
    };
    await expectLater(RallySpriteSet.fromManifest(_manifest(day: day, night: {}), decoder.call), throwsFormatException);
  });

  testWidgets('an entry whose anchor plus offset differs from the others is refused', (tester) async {
    final decoder = _Decoder(tester);
    final bad = _manifest(
      day: {'lamp': _entry('day/lamp.png'), 'fox': _entry('day/fox.png', offsetX: 17)},
      night: {'lamp': _entry('night/lamp.png')},
    );
    await expectLater(RallySpriteSet.fromManifest(bad, decoder.call), throwsFormatException);
  });

  testWidgets('a mismatch in the night set is refused too', (tester) async {
    final decoder = _Decoder(tester);
    final bad = _manifest(night: {'lamp': _entry('night/lamp.png', offsetY: 25)});
    await expectLater(RallySpriteSet.fromManifest(bad, decoder.call), throwsFormatException);
  });

  testWidgets('a decode that fails frees every image decoded before it', (tester) async {
    final decoder = _Decoder(tester, failOn: 4);
    await expectLater(RallySpriteSet.fromManifest(_manifest(), decoder.call), throwsStateError);
    expect(decoder.made, hasLength(3));
    for (final image in decoder.made) {
      expect(image.debugDisposed, isTrue, reason: 'a half-loaded set is not kept');
    }
  });

  testWidgets('a mismatch found after images were decoded frees them', (tester) async {
    final decoder = _Decoder(tester);
    final bad = _manifest(
      day: {'lamp': _entry('day/lamp.png')},
      night: {'lamp': _entry('night/lamp.png', offsetX: 99)},
    );
    await expectLater(RallySpriteSet.fromManifest(bad, decoder.call), throwsFormatException);
    expect(decoder.made, isNotEmpty, reason: 'the day image was decoded before the night entry failed');
    for (final image in decoder.made) {
      expect(image.debugDisposed, isTrue);
    }
  });

  testWidgets('only: keys left out are not decoded', (tester) async {
    final decoder = _Decoder(tester);
    final set = await RallySpriteSet.fromManifest(_manifest(), decoder.call, only: {'fox'});
    expect(decoder.files, ['day/fox.png', 'night/fox.png']);
    expect(set.spriteFor('lamp', daylight: true), isNull);
    expect(set.spriteFor('fox', daylight: true), isNotNull);
    set.dispose();
  });

  testWidgets('the dispose of a set frees an image shared by two entries once, without throwing', (tester) async {
    final shared = await _makeImage(tester);
    final set = await RallySpriteSet.fromManifest(_manifest(), (file) async => shared);
    set.dispose();
    expect(shared.debugDisposed, isTrue);
  });

  testWidgets('RallyArt.fromManifests: scenery only, cars and items are null', (tester) async {
    final decoder = _Decoder(tester);
    final art = await RallyArt.fromManifests(scenery: _manifest(), decode: decoder.call);
    expect(art.cars, isNull);
    expect(art.items, isNull);
    expect(art.scenery.spriteFor('lamp', daylight: true), isNotNull);
    art.dispose();
    for (final image in decoder.made) {
      expect(image.debugDisposed, isTrue, reason: 'the art frees its own handles');
    }
  });

  testWidgets('RallyArt.fromManifests: optional cars and items groups are loaded when given', (tester) async {
    final decoder = _Decoder(tester);
    final cars = _manifest(day: {'body_0': _entry('cars/day/b0.png')}, night: {'body_0': _entry('cars/night/b0.png')});
    final items = _manifest(
      day: {'bolt': _entry('items/day/bolt.png')},
      night: {'bolt': _entry('items/night/bolt.png')},
    );
    final art = await RallyArt.fromManifests(scenery: _manifest(), cars: cars, items: items, decode: decoder.call);
    expect(art.cars!.spriteFor('body_0', daylight: false), isNotNull);
    expect(art.items!.spriteFor('bolt', daylight: true), isNotNull);
    expect(decoder.made, hasLength(8));
    art.dispose();
    for (final image in decoder.made) {
      expect(image.debugDisposed, isTrue);
    }
  });

  testWidgets('a cars manifest that fails frees the scenery images already loaded', (tester) async {
    final decoder = _Decoder(tester);
    final cars = _manifest(version: 1);
    await expectLater(
      RallyArt.fromManifests(scenery: _manifest(), cars: cars, decode: decoder.call),
      throwsFormatException,
    );
    expect(decoder.made, hasLength(4));
    for (final image in decoder.made) {
      expect(image.debugDisposed, isTrue, reason: 'half a RallyArt is not kept');
    }
  });

  testWidgets('an items decode that throws frees the scenery and the cars', (tester) async {
    final decoder = _Decoder(tester, failOn: 7);
    final cars = _manifest(day: {'body_0': _entry('cars/day/b0.png')}, night: {'body_0': _entry('cars/night/b0.png')});
    final items = _manifest(
      day: {'bolt': _entry('items/day/bolt.png')},
      night: {'bolt': _entry('items/night/bolt.png')},
    );
    await expectLater(
      RallyArt.fromManifests(scenery: _manifest(), cars: cars, items: items, decode: decoder.call),
      throwsStateError,
    );
    expect(decoder.made, hasLength(6));
    for (final image in decoder.made) {
      expect(image.debugDisposed, isTrue);
    }
  });
}
