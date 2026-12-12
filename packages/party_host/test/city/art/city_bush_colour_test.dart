import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/src/city/art/city_grid.dart' show cityStageHeight, cityStageWidth;
import 'package:party_host/src/city/art/city_layout.dart';
import 'package:party_host/src/city/art/city_life_painter.dart';

import 'city_look_support.dart';

/// Map redesign 3c-1: the bushes are green, with berries. The life layer is painted alone on a transparent canvas at
/// t = 0 over the dense 8-player board, so every pixel that is not clear is a plant or a critter; the bush colours
/// are read from that frame.
///
/// The expected colours are the spec's, written out here (art-research.md, lines 70 to 86): bush body #52C94A by day
/// and #14695A at night; berries #FF8FB8 by day and #FFB3D9 at night.

const _bodyDay = (0x52, 0xC9, 0x4A);
const _bodyNight = (0x14, 0x69, 0x5A);
const _berryDay = (0xFF, 0x8F, 0xB8);
const _berryNight = (0xFF, 0xB3, 0xD9);

/// How far each channel may differ from the spec colour (anti-aliasing and the blend of a soft halo at the edges).
const _tolerance = 12;

/// Presence floors, not sizes: eighteen bushes of 48 by 33 px and three berries of about 6 px across on each.
const _minBodyPixels = 200;
const _minBerryPixels = 20;

/// The design stage: one design unit is one px, so the bushes and berries are measured at a readable size.
const _stage = ui.Size(cityStageWidth, cityStageHeight);

Future<LookImage> _lifeLayer(WidgetTester tester, {required bool daylight}) async {
  final snapshot = denseLookSnapshot();
  final layout = CityLayout.compute(size: _stage, board: snapshot.board, rules: snapshot.rules);
  final painter = CityLifePainter(layout: layout, daylight: daylight);
  final image = await tester.runAsync(() async {
    final recorder = ui.PictureRecorder();
    final canvas = ui.Canvas(recorder, ui.Offset.zero & _stage);
    painter.paint(canvas, _stage);
    final picture = recorder.endRecording();
    final out = await picture.toImage(_stage.width.round(), _stage.height.round());
    final data = (await out.toByteData())!;
    return LookImage(Uint8List.fromList(data.buffer.asUint8List()), out.width, out.height);
  });
  return image!;
}

/// How many opaque pixels are within [_tolerance] of the colour (r, g, b) on every channel.
int _countNear(LookImage img, (int, int, int) c) {
  var n = 0;
  for (var i = 0; i < img.rgba.length; i += 4) {
    if (img.rgba[i + 3] == 255 &&
        (img.rgba[i] - c.$1).abs() <= _tolerance &&
        (img.rgba[i + 1] - c.$2).abs() <= _tolerance &&
        (img.rgba[i + 2] - c.$3).abs() <= _tolerance) {
      n++;
    }
  }
  return n;
}

void main() {
  for (final daylight in [true, false]) {
    final when = daylight ? 'day' : 'night';
    final body = daylight ? _bodyDay : _bodyNight;
    final berry = daylight ? _berryDay : _berryNight;

    testWidgets('bushes ($when): the body is the spec green', (tester) async {
      final img = await _lifeLayer(tester, daylight: daylight);
      expect(
        _countNear(img, body),
        greaterThanOrEqualTo(_minBodyPixels),
        reason: 'pixels near the $when body colour ${body.$1},${body.$2},${body.$3}',
      );
    });

    testWidgets('bushes ($when): berries are in the spec berry colour', (tester) async {
      final img = await _lifeLayer(tester, daylight: daylight);
      expect(
        _countNear(img, berry),
        greaterThanOrEqualTo(_minBerryPixels),
        reason: 'pixels near the $when berry colour ${berry.$1},${berry.$2},${berry.$3}',
      );
    });
  }
}
