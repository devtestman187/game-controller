import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_test/flutter_test.dart';
import 'package:game_kit/game_kit.dart';
import 'package:rally_game/rally_game.dart';
import 'package:toy_look/toy_look.dart';

import 'rally_look_fonts.dart';

/// The places strip is as wide as its text needs (a share of the height), and the board yields to it
/// on squarer screens instead of the name wrapping.

const _sizes = [Size(1280, 800), Size(1280, 720), Size(1920, 1080), Size(1024, 768), Size(1600, 720)];
const _longName = 'iPhone 3F1C';

RallyView _eightCars() {
  final slots = [for (var i = 1; i <= 8; i++) RallySlot('p$i', SlotKind.phone)];
  return RallySim(track: RallyTrack.loopA, slots: slots).view;
}

ViewContext _ctx() => (
  roster: {for (var i = 1; i <= 8; i++) 'p$i': (number: i, name: _longName)},
  playerId: null,
  wholeMatch: false,
  padRects: const <Rect>[],
  hudRects: const <Rect>[],
  pxPerMm: 1.0,
  characters: const {},
);

void main() {
  setUpAll(loadLookFonts);
  for (final size in _sizes) {
    testWidgets(
      'the longest name takes at most 2 lines, uncut, and all 8 rows sit in the strip rect at${size.width.toInt()}x${size.height.toInt()}',
      (tester) async {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        await tester.pumpWidget(
          Directionality(
            textDirection: TextDirection.ltr,
            child: ToyLookScope(
              look: ToyLook.build(palette: ToyPalette.sunny, tv: true),
              child: SizedBox.fromSize(
                size: size,
                child: Builder(
                  builder: (context) =>
                      rallyModule.createViewer(const {}).build(context, RallyFrame.of(_eightCars()), _ctx()),
                ),
              ),
            ),
          ),
        );
        final strip = rallyPlacesRect(size);
        for (var i = 1; i <= 8; i++) {
          final render = tester.renderObject<RenderParagraph>(find.byKey(ValueKey('name-p$i')));
          final line = TextPainter(
            text: TextSpan(text: 'A', style: render.text.style),
            textDirection: TextDirection.ltr,
          )..layout();
          expect(render.size.height, lessThanOrEqualTo(line.height * 2 + 0.5), reason: 'name $i needs 3 lines or more');
          expect(render.didExceedMaxLines, isFalse, reason: 'name $i is cut');
          expect(
            render.size.height,
            lessThanOrEqualTo(tester.getRect(find.byKey(ValueKey('row-p$i'))).height),
            reason: 'name $i is taller than its row',
          );
          final row = tester.getRect(find.byKey(ValueKey('row-p$i')));
          expect(
            strip.inflate(0.5).contains(row.topLeft) && strip.inflate(0.5).contains(row.bottomRight),
            isTrue,
            reason: 'row $i $row leaves the strip rect $strip',
          );
        }
        expect(tester.takeException(), isNull);
      },
    );
  }

  test('at 1920x1080 and 1280x800 the board is the same as before the strip change', () {
    for (final size in const [Size(1920, 1080), Size(1280, 800)]) {
      final box = rallyContentBox(RallyTrack.loopA);
      final top = rallyPillRowBottom(size);
      final unit = [size.width / box.width, (size.height - top) / box.height].reduce((a, b) => a < b ? a : b);
      final fit = rallyFitTrack(size, RallyTrack.loopA);
      expect(fit.unit, closeTo(unit, 1e-9), reason: '$size');
      expect(fit.origin.dx, closeTo(size.width / 2 - box.center.dx * unit, 1e-6), reason: '$size');
    }
  });

  // The phone's Pause corner (108x50 px, 8 px from the right, 4 from the top), copied as a literal.
  Rect corner(Size size) => Rect.fromLTWH(size.width - 8 - 108, 4, 108, 50);

  for (final size in const [Size(915, 412), Size(800, 360), Size(1024, 768), Size(1280, 800)]) {
    final name = '${size.width.toInt()}x${size.height.toInt()}';
    testWidgets('with the Pause corner the strip lays out at the spot and no road cell touches it at $name', (
      tester,
    ) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final hud = [corner(size)];
      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: ToyLookScope(
            look: ToyLook.build(palette: ToyPalette.sunny, tv: true),
            child: SizedBox.fromSize(
              size: size,
              child: Builder(
                builder: (context) => rallyModule.createViewer(const {}).build(context, RallyFrame.of(_eightCars()), (
                  roster: {for (var i = 1; i <= 8; i++) 'p$i': (number: i, name: _longName)},
                  playerId: null,
                  wholeMatch: false,
                  padRects: const <Rect>[],
                  hudRects: hud,
                  pxPerMm: 1.0,
                  characters: const {},
                )),
              ),
            ),
          ),
        ),
      );
      final spot = rallyPlacesSpot(size, hud);
      final first = tester.getRect(find.byKey(const ValueKey('row-p1')));
      expect(first.left, closeTo(spot.left, 0.5), reason: 'strip left');
      expect(first.top, closeTo(spot.top, 0.5), reason: 'strip top');
      expect(spot.top, greaterThanOrEqualTo(hud.first.bottom), reason: 'the strip slid below the corner');
      final fit = rallyFitTrack(size, RallyTrack.loopA, hudRects: hud);
      for (final t in RallyTrack.loopA.roadCells) {
        final x = t.x.toDouble();
        final y = t.y.toDouble();
        final tile = Rect.fromPoints(
          fit.project(x, y),
          fit.project(x + 1, y + 1),
        ).expandToInclude(Rect.fromPoints(fit.project(x + 1, y), fit.project(x, y + 1)));
        expect(tile.overlaps(spot), isFalse, reason: 'road cell $x,$y at $tile meets the strip $spot');
      }
    });
  }

  // The px gap from the strip's left edge back to the nearest road cell level with the strip. At
  // least 0 means no road cell runs under the strip. Aspect ratios 4:3, 16:10, 16:9 and 20:9.
  for (final size in const [Size(1024, 768), Size(1280, 800), Size(1920, 1080), Size(2160, 972)]) {
    final name = '${size.width.toInt()}x${size.height.toInt()}';
    test('the board keeps clear of the side strip by at least 0 px at $name', () {
      final hud = [corner(size)];
      final spot = rallyPlacesSpot(size, hud);
      final fit = rallyFitTrack(size, RallyTrack.loopA, hudRects: hud);
      var clearance = double.infinity;
      for (final t in RallyTrack.loopA.roadCells) {
        final x = t.x.toDouble();
        final y = t.y.toDouble();
        final tile = Rect.fromPoints(
          fit.project(x, y),
          fit.project(x + 1, y + 1),
        ).expandToInclude(Rect.fromPoints(fit.project(x + 1, y), fit.project(x, y + 1)));
        if (tile.bottom <= spot.top || tile.top >= spot.bottom) continue;
        final gap = spot.left - tile.right;
        if (gap < clearance) clearance = gap;
      }
      expect(clearance, greaterThanOrEqualTo(0), reason: 'clearance $clearance px at $name');
    });
  }

  test('with no readouts every box fits exactly as before', () {
    for (final size in _sizes) {
      final a = rallyFitTrack(size, RallyTrack.loopA);
      final b = rallyFitTrack(size, RallyTrack.loopA, hudRects: <Rect>[]);
      expect(b.unit, a.unit, reason: '$size');
      expect(b.origin, a.origin, reason: '$size');
      expect(rallyPlacesSpot(size, const []), rallyPlacesRect(size), reason: '$size');
    }
  });

  test('the board painter passes its hudRects to the fit', () {
    const size = Size(1280, 800);
    final view = _eightCars();
    final plain = RallyBoardPainter(view: view, looks: const {});
    final pushed = RallyBoardPainter(view: view, looks: const {}, hudRects: [corner(size)]);
    expect(plain.stageFor(size).unit, rallyFitTrack(size, view.track).unit);
    expect(pushed.stageFor(size).unit, rallyFitTrack(size, view.track, hudRects: [corner(size)]).unit);
    expect(pushed.stageFor(size).unit, lessThan(plain.stageFor(size).unit));
  });

  test('at 1024x768 the board yields: it is smaller and sits left of the strip', () {
    const size = Size(1024, 768);
    final box = rallyContentBox(RallyTrack.loopA);
    final old = [
      size.width / box.width,
      (size.height - rallyPillRowBottom(size)) / box.height,
    ].reduce((a, b) => a < b ? a : b);
    final fit = rallyFitTrack(size, RallyTrack.loopA);
    expect(fit.unit, lessThan(old));
  });
}
