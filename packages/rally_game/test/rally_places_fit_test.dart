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
