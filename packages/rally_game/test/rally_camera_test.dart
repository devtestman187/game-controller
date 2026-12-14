import 'dart:math' as math;
import 'dart:ui' show Offset, Rect, Size;

import 'package:flutter/material.dart' show Directionality, SizedBox, TextDirection, Builder, Widget, CustomPaint, Key;
import 'package:flutter_test/flutter_test.dart';
import 'package:game_kit/game_kit.dart';
import 'package:rally_game/rally_game.dart';
import 'package:toy_look/toy_look.dart';

import 'rally_paint_recorder.dart';

/// The phone follow camera: the same world distance ahead of the car on every phone, the car inside
/// the free area, an easing that does not depend on the frame rate, and the light pools that a
/// moving camera never rebuilds.
const _phones = [Size(360, 640), Size(390, 844), Size(412, 915), Size(1080, 2400)];

/// The pads cover the bottom 43% of the screen (the halves fill about that much of an 844 px phone).
List<Rect> _pads(Size s) => [
  Rect.fromLTWH(0, s.height * 0.57, s.width / 2, s.height * 0.43),
  Rect.fromLTWH(s.width / 2, s.height * 0.57, s.width / 2, s.height * 0.43),
];

void main() {
  group('free area', () {
    test('is the screen above the pads, full width', () {
      final free = rallyFreeArea(const Size(390, 844), _pads(const Size(390, 844)), const []);
      expect(free.left, 0);
      expect(free.right, 390);
      expect(free.top, 0);
      expect(free.bottom, closeTo(481.08, 1e-6));
    });

    test('a readout in the top band pushes the top down; one in the bottom band lifts the bottom', () {
      const s = Size(390, 844);
      final free = rallyFreeArea(s, _pads(s), [
        const Rect.fromLTWH(0, 0, 390, 50),
        const Rect.fromLTWH(300, 380, 80, 90),
      ]);
      expect(free.top, 50);
      expect(free.bottom, 380);
    });

    test('with no rects it is the whole screen', () {
      expect(rallyFreeArea(const Size(100, 200), const [], const []), const Rect.fromLTWH(0, 0, 100, 200));
    });

    // Landscape: the two halves pads at the screen's edges (the host phone's race) and the top bar's corner as the readout.
    // The rects are what the app passes at each size (literals, measured from its layout).
    test('844x390 with the halves pads at both edges: the column between them, down to the bottom', () {
      final free = rallyFreeArea(
        const Size(844, 390),
        const [Rect.fromLTRB(24, 56, 181.5, 374), Rect.fromLTRB(662.5, 56, 820, 374)],
        const [Rect.fromLTRB(730, 4, 836, 54)],
      );
      expect(free, const Rect.fromLTRB(181.5, 0, 662.5, 390));
    });

    test('640x360 with the halves pads at both edges: the column between them, down to the bottom', () {
      final free = rallyFreeArea(
        const Size(640, 360),
        const [Rect.fromLTRB(24, 56, 130.5, 344), Rect.fromLTRB(509.5, 56, 616, 344)],
        const [Rect.fromLTRB(526, 4, 632, 54)],
      );
      expect(free, const Rect.fromLTRB(130.5, 0, 509.5, 360));
    });

    test(
      '844x390 with one pad (the joined halves) and the corner over the right: right of the pad, under the corner',
      () {
        final free = rallyFreeArea(
          const Size(844, 390),
          const [Rect.fromLTRB(24, 56, 339, 374)],
          const [Rect.fromLTRB(730, 4, 836, 54)],
        );
        expect(free, const Rect.fromLTRB(339, 54, 844, 390));
      },
    );

    test('1280x800 tablet landscape, as the tablet passes it (one halves area, the corner): right of the pad', () {
      final free = rallyFreeArea(
        const Size(1280, 800),
        const [Rect.fromLTRB(24, 442.6, 370, 784)],
        const [Rect.fromLTRB(1166, 4, 1272, 54)],
      );
      expect(free, const Rect.fromLTRB(370, 54, 1280, 800));
    });

    test('a tall readout in the top half only lowers the top: it is never a pad and never empties the area', () {
      // 100 px is over a quarter of the 390 px screen, and it sits in the top half over the column.
      final free = rallyFreeArea(
        const Size(844, 390),
        const [Rect.fromLTRB(24, 56, 181.5, 374), Rect.fromLTRB(662.5, 56, 820, 374)],
        const [Rect.fromLTRB(730, 4, 836, 54), Rect.fromLTRB(190, 10, 310, 110)],
      );
      expect(free, const Rect.fromLTRB(181.5, 110, 662.5, 390));
    });
  });

  group('camera stage', () {
    for (final s in _phones) {
      test('${s.width.toInt()}x${s.height.toInt()}: the focus is 2 tiles of height below the top of the free area', () {
        final free = rallyFreeArea(s, _pads(s), const []);
        const focus = Offset(7, 7);
        final stage = rallyCameraStage(s, free, focus);
        final at = stage.project(focus.dx, focus.dy);
        // 2 tiles of screen height, in design units: 2 * 129.5 = 259, the same on every phone.
        expect((at.dy - free.top) / stage.unit, closeTo(259, 1e-6));
        expect(at.dx, closeTo(free.center.dx, 1e-6));
      });

      test('${s.width.toInt()}x${s.height.toInt()}: the car stays inside the free area at every heading', () {
        final free = rallyFreeArea(s, _pads(s), const []);
        for (var i = 0; i < 16; i++) {
          final heading = i * math.pi / 8;
          const x = 6.0;
          const y = 9.0;
          final stage = rallyCameraStage(s, free, rallyCameraTarget(x, y, heading));
          final foot = stage.project(x, y);
          final roof = stage.project(x, y, rallyCarHeightTiles);
          expect(free.contains(foot), isTrue, reason: 'foot at heading $heading');
          expect(free.contains(roof), isTrue, reason: 'roof at heading $heading');
        }
      });
    }

    test('the scale of a 390x844 phone is about 1.35x the tablet fit (the mockup)', () {
      const s = Size(390, 844);
      final stage = rallyCameraStage(s, rallyFreeArea(s, _pads(s), const []), const Offset(7, 7));
      final tablet = rallyFitTrack(const Size(1280, 800), RallyTrack.loopA);
      expect(stage.unit / tablet.unit, inInclusiveRange(1.3, 1.4));
    });
  });

  group('target', () {
    test('is a little ahead of the car in its direction of travel', () {
      expect(rallyCameraAheadTiles, inInclusiveRange(0.3, 1.5));
      final east = rallyCameraTarget(5, 5, 0);
      expect(east.dx, closeTo(5 + rallyCameraAheadTiles, 1e-9));
      expect(east.dy, closeTo(5, 1e-9));
      final south = rallyCameraTarget(5, 5, math.pi / 2);
      expect(south.dx, closeTo(5, 1e-9));
      expect(south.dy, closeTo(5 + rallyCameraAheadTiles, 1e-9));
    });
  });

  group('ease', () {
    test('half a second at rate 5 covers 1 - e^-2.5 of the way', () {
      final at = rallyCameraEase(Offset.zero, const Offset(10, -4), 0.5);
      expect(at.dx, closeTo(10 * 0.9179150013761012, 1e-9));
      expect(at.dy, closeTo(-4 * 0.9179150013761012, 1e-9));
    });

    test('converges to the target and never overshoots', () {
      var at = Offset.zero;
      const target = Offset(10, 6);
      for (var i = 0; i < 120; i++) {
        final next = rallyCameraEase(at, target, 1 / 60);
        expect((target - next).distance, lessThanOrEqualTo((target - at).distance));
        at = next;
      }
      expect((target - at).distance, lessThan(0.01));
    });

    test('a skipped frame makes no jump: two steps of dt equal one step of 2 dt', () {
      const target = Offset(10, 6);
      final two = rallyCameraEase(rallyCameraEase(const Offset(1, 1), target, 0.1), target, 0.1);
      final one = rallyCameraEase(const Offset(1, 1), target, 0.2);
      expect(two.dx, closeTo(one.dx, 1e-9));
      expect(two.dy, closeTo(one.dy, 1e-9));
      final huge = rallyCameraEase(const Offset(1, 1), target, 100);
      expect((target - huge).distance, lessThan(1e-6));
    });

    test('no time passed, or time running backwards, leaves it where it is', () {
      expect(rallyCameraEase(const Offset(2, 3), const Offset(9, 9), 0), const Offset(2, 3));
      expect(rallyCameraEase(const Offset(2, 3), const Offset(9, 9), -1), const Offset(2, 3));
    });
  });

  group('light pools under a moving camera', () {
    testWidgets('60 camera moves at one scale build the image once and keep the lamps in it', (tester) async {
      const s = Size(390, 844);
      final free = rallyFreeArea(s, _pads(s), const []);
      final items = rallyScenery(RallyTrack.loopA);
      final lamps = [
        for (final i in items)
          if (i.kind == RallySceneryKind.lamp) i,
      ];
      final pools = RallyLightPools();
      addTearDown(pools.dispose);
      for (var i = 0; i < 60; i++) {
        final stage = rallyCameraStage(s, free, Offset(4 + i * 0.1, 9 - i * 0.05));
        final canvas = RecordingCanvas();
        pools.paint(canvas, stage, items);
        final box = canvas.draws.single.bounds;
        for (final lamp in lamps) {
          expect(box.contains(stage.project(lamp.tx + 0.5, lamp.ty + 0.5)), isTrue, reason: 'move $i');
        }
      }
      expect(pools.builds, 1);
    });

    testWidgets('a new scale builds again', (tester) async {
      final items = rallyScenery(RallyTrack.loopA);
      final pools = RallyLightPools();
      addTearDown(pools.dispose);
      for (final s in const [Size(390, 844), Size(360, 640)]) {
        final stage = rallyCameraStage(s, rallyFreeArea(s, _pads(s), const []), const Offset(7, 7));
        pools.paint(RecordingCanvas(), stage, items);
      }
      expect(pools.builds, 2);
    });

    testWidgets('other lamp positions at the same scale build again', (tester) async {
      final items = rallyScenery(RallyTrack.loopA);
      final lamps = [
        for (final i in items)
          if (i.kind == RallySceneryKind.lamp) i,
      ];
      final stage = RallyStage.fit(const Size(1920, 1080));
      final pools = RallyLightPools();
      addTearDown(pools.dispose);
      pools.paint(RecordingCanvas(), stage, items);
      pools.paint(RecordingCanvas(), stage, [for (final l in lamps) RallySceneryItem(l.kind, l.tx + 1, l.ty)]);
      expect(pools.builds, 2);
    });
  });

  group('viewer', () {
    RallyFrame frame() {
      final slots = [const RallySlot('p1', SlotKind.phone), const RallySlot('p2', SlotKind.phone)];
      final sim = RallySim(track: RallyTrack.loopA, slots: slots);
      for (var i = 0; i < 100; i++) {
        sim.step(0.016, const {});
      }
      return RallyFrame.of(sim.view);
    }

    ViewContext ctx({String? playerId, bool whole = false}) => (
      roster: const {'p1': (number: 1, name: 'One'), 'p2': (number: 2, name: 'Two')},
      playerId: playerId,
      wholeMatch: whole,
      padRects: const <Rect>[],
      hudRects: const <Rect>[],
      pxPerMm: 1.0,
      characters: const {},
    );

    Future<RallyBoardPainter> pump(WidgetTester tester, ViewContext c) async {
      const size = Size(390, 844);
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final f = frame();
      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: ToyLookScope(
            look: ToyLook.build(palette: ToyPalette.sunny, tv: true),
            child: SizedBox.fromSize(
              size: size,
              child: Builder(builder: (context) => rallyModule.createViewer(const {}).build(context, f, c)),
            ),
          ),
        ),
      );
      final painters = [
        for (final Widget w in tester.widgetList(find.byType(CustomPaint)))
          if (w is CustomPaint && w.painter is RallyBoardPainter) w.painter! as RallyBoardPainter,
      ];
      return painters.single;
    }

    testWidgets('a phone showing its own side draws through the camera', (tester) async {
      final painter = await pump(tester, ctx(playerId: 'p1'));
      expect(painter.cameraFocus, isNotNull);
      final car = painter.view.cars.firstWhere((c) => c.id == 'p1');
      expect(painter.cameraFocus, rallyCameraTarget(car.x, car.y, car.heading));
    });

    testWidgets('a phone at 390x844 fits its lap, place and bolt pills in the box without overlap', (tester) async {
      await pump(tester, ctx(playerId: 'p1'));
      expect(tester.takeException(), isNull, reason: 'no RenderFlex overflow on the top pills');
      const size = Size(390, 844);
      final keys = ['phone-lap', 'phone-place', 'phone-bolts-pill'];
      final rects = [
        tester.getRect(find.byKey(const Key('phone-lap'))),
        tester.getRect(find.byKey(const Key('phone-place'))),
        tester.getRect(find.byKey(const Key('phone-bolts-pill'))),
      ];
      for (final r in rects) {
        expect(
          r.left >= 0 && r.top >= 0 && r.right <= size.width && r.bottom <= size.height,
          isTrue,
          reason: '$r in box',
        );
      }
      for (var i = 0; i < rects.length; i++) {
        for (var j = i + 1; j < rects.length; j++) {
          expect(rects[i].overlaps(rects[j]), isFalse, reason: '${keys[i]} and ${keys[j]} do not overlap');
        }
      }
    });

    testWidgets('a whole-match screen keeps the whole-board fit', (tester) async {
      final painter = await pump(tester, ctx(playerId: 'p1', whole: true));
      expect(painter.cameraFocus, isNull);
      expect(painter.stageFor(const Size(390, 844)).unit, rallyFitTrack(const Size(390, 844), RallyTrack.loopA).unit);
    });

    testWidgets('a spectator (no player) keeps the whole-board fit', (tester) async {
      expect((await pump(tester, ctx())).cameraFocus, isNull);
    });

    testWidgets('a player who is not a car in the snapshot keeps the whole-board fit', (tester) async {
      expect((await pump(tester, ctx(playerId: 'ghost'))).cameraFocus, isNull);
    });
  });
}
