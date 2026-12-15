import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/src/city/art/city_grid.dart';
import 'package:party_host/src/city/art/city_house_sprites.dart';
import 'package:party_host/src/city/art/city_layout.dart';
import 'package:party_host/src/city/art/city_painter.dart';
import 'package:party_host/src/city/city_demo_snapshot.dart';
import 'package:toy_look/toy_look.dart';

/// Blender spike: houses drawn from pre-rendered images. Placeholder sprites are today's painter recorded at
/// [_tilePx]; with them on, the day map must stay close to the sprites-off map. Set BLENDER_SPIKE_SPRITES to a folder
/// of real PNGs plus manifest.json to judge the look by eye (the difference check is then skipped).

const _size = Size(1920, 1080);
const _renderDirVariable = 'BLENDER_SPIKE_DIR';
const _spritesVariable = 'BLENDER_SPIKE_SPRITES';
const _timingRuns = 5;

/// The largest allowed mean absolute difference per colour channel, as a share of 255, between sprites off and the
/// placeholder sprites on. Written before the first run: the same houses, only resampled, may differ by under 1%.
const _maxMeanDiff = 0.01;

ToyLook _look() => ToyLook.build(palette: ToyPalette.sunny, tv: false);

CityPainter _painter(CityHouseSprites? sprites) {
  final snapshot = cityDemoSnapshot();
  final cache = CityStaticCache();
  addTearDown(cache.dispose);
  return CityPainter(
    layout: CityLayout.compute(size: _size, board: snapshot.board, rules: snapshot.rules),
    board: snapshot.board,
    look: _look(),
    cache: cache,
    daylight: true,
    houseSprites: sprites,
  );
}

Future<ui.Image> _build(CityPainter painter) async {
  final recorder = ui.PictureRecorder();
  painter.paintStatic(Canvas(recorder));
  final picture = recorder.endRecording();
  final image = await picture.toImage(_size.width.round(), _size.height.round());
  picture.dispose();
  return image;
}

Future<int> _medianMs(CityHouseSprites? sprites) async {
  final times = <int>[];
  for (var i = 0; i < _timingRuns; i++) {
    final painter = _painter(sprites);
    final watch = Stopwatch()..start();
    final image = await _build(painter);
    watch.stop();
    image.dispose();
    times.add(watch.elapsedMilliseconds);
  }
  times.sort();
  return times[_timingRuns ~/ 2];
}

Future<Uint8List> _rgba(ui.Image image) async => (await image.toByteData())!.buffer.asUint8List();

Future<Uint8List> _png(ui.Image image) async =>
    (await image.toByteData(format: ui.ImageByteFormat.png))!.buffer.asUint8List();

Future<CityHouseSprites> _realSprites(String folder) async {
  final manifest = await File('$folder/manifest.json').readAsString();
  return CityHouseSprites.fromManifest(manifest, (key) async {
    final codec = await ui.instantiateImageCodec(await File('$folder/$key.png').readAsBytes());
    return (await codec.getNextFrame()).image;
  });
}

void main() {
  test('manifest anchors and the tile scale put a sprite on the projected cell centre', () async {
    final recorder = ui.PictureRecorder();
    Canvas(recorder).drawRect(const Rect.fromLTWH(0, 0, 4, 4), Paint());
    final tiny = await recorder.endRecording().toImage(4, 4);
    final sprites = await CityHouseSprites.fromManifest(
      jsonEncode({
        'tilePx': 512,
        'sprites': {
          for (final d in ['cog', 'candy', 'pepper', 'lantern'])
            for (var h = 0; h < 4; h++) '${d}_$h': {'anchorX': 2.0, 'anchorY': 3.0},
        },
      }),
      (key) async => tiny,
    );
    final stage = CityStage.fit(_size);
    final sprite = sprites.spriteFor('cog-hill', 1)!;
    expect(sprite.anchor, const Offset(2, 3));
    // Literal: the stage unit for 1920x1080 is 1.0, so a tile is 129.5 px and the scale is 129.5 / 512.
    expect(stage.unit, closeTo(1.0, 1e-9));
    final rect = sprites.destinationFor(sprite, stage, (gx: 0, gy: 0));
    final centre = stage.project(0.5, 0.5);
    expect(rect.left, closeTo(centre.dx - 2 * 129.5 / 512, 1e-9));
    expect(rect.top, closeTo(centre.dy - 3 * 129.5 / 512, 1e-9));
    expect(rect.width, closeTo(4 * 129.5 / 512, 1e-9));
    expect(sprites.spriteFor('no-such-district', 0), isNull);
    expect(sprites.spriteFor('cog-hill', 4), isNull);
  });

  test('day map with house sprites matches the painter, and the cost is measured', () async {
    final realFolder = Platform.environment[_spritesVariable];
    final sprites = await (realFolder != null ? _realSprites(realFolder) : CityHouseSprites.placeholders(_look()));

    final off = await _build(_painter(null));
    final on = await _build(_painter(sprites));
    final offPixels = await _rgba(off);
    final onPixels = await _rgba(on);
    var total = 0;
    for (var i = 0; i < offPixels.length; i++) {
      total += (offPixels[i] - onPixels[i]).abs();
    }
    final meanDiff = total / offPixels.length / 255;

    final dir = Directory(Platform.environment[_renderDirVariable] ?? '${Directory.systemTemp.path}/blender-spike');
    try {
      dir.createSync(recursive: true);
      final offPng = await _png(off);
      final onPng = await _png(on);
      File('${dir.path}/houses-off.png').writeAsBytesSync(offPng);
      File('${dir.path}/houses-on.png').writeAsBytesSync(onPng);
      final recorder = ui.PictureRecorder();
      final canvas = Canvas(recorder);
      canvas.drawImage(off, Offset.zero, Paint());
      canvas.drawImage(on, Offset(_size.width, 0), Paint());
      final both = await recorder.endRecording().toImage(_size.width.round() * 2, _size.height.round());
      File('${dir.path}/houses-side-by-side.png').writeAsBytesSync(await _png(both));
    } on FileSystemException {
      // The folder is a convenience; the numbers below still count.
    }

    final offMs = await _medianMs(null);
    final onMs = await _medianMs(sprites);
    // ignore: avoid_print
    print('SPIKE off_ms=$offMs on_ms=$onMs sprite_bytes=${sprites.decodedBytes} mean_diff=${meanDiff.toStringAsFixed(5)}');

    expect(sprites.decodedBytes, greaterThan(0));
    if (realFolder == null) {
      expect(meanDiff, greaterThan(0), reason: 'the sprites were not drawn at all');
      expect(meanDiff, lessThan(_maxMeanDiff));
    }
  });

  test('night ignores sprites', () async {
    final sprites = await CityHouseSprites.placeholders(_look());
    final snapshot = cityDemoSnapshot();
    final layout = CityLayout.compute(size: _size, board: snapshot.board, rules: snapshot.rules);
    Future<Uint8List> night(CityHouseSprites? s) async {
      final cache = CityStaticCache();
      addTearDown(cache.dispose);
      final painter = CityPainter(
        layout: layout,
        board: snapshot.board,
        look: _look(),
        cache: cache,
        houseSprites: s,
      );
      return _rgba(await _build(painter));
    }

    expect(await night(sprites), orderedEquals(await night(null)));
  });
}
