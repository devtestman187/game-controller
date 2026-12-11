import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/src/city/art/city_grid.dart';
import 'package:party_host/src/city/art/city_layout.dart';
import 'package:party_host/src/city/art/city_lit_roads.dart';
import 'package:party_host/src/city/art/city_marks.dart';
import 'package:party_host/src/city/art/city_opening_layer.dart';
import 'package:party_host/src/city/art/city_overlay_painter.dart';
import 'package:party_host/src/city/art/city_paint_spec.dart';
import 'package:party_host/src/city/art/city_scene.dart';
import 'package:party_host/src/city/art/city_tiles.dart' show cityPlazaFountainCell;
import 'package:party_host/src/city/rules.dart';
import 'package:toy_look/toy_look.dart';

import '../../support/toy_fonts.dart';
import 'city_art_support.dart';

/// The "Center Plaza" label on the opening's lit-road frames (cleanup1 C6): it is drawn after the roads, beside the
/// Plaza, so no lit road or the gold ring covers it. The check is geometry only: the rectangle the label is drawn
/// at against the shapes the lit roads draw, on the TV stage and on the phone host, at 1, 4 and 8 players.

/// One frame the opening is drawn on.
typedef _Frame = ({String name, Size size, bool phone});

const _frames = <_Frame>[
  (name: 'TV 1920x1080', size: Size(1920, 1080), phone: false),
  (name: 'TV 960x540', size: Size(960, 540), phone: false),
  (name: 'phone host 852x393', size: Size(852, 393), phone: true),
];

/// One recorded shape or paragraph.
typedef _Op = ({String name, ui.Rect bounds});

/// A canvas that records the bounds of paths, ovals and paragraphs.
class _Recorder implements ui.Canvas {
  final ops = <_Op>[];

  @override
  Float64List getTransform() => Matrix4.identity().storage;

  @override
  void drawPath(ui.Path path, ui.Paint paint) => ops.add((name: 'path', bounds: path.getBounds()));

  @override
  void drawOval(ui.Rect rect, ui.Paint paint) => ops.add((name: 'oval', bounds: rect));

  @override
  void drawParagraph(ui.Paragraph paragraph, ui.Offset offset) =>
      ops.add((name: 'text', bounds: offset & Size(paragraph.maxIntrinsicWidth, paragraph.height)));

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

/// The overlay painter's calls for [players] on [frame], with the roads lit by [lit], or with no opening marks when
/// [lit] is null.
_Recorder _paint(_Frame frame, int players, double? lit) {
  final recorder = _Recorder();
  CityOverlayPainter(
    layout: CityLayout.compute(size: frame.size, board: standardBoard(), rules: CityRules.standard),
    scene: _sceneOf(players),
    look: _look(),
    paint: CityPaintSpec(phone: frame.phone),
    opening: lit == null ? null : CityOpeningMarks(litProgress: lit),
  ).paint(recorder, frame.size);
  return recorder;
}

/// The shapes the lit roads and the ring draw for [players] on [frame].
List<ui.Rect> _litShapes(_Frame frame, int players) {
  final recorder = _Recorder();
  paintCityLitRoads(recorder, CityStage.fit(frame.size), _sceneOf(players).tokens, 1);
  return [for (final op in recorder.ops) op.bounds];
}

/// The paragraphs among [recorder]'s calls that are neither a district's name nor a token's badge.
List<_Op> _otherTexts(_Recorder recorder, _Frame frame) {
  final stage = CityStage.fit(frame.size);
  final districts = cityNamePillRects(stage, phone: frame.phone, pixelRatio: 1).skip(1).map((r) => r.center).toList();
  // A token's badge is one digit, far narrower than any name.
  return [
    for (final op in recorder.ops)
      if (op.name == 'text' && op.bounds.width > 30 && !districts.any((c) => (c - op.bounds.center).distance < 1)) op,
  ];
}

/// The "Center Plaza" paragraph among [recorder]'s calls: the one text that is not a district's name.
ui.Rect _plazaText(_Recorder recorder, _Frame frame) {
  final texts = _otherTexts(recorder, frame);
  expect(texts, hasLength(1), reason: '${frame.name}: exactly one text is not a district name or a badge');
  return texts.single.bounds;
}

/// The Plaza pill as drawn: the smallest drawn path around the text, plus the sticker shadow below it.
ui.Rect _plazaPill(_Recorder recorder, _Frame frame) {
  final text = _plazaText(recorder, frame);
  final around = recorder.ops.where(
    (op) =>
        op.name == 'path' &&
        op.bounds.inflate(0.5).contains(text.topLeft) &&
        op.bounds.inflate(0.5).contains(text.bottomRight),
  );
  expect(around, isNotEmpty, reason: '${frame.name}: a pill is drawn around the Plaza text $text');
  final pill = around.map((op) => op.bounds).reduce((a, b) => a.width * a.height <= b.width * b.height ? a : b);
  return pill.expandToInclude(pill.shift(Offset(0, 4 * CityStage.fit(frame.size).unit)));
}

/// The least the label's text may be on a camera view (the joined phone's map), in logical px: the accepted pictures'
/// text floor (joined-mockups NOTES section 2).
const _cameraTextFloorPx = 14.5;

/// The phone's screen and the tile widths of its two zooms (the whole city is smaller; the zoom is the one at risk).
const _phoneScreen = Size(640, 360);
const _zoomTiles = [80.0, 60.0];

/// The overlay painter's calls on a camera view of [_phoneScreen] with tiles [tileWidth] px wide, 8 players.
({_Recorder recorder, CityStage stage}) _paintCamera(double tileWidth) {
  final camera = CityCamera(
    tileWidth: tileWidth,
    focus: cityCellCentreUnits(cityPlazaFountainCell),
    at: const Offset(280, 190),
    visible: const Rect.fromLTWH(0, 0, 500, 360),
  );
  final recorder = _Recorder();
  final layout = CityLayout.compute(
    size: _phoneScreen,
    board: standardBoard(),
    rules: CityRules.standard,
    camera: camera,
  );
  CityOverlayPainter(layout: layout, scene: _sceneOf(8), look: _look()).paint(recorder, _phoneScreen);
  return (recorder: recorder, stage: layout.stage);
}

void main() {
  setUpAll(loadLookFonts);

  group('the Plaza label on a camera view (the joined phone)', () {
    for (final tileWidth in _zoomTiles) {
      test(
        'tiles $tileWidth px: the text is at least $_cameraTextFloorPx px and the pill is clear of every road tile',
        () {
          final (:recorder, :stage) = _paintCamera(tileWidth);
          final texts = recorder.ops.where((op) => op.name == 'text' && op.bounds.width > 30).toList();
          final label = TextPainter(
            text: TextSpan(
              text: 'Center Plaza',
              style: ToyType.frame.body.copyWith(fontSize: _cameraTextFloorPx, fontWeight: FontWeight.w700),
            ),
            textDirection: TextDirection.ltr,
          )..layout();
          final widest = texts.map((t) => t.bounds.width).fold(0.0, (a, b) => a > b ? a : b);
          expect(
            widest,
            greaterThanOrEqualTo(label.width - 0.5),
            reason: 'the label reads at $_cameraTextFloorPx px or more',
          );
          final text = texts.firstWhere((t) => t.bounds.width >= label.width - 0.5).bounds;
          final pill = text.inflate(text.height * 0.35);
          for (final cells in cityRoadCells.values) {
            for (final cell in cells) {
              final centre = stage.centreOf(cell);
              final core = Rect.fromCenter(center: centre, width: stage.tileWidth / 2, height: stage.tileWidth / 4);
              expect(core.overlaps(pill), isFalse, reason: 'the label $pill covers a road tile at $centre');
            }
          }
        },
      );
    }
  });

  group('the Plaza label on the lit-road frames', () {
    for (final frame in _frames) {
      for (final players in [1, 4, 8]) {
        test('${frame.name}, $players players: no lit road or ring covers it', () {
          final pill = _plazaPill(_paint(frame, players, 1), frame);
          final hits = [
            for (final shape in _litShapes(frame, players))
              if (shape.overlaps(pill)) shape,
          ];

          expect(hits, isEmpty, reason: 'label $pill meets lit shapes $hits');
          expect(CityStage.fit(frame.size).rect.inflate(1).contains(pill.topLeft), isTrue, reason: 'inside: $pill');
          expect(CityStage.fit(frame.size).rect.inflate(1).contains(pill.bottomRight), isTrue, reason: 'inside: $pill');
        });
      }
    }
  });

  group('the map draws no Plaza name without lit roads (M6: no Plaza pill)', () {
    for (final frame in _frames) {
      test('${frame.name}: no opening marks, and marks with the roads still dark: no Plaza name', () {
        expect(_otherTexts(_paint(frame, 4, null), frame), isEmpty, reason: '${frame.name}: no marks');
        expect(_otherTexts(_paint(frame, 4, 0), frame), isEmpty, reason: '${frame.name}: dark roads');
      });
    }
  });
}
