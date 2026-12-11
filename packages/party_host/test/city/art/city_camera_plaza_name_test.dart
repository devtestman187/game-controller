import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/src/city/art/city_grid.dart';
import 'package:party_host/src/city/art/city_layout.dart';
import 'package:party_host/src/city/art/city_marks.dart';
import 'package:party_host/src/city/art/city_overlay_painter.dart';
import 'package:party_host/src/city/art/city_paint_spec.dart';
import 'package:party_host/src/city/art/city_scene.dart';
import 'package:party_host/src/city/art/city_tiles.dart' show cityPlazaFountainCell;
import 'package:party_host/src/city/rules.dart';
import 'package:toy_look/toy_look.dart';

import '../../support/toy_fonts.dart';
import 'city_art_support.dart';

/// The Center Plaza label is not drawn on a camera (zoomed-in) map view, on the phone host or on a TV-size frame, even
/// with the names on. The recorder keeps each paragraph's bounds; a paragraph is the label unless it is a seat badge (one
/// digit, narrow) or a district name (the pill centres from cityNamePillRects, the first pill being the Plaza's).
const _phoneScreen = Size(640, 360);
const _tvScreen = Size(1920, 1080);

/// A canvas that records the bounds of every paragraph it draws.
class _Recorder implements ui.Canvas {
  final texts = <ui.Rect>[];

  @override
  Float64List getTransform() => Matrix4.identity().storage;

  @override
  void drawParagraph(ui.Paragraph paragraph, ui.Offset offset) =>
      texts.add(offset & ui.Size(paragraph.maxIntrinsicWidth, paragraph.height));

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

ToyLook _look() => ToyLook.build(palette: ToyPalette.sunny, tv: true);

CityScene _sceneOf(int players) => CityScene(
  roads: const [],
  tokens: [
    for (var i = 0; i < players; i++)
      CityTokenScene(playerId: 'p$i', seat: i, roadId: cityRoadIds[i], tilePosition: 0, absent: false),
  ],
  gate: null,
  hasRoadworksCone: false,
  strip: const [],
);

/// The overlay painter's calls on a camera view of [size] with tiles [tileWidth] px wide, 8 players, names on.
({_Recorder recorder, CityStage stage}) _paintCamera(Size size, double tileWidth, {required bool phone}) {
  final camera = CityCamera(
    tileWidth: tileWidth,
    focus: cityCellCentreUnits(cityPlazaFountainCell),
    at: Offset(size.width / 2, size.height / 2),
    visible: Rect.fromLTWH(0, 0, size.width, size.height),
  );
  final layout = CityLayout.compute(size: size, board: standardBoard(), rules: CityRules.standard, camera: camera);
  final recorder = _Recorder();
  CityOverlayPainter(
    layout: layout,
    scene: _sceneOf(8),
    look: _look(),
    paint: CityPaintSpec(phone: phone),
  ).paint(recorder, size); // showNames is on by default
  return (recorder: recorder, stage: layout.stage);
}

/// The paragraphs among [recorder]'s calls that are neither a district's name nor a seat badge.
List<ui.Rect> _otherTexts(_Recorder recorder, CityStage stage, {required bool phone}) {
  final districts = cityNamePillRects(stage, phone: phone, pixelRatio: 1).skip(1).map((r) => r.center).toList();
  return [
    for (final text in recorder.texts)
      if (text.width > 30 && !districts.any((c) => (c - text.center).distance < 1)) text,
  ];
}

void _expectNoPlazaLabel(Size size, double tileWidth, {required bool phone}) {
  final (:recorder, :stage) = _paintCamera(size, tileWidth, phone: phone);
  expect(recorder.texts, isNotEmpty, reason: 'the camera view paints its text');
  expect(
    _otherTexts(recorder, stage, phone: phone),
    isEmpty,
    reason: 'no paragraph reads "Center Plaza" on a camera view (paragraph bounds: ${recorder.texts})',
  );
}

void main() {
  setUpAll(loadLookFonts);

  group('the Center Plaza label on a camera view', () {
    for (final tileWidth in [80.0, 60.0]) {
      test('phone host, 640x360 at $tileWidth px tiles, names on: no Center Plaza paragraph', () {
        _expectNoPlazaLabel(_phoneScreen, tileWidth, phone: true);
      });
    }
    for (final tileWidth in [160.0, 120.0]) {
      test('TV 1920x1080 at $tileWidth px tiles, names on: no Center Plaza paragraph', () {
        _expectNoPlazaLabel(_tvScreen, tileWidth, phone: false);
      });
    }
  });
}
