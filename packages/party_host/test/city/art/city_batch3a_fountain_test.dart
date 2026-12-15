import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/src/city/art/city_grid.dart';
import 'package:party_host/src/city/art/city_tiles.dart';
import 'package:toy_look/toy_look.dart';

/// Batch 3A: the code fountain is drawn on the Plaza by default, and not when the New look's props take its place.

const _size = Size(1920, 1080);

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

void main() {
  test('the code fountain is drawn on the Plaza by default, and not with fountain: false', () async {
    final look = ToyLook.build(palette: ToyPalette.sunny, tv: false);
    final stage = CityStage.fit(_size);
    final centre = stage.centreOf(cityPlazaFountainCell);
    final drawn = await _render((c) => paintCityPlaza(c, stage, look, newLook: true));
    final off = await _render((c) => paintCityPlaza(c, stage, look, newLook: true, fountain: false));
    expect(_at(off, centre), isNot(equals(_at(drawn, centre))));
  });
}
