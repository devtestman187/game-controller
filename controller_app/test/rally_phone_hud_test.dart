import 'dart:math' as math;

import 'package:controller/src/controls_settings.dart';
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
const _sizes = <Size>[Size(360, 640), Size(390, 844), Size(412, 915), Size(640, 360), Size(844, 390)];

/// The least width the drift charge is given on the bar's first row, in multiples of the text size (race bar, S1). A row
/// that leaves less than this beside the LAP, place and bolt items puts the charge on a second line in the same bar.
const _driftMinFonts = 3.0;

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
        // Landscape is the host phone's race: the halves split to the two edges and the rally hides its face buttons.
        final split = size.width > size.height;
        final pads = leftPadRects(size, mode: PadMode.halves, mm: phonePxPerMm, split: split);
        final huds = rightPadRects(size, mode: PadMode.halves, mm: phonePxPerMm, faceHidden: split, split: split);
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
          for (final key in ['phone-race-bar', 'toast-0', 'phone-minimap'])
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

        // One bar: the LAP, the gold place chip and the bolt with its count sit in it, in one row, in that order.
        final bar = boxes['phone-race-bar']!;
        final lap = tester.getRect(find.byKey(const ValueKey('phone-lap')));
        final place = tester.getRect(find.byKey(const ValueKey('phone-place-pill')));
        final bolt = tester.getRect(find.byKey(const ValueKey('phone-bolt')));
        final count = tester.getRect(find.byKey(const ValueKey('phone-bolts')));
        final drift = tester.getRect(find.byKey(const ValueKey('statusProgress')));
        for (final e in {'lap': lap, 'place': place, 'bolt': bolt, 'count': count, 'drift': drift}.entries) {
          expect(
            bar.inflate(0.5).contains(e.value.topLeft) && bar.inflate(0.5).contains(e.value.bottomRight),
            isTrue,
            reason: '${e.key} ${e.value} is not inside the race bar $bar',
          );
        }
        expect(lap.right, lessThanOrEqualTo(place.left + 0.5), reason: 'LAP then place');
        expect(place.right, lessThanOrEqualTo(bolt.left + 0.5), reason: 'place then bolt');
        expect((lap.center.dy - place.center.dy).abs(), lessThan(2), reason: 'LAP and place share a row');
        expect((bolt.center.dy - place.center.dy).abs(), lessThan(2), reason: 'bolt and place share a row');
        expect(bar.top, lessThan(place.top), reason: 'the bar is above the items');

        // The drift charge fills the rest of the row, or goes on a second line only when the row has no room for it.
        final font = tester.widget<Text>(find.byKey(const ValueKey('phone-lap'))).style!.fontSize!;
        final minDrift = font * _driftMinFonts;
        final wrapped = drift.top >= place.bottom - 0.5;
        if (wrapped) {
          expect(
            bar.right - count.right,
            lessThan(minDrift + 2 * font),
            reason: 'the drift charge wrapped though the row had room: ${bar.right - count.right} px left, font $font',
          );
        } else {
          expect(drift.left, greaterThanOrEqualTo(count.right - 0.5), reason: 'the drift charge is right of the count');
          expect(drift.width, greaterThanOrEqualTo(minDrift - 0.5), reason: 'the drift charge is too short');
          expect(bar.right - drift.right, lessThan(font), reason: 'the drift charge fills the rest of the row');
        }

        // The map sits under the bar at the top right of it, the message under the bar and left of the map.
        final mapBox = boxes['phone-minimap']!;
        final toast = boxes['toast-0']!;
        expect(mapBox.top, greaterThanOrEqualTo(bar.bottom - 0.5), reason: 'the map is under the bar');
        expect(toast.top, greaterThanOrEqualTo(bar.bottom - 0.5), reason: 'the message is under the bar');
        expect(toast.right, lessThanOrEqualTo(mapBox.left + 0.5), reason: 'the message is left of the map');
        expect(mapBox.right, closeTo(bar.right, 1.0), reason: 'the map is at the right end of the bar');

        // 4.5:1: the bar's text against the bar's paper, the place text against its gold.
        final barFill =
            ((tester.widget<Container>(find.byKey(const ValueKey('phone-race-bar'))).decoration!) as BoxDecoration)
                .color!;
        expect(barFill.a, 1.0, reason: 'the bar is fully opaque');
        for (final text in ['phone-lap', 'phone-bolts']) {
          final ink = tester.widget<Text>(find.byKey(ValueKey(text))).style!.color!;
          expect(_contrast(ink, barFill), greaterThanOrEqualTo(4.5), reason: '$text contrast on the bar');
        }
        final gold =
            ((tester.widget<Container>(find.byKey(const ValueKey('phone-place-pill'))).decoration!) as BoxDecoration)
                .color!;
        final placeInk = tester.widget<Text>(find.byKey(const ValueKey('phone-place'))).style!.color!;
        expect(_contrast(placeInk, gold), greaterThanOrEqualTo(4.5), reason: 'place text contrast');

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
        // Portrait pads lie along the bottom; the landscape ones lie at the two edges, which the free area already clears.
        for (final r in pads) {
          if (!split) expect(carBox.bottom, lessThanOrEqualTo(r.top), reason: 'the car reaches a pad');
          expect(carBox.overlaps(r), isFalse, reason: 'the car $carBox is over the pad $r');
        }
        for (final e in boxes.entries) {
          expect(carBox.overlaps(e.value), isFalse, reason: 'the car $carBox is covered by ${e.key} ${e.value}');
        }
        expect(tester.takeException(), isNull);
      },
    );
  }

  // The wrap only when needed: with no pads the bar is as wide as the screen, so the drift charge shares the first row at
  // every size, and at the narrow landscape phone with its pads (the column) it goes on a second line.
  for (final size in const [Size(844, 390), Size(412, 915)]) {
    final label = '${size.width.toInt()}x${size.height.toInt()}';
    testWidgets('the drift charge shares the bar row at $label with no pads', (tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final ViewContext ctx = (
        roster: {for (var i = 1; i <= 6; i++) 'p$i': (number: i, name: 'Player $i')},
        playerId: 'p3',
        wholeMatch: false,
        padRects: const <Rect>[],
        hudRects: const <Rect>[],
        pxPerMm: phonePxPerMm,
        characters: const {},
      );
      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: ToyLookScope(
            look: ToyLook.build(palette: ToyPalette.sunny, tv: false),
            child: SizedBox.fromSize(
              size: size,
              child: Builder(
                builder: (context) => rallyModule.createViewer(const {}).build(context, RallyFrame.of(_view()), ctx),
              ),
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 50));
      final place = tester.getRect(find.byKey(const ValueKey('phone-place-pill')));
      final drift = tester.getRect(find.byKey(const ValueKey('statusProgress')));
      expect(drift.top, lessThan(place.bottom), reason: 'the drift charge is on the first row');
      expect((drift.center.dy - place.center.dy).abs(), lessThan(place.height / 2));
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('the drift charge goes on a second line in the bar at 640x360 with its pads', (tester) async {
    const size = Size(640, 360);
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final ViewContext ctx = (
      roster: {for (var i = 1; i <= 6; i++) 'p$i': (number: i, name: 'Player $i')},
      playerId: 'p3',
      wholeMatch: false,
      padRects: leftPadRects(size, mode: PadMode.halves, mm: phonePxPerMm, split: true),
      hudRects: rightPadRects(size, mode: PadMode.halves, mm: phonePxPerMm, faceHidden: true, split: true),
      pxPerMm: phonePxPerMm,
      characters: const {},
    );
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: ToyLookScope(
          look: ToyLook.build(palette: ToyPalette.sunny, tv: false),
          child: SizedBox.fromSize(
            size: size,
            child: Builder(
              builder: (context) => rallyModule.createViewer(const {}).build(context, RallyFrame.of(_view()), ctx),
            ),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 50));
    final bar = tester.getRect(find.byKey(const ValueKey('phone-race-bar')));
    final place = tester.getRect(find.byKey(const ValueKey('phone-place-pill')));
    final drift = tester.getRect(find.byKey(const ValueKey('statusProgress')));
    expect(drift.top, greaterThanOrEqualTo(place.bottom - 0.5), reason: 'the drift charge is on a second line');
    expect(bar.inflate(0.5).contains(drift.bottomRight), isTrue, reason: 'on the second line, still inside the bar');
    expect(tester.takeException(), isNull);
  });

  // Race bar S3b: at the setting's floor the bar's paper shows through most, and every text still passes the standard and
  // 4.5:1 against the paper blended over black (the darkest thing under it) and over the road's brightest.
  for (final size in const [Size(844, 390), Size(640, 360), Size(390, 844)]) {
    final label = '${size.width.toInt()}x${size.height.toInt()}';
    testWidgets('the phone HUD at the race bar floor opacity at $label: floors and 4.5:1 over black and road', (
      tester,
    ) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final split = size.width > size.height;
      final ViewContext ctx = (
        roster: {for (var i = 1; i <= 6; i++) 'p$i': (number: i, name: 'Player $i')},
        playerId: 'p3',
        wholeMatch: false,
        padRects: leftPadRects(size, mode: PadMode.halves, mm: phonePxPerMm, split: split),
        hudRects: rightPadRects(size, mode: PadMode.halves, mm: phonePxPerMm, faceHidden: split, split: split),
        pxPerMm: phonePxPerMm,
        characters: const {},
      );
      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: ToyLookScope(
            look: ToyLook.build(palette: ToyPalette.sunny, tv: false),
            child: RallyHudLook(
              opacity: ControlsSettings.minRaceBarOpacity,
              child: SizedBox.fromSize(
                size: size,
                child: Builder(
                  builder: (context) => rallyModule.createViewer(const {}).build(context, RallyFrame.of(_view()), ctx),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 50));
      final rows = probeReadability(tester, screen: 'rally-phone-hud-floor', size: label);
      expect(rows, isNotEmpty);
      expect([
        for (final r in rows)
          if (!r.passes) '${r.key} (${r.failure}, ${r.px} px)',
      ], isEmpty);
      final fill =
          ((tester.widget<Container>(find.byKey(const ValueKey('phone-race-bar'))).decoration!) as BoxDecoration)
              .color!;
      expect(fill.a, closeTo(ControlsSettings.minRaceBarOpacity, 0.01), reason: 'the bar runs at the floor');
      final ink = tester.widget<Text>(find.byKey(const ValueKey('phone-lap'))).style!.color!;
      for (final under in [const Color(0xFF000000), const Color(0xFFEFE8DC)]) {
        final seen = Color.alphaBlend(fill, under);
        expect(_contrast(ink, seen), greaterThanOrEqualTo(4.5), reason: 'LAP over $under at the floor');
      }
    });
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
