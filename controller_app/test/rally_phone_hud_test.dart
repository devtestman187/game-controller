import 'dart:math' as math;

import 'package:controller/src/gyro.dart';
import 'package:controller/src/layout.dart' show phonePxPerMm;
import 'package:controller/src/ui/joined_view.dart' show leftPadRects, rightPadRects;
import 'package:controller/src/ui/pill_obstruction.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game_kit/game_kit.dart';
import 'package:party_host/party_host.dart' show ToyBoardTime, ToyLook, ToyLookScope, ToyPalette, ToyTime;
import 'package:rally_game/rally_game.dart';

import 'support/readability_probe.dart';
import 'support/test_font.dart';

/// The wind-up rally's phone HUD (batch 6, slice 6-3), measured in the follow view at three portrait phones with the REAL pad
/// rects of the halves layout (leftPadRects and rightPadRects, the same functions the joined phone hands the game): text
/// floors (14 px) and at most 2 lines by the readability probe, 4.5:1 contrast of every pill, nothing over a pad or readout,
/// nothing off the screen, the mini-map's size, and the own car fully visible above the pads and clear of the HUD.
const _sizes = <Size>[Size(360, 640), Size(390, 844), Size(412, 915)];

double _luminance(Color c) {
  double lin(double v) => v <= 0.03928 ? v / 12.92 : math.pow((v + 0.055) / 1.055, 2.4).toDouble();
  return 0.2126 * lin(c.r) + 0.7152 * lin(c.g) + 0.0722 * lin(c.b);
}

double _contrast(Color a, Color b) {
  final hi = math.max(_luminance(a), _luminance(b));
  final lo = math.min(_luminance(a), _luminance(b));
  return (hi + 0.05) / (lo + 0.05);
}

RallyView _view({double lastCall = 0, double time = 12}) {
  final slots = [for (var i = 1; i <= 6; i++) RallySlot('p$i', SlotKind.phone)];
  final base = RallySim(track: RallyTrack.loopA, slots: slots).view;
  return RallyView(track: base.track, time: time, cars: base.cars, laps: base.laps, lastCallRemaining: lastCall);
}

void main() {
  setUpAll(loadHostFonts);

  // Both boards (L3b-5): the day board and the night board, the same checks.
  for (final (board, size) in [
    for (final b in ToyTime.values)
      for (final s in _sizes) (b, s),
  ]) {
    final label = '${size.width.toInt()}x${size.height.toInt()}';
    testWidgets(
      'the phone HUD at $label on the ${board.name} board: floors, contrast, clear of the real pads, car above them',
      (tester) async {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final pads = leftPadRects(size, mode: PadMode.halves, mm: phonePxPerMm);
        final huds = rightPadRects(size, mode: PadMode.halves, mm: phonePxPerMm);
        final ViewContext ctx = (
          roster: {for (var i = 1; i <= 6; i++) 'p$i': (number: i, name: 'Player $i')},
          playerId: 'p3',
          wholeMatch: false,
          padRects: pads,
          hudRects: huds,
          pxPerMm: phonePxPerMm,
          characters: const {},
        );
        Future<void> frame(RallyView view) => tester.pumpWidget(
          Directionality(
            textDirection: TextDirection.ltr,
            child: ToyBoardTime(
              time: board,
              child: ToyLookScope(
                look: ToyLook.build(palette: ToyPalette.sunny, tv: false),
                child: SizedBox.fromSize(
                  size: size,
                  child: Builder(
                    builder: (context) => rallyModule.createViewer(const {}).build(context, RallyFrame.of(view), ctx),
                  ),
                ),
              ),
            ),
          ),
        );
        // A first frame, then one that starts the last call, so a toast is up under the pills.
        await frame(_view());
        await frame(_view(lastCall: 5, time: 12.1));
        await tester.pump(const Duration(milliseconds: 50));
        expect(find.byKey(const ValueKey('toast-0')), findsOneWidget, reason: 'a toast is up');

        final rows = probeReadability(tester, screen: 'rally-phone-hud', size: label);
        expect(rows, isNotEmpty);
        final failing = [
          for (final r in rows)
            if (!r.passes) '${r.key} (${r.failure}, ${r.px} px)',
        ];
        expect(failing, isEmpty, reason: 'texts that fail the phone readability standard');
        for (final text in ['LAP 1/${_view().laps}', 'Last call!']) {
          expect(rows.any((r) => r.text == text), isTrue, reason: '"$text" is drawn');
        }

        // Every HUD box: on screen, clear of every pad and readout.
        final screen = Offset.zero & size;
        final boxes = <String, Rect>{
          for (final key in ['phone-lap-pill', 'phone-place-pill', 'toast-0', 'phone-minimap'])
            key: tester.getRect(find.byKey(ValueKey(key))),
        };
        for (final e in boxes.entries) {
          expect(
            screen.inflate(0.5).contains(e.value.topLeft) && screen.inflate(0.5).contains(e.value.bottomRight),
            isTrue,
            reason: '${e.key} ${e.value} leaves the screen',
          );
          for (final r in [...pads, ...huds]) {
            expect(e.value.overlaps(r), isFalse, reason: '${e.key} ${e.value} covers the pad or readout $r');
          }
        }
        final names = boxes.keys.toList();
        for (var i = 0; i < names.length; i++) {
          for (var j = i + 1; j < names.length; j++) {
            expect(boxes[names[i]]!.overlaps(boxes[names[j]]!), isFalse, reason: '${names[i]} covers ${names[j]}');
          }
        }

        // 4.5:1: each pill's text against its own fill.
        for (final (pill, text) in [('phone-lap-pill', 'phone-lap'), ('phone-place-pill', 'phone-place')]) {
          final fill = ((tester.widget<Container>(find.byKey(ValueKey(pill))).decoration!) as BoxDecoration).color!;
          final ink = tester.widget<Text>(find.byKey(ValueKey(text))).style!.color!;
          expect(_contrast(ink, fill), greaterThanOrEqualTo(4.5), reason: '$pill text contrast');
        }

        // The mini-map is a square big enough for its 8 px dots.
        final map = boxes['phone-minimap']!;
        expect(map.width, closeTo(map.height, 0.01));
        expect(map.width, greaterThanOrEqualTo(72));
        expect(rallyMiniDotPx, greaterThanOrEqualTo(6));

        // The own car, fully, above the pads and clear of the HUD.
        final own = _view().cars.firstWhere((c) => c.id == 'p3');
        final free = rallyFreeArea(size, pads, huds);
        final stage = rallyCameraStage(size, free, rallyCameraTarget(own.x, own.y, own.heading));
        final car = <Offset>[
          for (final dx in [-0.4, 0.4])
            for (final dy in [-0.4, 0.4])
              for (final z in [0.0, rallyCarHeightTiles]) stage.project(own.x + dx, own.y + dy, z),
        ];
        final carBox = car
            .skip(1)
            .fold(Rect.fromPoints(car.first, car.first), (r, p) => r.expandToInclude(Rect.fromPoints(p, p)));
        expect(
          free.contains(carBox.topLeft) && free.contains(carBox.bottomRight),
          isTrue,
          reason: 'car $carBox in $free',
        );
        for (final r in pads) {
          expect(carBox.bottom, lessThanOrEqualTo(r.top), reason: 'the car reaches a pad');
        }
        for (final e in boxes.entries) {
          expect(carBox.overlaps(e.value), isFalse, reason: 'the car is covered by ${e.key}');
        }
        expect(tester.takeException(), isNull);
      },
    );
  }

  // F6: the status pill's room (withPill, handed to the game the way the joined phone does) never covers the place pill,
  // and the place text is drawn once, in the camera (follow) view at the two phones of the readability probe.
  for (final (board, size) in [
    for (final b in ToyTime.values)
      for (final s in const [Size(390, 844), Size(360, 640)]) (b, s),
  ]) {
    final label = '${size.width.toInt()}x${size.height.toInt()}';
    testWidgets(
      'the status pill room at $label on the ${board.name} board: the place pill stays clear, the text is drawn once',
      (tester) async {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final pads = leftPadRects(size, mode: PadMode.halves, mm: phonePxPerMm);
        // The pill with a status shown, at the default button size (0.75, the one pillMaxWidth assumes).
        final pill = const PillObstruction(hasStatus: true, mode: PadMode.halves, mm: phonePxPerMm, buttonSize: 0.75);
        final statusRect = pill.rectIn(size);
        final huds = withPill(rightPadRects(size, mode: PadMode.halves, mm: phonePxPerMm), size, pill);
        final ViewContext ctx = (
          roster: {for (var i = 1; i <= 6; i++) 'p$i': (number: i, name: 'Player $i')},
          playerId: 'p3',
          wholeMatch: false,
          padRects: pads,
          hudRects: huds,
          pxPerMm: phonePxPerMm,
          characters: const {},
        );
        await tester.pumpWidget(
          Directionality(
            textDirection: TextDirection.ltr,
            child: ToyBoardTime(
              time: board,
              child: ToyLookScope(
                look: ToyLook.build(palette: ToyPalette.sunny, tv: false),
                child: SizedBox.fromSize(
                  size: size,
                  child: Builder(
                    builder: (context) =>
                        rallyModule.createViewer(const {}).build(context, RallyFrame.of(_view()), ctx),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 50));

        final place = tester.getRect(find.byKey(const ValueKey('phone-place-pill')));
        expect(
          place.overlaps(statusRect),
          isFalse,
          reason: 'the place pill $place covers the status pill room $statusRect',
        );
        expect(find.byKey(const ValueKey('phone-place')), findsOneWidget);
        expect(find.textContaining(' of 6'), findsOneWidget, reason: 'the place text is drawn once');
        expect(tester.takeException(), isNull);
      },
    );
  }
}
