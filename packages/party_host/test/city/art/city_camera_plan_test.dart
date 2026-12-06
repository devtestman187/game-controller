import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/src/city/art/city_camera_solver.dart';
import 'package:party_host/src/city/art/city_grid.dart';
import 'package:party_host/src/city/art/city_layout.dart';
import 'package:party_host/src/city/art/city_overlay_painter.dart';
import 'package:party_host/src/city/art/city_paint_spec.dart';
import 'package:party_host/src/city/art/city_plan.dart';
import 'package:party_host/src/city/art/city_scene.dart';
import 'package:party_host/src/city/board.dart';
import 'package:party_host/src/city/rules.dart';
import 'package:toy_look/toy_look.dart';

import '../../support/pixels.dart';
import 'city_art_support.dart';

/// The two phone sizes of the joined map shop and what the pictures say about them (joined-mockups, section 2): tile
/// widths zoomed on the own road and on the whole city, and the room the rail takes on the right.
const _wide = ui.Size(852, 393);
const _narrow = ui.Size(640, 360);
const _sizes = [
  (size: _wide, zoom: 80.0, whole: 46.0, rail: 112.0),
  (size: _narrow, zoom: 60.0, whole: 36.0, rail: 132.0),
];

/// Where the name pill and the "Whole city" button sit on the screen's top left, as one block to keep clear of.
const _buttons = Rect.fromLTWH(0, 0, 240, 112);

const _road = 'cog-hill';
const _orange = Color(0xFFF08A24);

CityStage _stage(CityCamera camera, ui.Size size) => CityStage.fit(size, camera: camera);

void main() {
  test('without a camera the stage is fitted to the screen, as the TV and the host phone draw it', () {
    for (final size in [tvSize, _wide, _narrow]) {
      final plain = CityStage.fit(size);
      final layout = CityLayout.compute(size: size, board: standardBoard(), rules: CityRules.standard);
      expect(layout.camera, isNull);
      expect(layout.stage.unit, plain.unit);
      expect(layout.stage.origin, plain.origin);
    }
  });

  group('the camera on the own road', () {
    for (final s in _sizes) {
      test('${s.size}: tiles are ${s.zoom} wide and the token is clear of the pill and the button', () {
        final visible = Rect.fromLTWH(0, 0, s.size.width - s.rail, s.size.height);
        for (final tokenIndex in [0, 1, 2, 3]) {
          final camera = cityRoadCamera(
            size: s.size,
            visible: visible,
            roadId: _road,
            tokenIndex: tokenIndex,
            tileWidth: s.zoom,
            keepClear: const [_buttons],
          );
          final stage = _stage(camera, s.size);
          expect(stage.tileWidth, s.zoom);
          final foot = stage.centreOf(cityRoadCells[_road]![tokenIndex]);
          // The head's top, its antenna and the foot: 2.5 head radii above the foot.
          final r = math.max(cityTokenHeadUnits * stage.unit, 12.0);
          final head = Rect.fromLTRB(foot.dx - r, foot.dy - 2.5 * r, foot.dx + r, foot.dy + 0.3 * r);
          expect(head.overlaps(_buttons), isFalse, reason: 'token $tokenIndex under the pill or the button');
          expect(visible.contains(foot), isTrue, reason: 'token $tokenIndex stays in the free part of the screen');
        }
      });
    }

    test('the road runs from its start to the Plaza inside the free screen at tile 80', () {
      final visible = Rect.fromLTWH(0, 0, _wide.width - 112, _wide.height);
      final camera = cityRoadCamera(
        size: _wide,
        visible: visible,
        roadId: _road,
        tokenIndex: 1,
        tileWidth: 80,
        keepClear: const [_buttons],
      );
      final stage = _stage(camera, _wide);
      for (final index in [0, 5]) {
        expect(visible.contains(stage.centreOf(cityRoadCells[_road]![index])), isTrue, reason: 'tile $index');
      }
    });
  });

  group('the camera on the whole city', () {
    for (final s in _sizes) {
      test('${s.size}: tiles are ${s.whole} wide and the whole board is inside the free screen', () {
        final visible = Rect.fromLTWH(0, 0, s.size.width - s.rail, s.size.height);
        final camera = cityWholeCamera(size: s.size, visible: visible, tileWidth: s.whole);
        final stage = _stage(camera, s.size);
        expect(stage.tileWidth, s.whole);
        final corners = [stage.project(0, 0), stage.project(13, 0), stage.project(13, 13), stage.project(0, 13)];
        for (final corner in corners) {
          expect(visible.inflate(2).contains(corner), isTrue, reason: '$corner of the board is outside $visible');
        }
      });
    }
  });

  group('the planned tiles and their chip', () {
    CityPlan plan({int first = 2, int count = 2}) =>
        CityPlan(roadId: _road, first: first, count: count, label: 'Up to here');

    test('the tiles are the ones after the built ones, never the Plaza', () {
      expect(plan().indexes, [2, 3]);
      expect(plan(first: 3, count: 4).indexes, [3, 4], reason: 'the Plaza (tile 5) is never built on');
      expect(plan(count: 0).indexes, isEmpty);
    });

    test(
      'the chip tail points at the first planned tile and the chip keeps clear of the tokens and inside the screen',
      () {
        final visible = Rect.fromLTWH(0, 0, _wide.width - 112, _wide.height);
        final camera = cityRoadCamera(
          size: _wide,
          visible: visible,
          roadId: _road,
          tokenIndex: 2,
          tileWidth: 80,
          keepClear: const [_buttons],
        );
        final stage = _stage(camera, _wide);
        final foot = stage.centreOf(cityRoadCells[_road]![2]);
        final r = math.max(cityTokenHeadUnits * stage.unit, 12.0);
        final token = Rect.fromLTRB(foot.dx - r, foot.dy - 2.5 * r, foot.dx + r, foot.dy + 0.3 * r);
        final chip = cityPlanChip(stage, plan(), avoid: [token], bounds: visible)!;
        expect(chip.tip, foot, reason: 'the tail ends on the first planned tile');
        expect(chip.body.overlaps(token), isFalse, reason: 'the chip never covers the token');
        expect(visible.contains(chip.body.topLeft) && visible.contains(chip.body.bottomRight), isTrue);
      },
    );

    test('there is no chip when nothing is planned', () {
      final stage = CityStage.fit(_wide);
      expect(cityPlanChip(stage, plan(count: 0)), isNull);
    });

    testWidgets('the planned tiles are tinted in the player\'s color and the same view without a plan is not', (
      tester,
    ) async {
      final board = boardFor(2);
      final snapshot = CitySnapshot(
        board: board,
        rules: CityRules.standard,
        tilesBuilt: const {_road: 2},
        tokens: const [Token(playerId: 'me', roadId: _road, tilePosition: 1)],
        bolts: null,
        hasRoadworks: false,
      );
      final visible = Rect.fromLTWH(0, 0, _wide.width - 112, _wide.height);
      final camera = cityWholeCamera(size: _wide, visible: visible, tileWidth: 46);
      final look = ToyLook.build(palette: ToyPalette.sunny, tv: false);
      Future<Pixels> render(CityPlan? planned) async {
        final painter = CityOverlayPainter(
          layout: CityLayout.compute(size: _wide, board: board, rules: CityRules.standard, camera: camera),
          scene: CityScene.from(snapshot),
          look: look,
          paint: const CityPaintSpec(phone: true),
          colorOf: (_) => _orange,
          plan: planned,
        );
        final bytes = await tester.runAsync(() async {
          final recorder = ui.PictureRecorder();
          final canvas = ui.Canvas(recorder, ui.Offset.zero & _wide);
          canvas.drawRect(ui.Offset.zero & _wide, ui.Paint()..color = const Color(0xFF1A1A40));
          painter.paint(canvas, _wide);
          final image = await recorder.endRecording().toImage(_wide.width.round(), _wide.height.round());
          return (await image.toByteData())!.buffer.asUint8List();
        });
        return Pixels(bytes!, _wide.width.round());
      }

      final stage = _stage(camera, _wide);
      final probe = stage.centreOf(cityRoadCells[_road]![3]) + const Offset(0, 6);
      final without = await render(null);
      final with_ = await render(plan());
      final x = probe.dx.round();
      final y = probe.dy.round();
      expect(colourGap(with_.at(x, y), argb(_orange)), lessThan(colourGap(without.at(x, y), argb(_orange))));
      expect(colourGap(with_.at(x, y), without.at(x, y)), greaterThan(30), reason: 'the tile is visibly tinted');
    });
  });
}
