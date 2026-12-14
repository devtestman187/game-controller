// ignore_for_file: implementation_imports
import 'dart:math' as math;

import 'package:controller/src/gyro.dart';
import 'package:controller/src/host/host_games.dart';
import 'package:controller/src/layout.dart' show phonePxPerMm;
import 'package:controller/src/layout_corner.dart' show cornerRect, padLayoutClear;
import 'package:controller/src/providers.dart' show padProvider;
import 'package:controller/src/split_halves.dart' show splitHalvesProvider;
import 'package:controller/src/ui/controller_screen.dart' show ControllerScreen;
import 'package:controller/src/ui/joined_view.dart' show leftPadRects, rightPadRects;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart' show ProviderScope;
import 'package:flutter_test/flutter_test.dart';
import 'package:game_kit/game_kit.dart';
import 'package:party_host/party_host.dart' show ToyBoardTime, ToyLook, ToyLookScope, ToyPalette, ToyTime;
import 'package:party_host/src/ui/rally_game_screen.dart';
import 'package:protocol/protocol.dart' show ControllerButton;
import 'package:rally_game/rally_game.dart';

import 'support/host_app.dart';
import 'support/pump_app.dart';
import 'support/test_font.dart';

/// The wind-up rally on the host's own phone, through the real host app (batch 6, slice 6G): the race screen at the two
/// landscape phone sizes after a few seconds of racing. The pads fill the screen's height under each thumb, so the camera's
/// free area is the column between them. Measured in screen px: the track and cars are painted at a readable scale, the own
/// car stays inside the free area and clear of every pad, the drift bar is on screen, and the LAP and place pills, the
/// mini-map and the toasts overlap no pad and no readout.
const _sizes = <Size>[Size(844, 390), Size(640, 360)];

/// One tile of the board must be at least this wide on the screen (px) for the car to be readable.
const _minTilePx = 40.0;

/// The car's half width and half height on the screen, in tiles of its width: a car is about 0.6 of a tile wide.
const _carHalfW = 0.3;
const _carHalfH = 0.2;

/// The wider of two rects ([a] may be none).
Rect _wider(Rect? a, Rect b) => a == null || b.width > a.width ? b : a;

Rect _global(RenderBox box, Rect local) =>
    Rect.fromPoints(box.localToGlobal(local.topLeft), box.localToGlobal(local.bottomRight));

/// The WCAG 2 contrast ratio of [a] against [b].
double _contrast(Color a, Color b) {
  double lin(double c) => c <= 0.03928 ? c / 12.92 : math.pow((c + 0.055) / 1.055, 2.4).toDouble();
  double lum(Color c) => 0.2126 * lin(c.r) + 0.7152 * lin(c.g) + 0.0722 * lin(c.b);
  final hi = math.max(lum(a), lum(b));
  final lo = math.min(lum(a), lum(b));
  return (hi + 0.05) / (lo + 0.05);
}

/// The drift bar must be at least this tall on the screen (logical px), the readability standard's floor.
const _minDriftBarPx = 10.0;

RallyView _view({double lastCall = 0, double time = 12, double charge = 0}) {
  final slots = [for (var i = 1; i <= 4; i++) RallySlot('p$i', SlotKind.phone)];
  final base = RallySim(track: RallyTrack.loopA, slots: slots).view;
  final cars = [
    for (final c in base.cars)
      c.id != 'p3'
          ? c
          : RallyCarView(
              id: c.id,
              x: c.x,
              y: c.y,
              heading: c.heading,
              speed: c.speed,
              driftTier: c.driftTier,
              boostRemaining: c.boostRemaining,
              progress: c.progress,
              lap: c.lap,
              place: c.place,
              kind: c.kind,
              driftCharge: charge,
            ),
  ];
  return RallyView(track: base.track, time: time, cars: cars, laps: base.laps, lastCallRemaining: lastCall);
}

void main() {
  setUpAll(loadHostFonts);
  setUpAll(loadPuzzles);
  setUpAll(loadIconFont);

  // The face square is a readout rect only while a face button is shown.
  for (final size in _sizes) {
    test(
      'rightPadRects ${size.width.toInt()}x${size.height.toInt()}: the face square leaves the rects when all four buttons are hidden',
      () {
        final square = padLayoutClear(size).faceButtons;
        final corner = cornerRect(size);
        final shown = rightPadRects(size, mode: PadMode.halves, mm: phonePxPerMm);
        expect(shown, [square, corner], reason: 'a shown face button keeps the square');
        expect(rightPadRects(size, mode: PadMode.halves, mm: phonePxPerMm), [
          square,
          corner,
        ], reason: 'the default is unchanged');
        final hidden = rightPadRects(size, mode: PadMode.halves, mm: phonePxPerMm, faceHidden: true);
        expect(hidden, [corner], reason: 'only the top bar corner is left');
        expect(rightPadRects(size, mode: PadMode.halves, mm: phonePxPerMm, split: true), [
          corner,
        ], reason: 'split: the right pad is a pad (leftPadRects), and no face square is drawn');
      },
    );
  }

  // The split: one pad at each edge, the same size, the right one mirrored; the face square and the readouts as before.
  test('leftPadRects split: 844x390 and 640x360 have a pad at each edge, mirrored, clear of the top bar corner', () {
    expect(leftPadRects(const Size(844, 390), mode: PadMode.halves, mm: phonePxPerMm, split: true), const [
      Rect.fromLTRB(24, 56, 181.5, 374),
      Rect.fromLTRB(662.5, 56, 820, 374),
    ]);
    expect(leftPadRects(const Size(640, 360), mode: PadMode.halves, mm: phonePxPerMm, split: true), const [
      Rect.fromLTRB(24, 56, 130.5, 344),
      Rect.fromLTRB(509.5, 56, 616, 344),
    ]);
    // Not a landscape screen, or not halves mode: today's rects.
    expect(
      leftPadRects(const Size(390, 844), mode: PadMode.halves, mm: phonePxPerMm, split: true),
      leftPadRects(const Size(390, 844), mode: PadMode.halves, mm: phonePxPerMm),
    );
    expect(
      leftPadRects(const Size(844, 390), mode: PadMode.dpad, mm: phonePxPerMm, split: true),
      leftPadRects(const Size(844, 390), mode: PadMode.dpad, mm: phonePxPerMm),
    );
  });

  // A toast is up in the landscape HUD: with the real halves pad rects, it stays in the column between the pads.
  // Both boards (L3b-5). The race through the real host app below takes its board time from the app, not from here.
  for (final (board, size) in [
    for (final b in ToyTime.values)
      for (final s in _sizes) (b, s),
  ]) {
    testWidgets(
      'landscape ${size.width.toInt()}x${size.height.toInt()} on the ${board.name} board: a toast overlaps no pad and no readout',
      (tester) async {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final pads = leftPadRects(size, mode: PadMode.halves, mm: phonePxPerMm, split: true);
        // The rally hides all four face buttons, so the face square is no readout.
        final huds = rightPadRects(size, mode: PadMode.halves, mm: phonePxPerMm, faceHidden: true, split: true);
        final ViewContext ctx = (
          roster: {for (var i = 1; i <= 4; i++) 'p$i': (number: i, name: 'Player $i')},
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
        await frame(_view());
        await frame(_view(lastCall: 5, time: 12.1));
        await tester.pump(const Duration(milliseconds: 50));
        expect(find.byKey(const ValueKey('toast-0')), findsOneWidget, reason: 'a toast is up');
        expect(find.byKey(const Key('statusProgress')), findsOneWidget, reason: 'the drift bar is up');
        final screen = Offset.zero & size;
        // The drift bar is a real bar at 0 charge: an outlined track at least 10 px tall, not a thin line.
        final bar = tester.getRect(find.byKey(const Key('statusProgress')));
        expect(bar.height, greaterThanOrEqualTo(_minDriftBarPx), reason: 'drift bar $bar at 0 charge');
        // Half charged, the filled part stands out from the track by 3:1.
        await frame(_view(lastCall: 5, time: 12.2, charge: 0.5));
        await tester.pump(const Duration(milliseconds: 50));
        final track = tester.widget<DecoratedBox>(find.byKey(const Key('statusProgress'))).decoration as BoxDecoration;
        final fill = tester.widget<ColoredBox>(
          find.descendant(of: find.byKey(const Key('statusProgress')), matching: find.byType(ColoredBox)),
        );
        final ratio = _contrast(fill.color, track.color!);
        expect(ratio, greaterThanOrEqualTo(3.0), reason: 'drift fill vs track ${ratio.toStringAsFixed(2)}:1');
        for (final key in ['phone-lap-pill', 'phone-place-pill', 'toast-0', 'phone-minimap', 'statusProgress']) {
          final r = tester.getRect(find.byKey(ValueKey(key)));
          expect(
            screen.inflate(0.5).contains(r.topLeft) && screen.inflate(0.5).contains(r.bottomRight),
            isTrue,
            reason: '$key $r off the screen',
          );
          for (final p in [...pads, ...huds]) {
            expect(p.overlaps(r), isFalse, reason: '$key $r over the pad or readout $p');
          }
        }
      },
    );
  }

  for (final screen in _sizes) {
    final label = '${screen.width.toInt()}x${screen.height.toInt()}';
    testWidgets('host phone race screen at $label: board painted, car in the free area, readouts clear of the pads', (
      tester,
    ) async {
      await pumpHostApp(tester, screen: screen);
      final host = await enterHostMode(tester);
      final id = ownClientOf(host).identity.controllerId;
      tester
          .state<NavigatorState>(find.descendant(of: find.byType(HostGames), matching: find.byType(Navigator)).first)
          .push(MaterialPageRoute<void>(builder: (_) => const RallyGameScreen(laps: 3)));
      await settle(tester);
      await tester.tap(find.byKey(const Key('rallyStart')));
      await tester.pump();

      final failures = <String>[];
      var frames = 0;
      var simTime = 0.0;
      var steps = 0;
      var sawToast = false;
      var tapped = false;
      var sawResults = false;
      var maxOffPct = 0.0;
      var maxOffPctBefore14 = 0.0;
      Rect? lastFree;
      // Race on past 14 s until the race reaches its results (the split is read there), within the step cap.
      while ((simTime < 14 || !sawResults) && steps < 4000) {
        final boards = find.byType(RallyBoard);
        if (boards.evaluate().isNotEmpty) {
          final board = tester.widget<RallyBoard>(boards.first);
          final view = board.frame.view;
          simTime = view.time;
          // A weaving thumb: left for a second, right for the next.
          ownClientOf(host).sendInput({}, dx: (simTime.floor().isEven ? 1 : -1));
          if (view.phase == RallyPhase.finished && !sawResults) {
            // The results keep the split: the pads stay at the edges after the race ends.
            sawResults = true;
            final c = ProviderScope.containerOf(tester.element(find.byType(ControllerScreen).first));
            if (!c.read(splitHalvesProvider)) failures.add('t=$simTime split is off at the results');
            debugPrint('RESULTS $label split=${c.read(splitHalvesProvider)} simTime=$simTime');
          }
          if (view.phase == RallyPhase.racing && simTime > 4 && steps % 8 == 0) {
            frames++;
            // The own phone is in halves mode with the split on: the pads sit at the two edges for the whole race.
            final splitNow = ProviderScope.containerOf(tester.element(find.byType(ControllerScreen).first));
            if (!splitNow.read(splitHalvesProvider)) failures.add('t=$simTime split is off during the race');
            final box = tester.renderObject<RenderBox>(boards.first);
            final ctx = board.context;
            final pads = [
              for (final r in [...ctx.padRects, ...ctx.hudRects]) _global(box, r),
            ];
            final painter = tester
                .widgetList<CustomPaint>(find.descendant(of: boards.first, matching: find.byType(CustomPaint)))
                .map((p) => p.painter)
                .whereType<RallyBoardPainter>()
                .first;
            final scale = box.size.width / screen.width;
            final stage = painter.stageFor(box.size);
            final own = view.cars.firstWhere((c) => c.id == id);
            // (a) the board is painted large enough to read, and the own car sits inside the free area, clear of the pads.
            final tile = stage.tileWidth / scale;
            if (tile < _minTilePx) {
              failures.add('t=$simTime tile ${tile.toStringAsFixed(1)} px wide, under $_minTilePx');
            }
            if (view.cars.isEmpty) failures.add('t=$simTime no cars to paint');
            final at = stage.project(own.x, own.y);
            final carLocal = Rect.fromCenter(
              center: at,
              width: 2 * _carHalfW * stage.tileWidth,
              height: 2 * _carHalfH * stage.tileWidth,
            );
            final car = _global(box, carLocal);
            final free = _global(box, rallyFreeArea(box.size, ctx.padRects, ctx.hudRects));
            if (!free.inflate(0.5).contains(car.topLeft) || !free.inflate(0.5).contains(car.bottomRight)) {
              failures.add('t=$simTime own car $car outside the free area $free');
            }
            for (final p in pads) {
              if (p.overlaps(car)) failures.add('t=$simTime own car $car over the pad $p');
            }
            // The two pads sit on the two sides of the screen; the free area is the column between them.
            lastFree = free;
            final padRects = [for (final r in ctx.padRects) _global(box, r)];
            final leftPad = padRects.where((r) => r.center.dx < screen.width / 2).fold<Rect?>(null, _wider);
            final rightPad = padRects.where((r) => r.center.dx >= screen.width / 2).fold<Rect?>(null, _wider);
            if (leftPad == null || rightPad == null) {
              failures.add('t=$simTime pads $padRects: one side has none');
            } else {
              if ((free.left - leftPad.right).abs() > 1 || (free.right - rightPad.left).abs() > 1) {
                failures.add('t=$simTime free area $free is not the column ${leftPad.right} to ${rightPad.left}');
              }
              if ((screen.width - rightPad.right - leftPad.left).abs() > 0.5) {
                failures.add('t=$simTime right pad $rightPad is not the left pad $leftPad mirrored');
              }
              if ((rightPad.width - leftPad.width).abs() > 0.5 || (rightPad.height - leftPad.height).abs() > 0.5) {
                failures.add('t=$simTime the pads differ in size: $leftPad, $rightPad');
              }
              // The split: the left pad sits at the left edge (margin 24, as leftPadRects pins), the right one at the right.
              if ((leftPad.left - 24).abs() > 1 || (screen.width - rightPad.right - 24).abs() > 1) {
                failures.add('t=$simTime pads $leftPad, $rightPad are not at the screen edges');
              }
            }
            final topBar = _global(box, cornerRect(Size(screen.width, screen.height)));
            for (final p in padRects) {
              if (p.overlaps(topBar)) failures.add('t=$simTime pad $p over the top bar $topBar');
            }
            // The own car is centered across it, within 12% of its width: the camera eases toward a point a little ahead
            // of the car, so a turn lags it a little (one tile is 22 to 26% of the free width on these phones, too loose).
            // Before 14 s of race time only; the camera lags on turns, so later the car must stay visible, away from the pads.
            final offCenter = (car.center.dx - free.center.dx).abs();
            if (offCenter / free.width * 100 > maxOffPct) maxOffPct = offCenter / free.width * 100;
            if (simTime < 14) {
              if (offCenter / free.width * 100 > maxOffPctBefore14) maxOffPctBefore14 = offCenter / free.width * 100;
              if (offCenter > 0.12 * free.width) {
                failures.add('t=$simTime own car ${car.center.dx} is off the free area middle ${free.center.dx}');
              }
            } else if (car.center.dx - free.left < 0.2 * free.width || free.right - car.center.dx < 0.2 * free.width) {
              failures.add(
                't=$simTime own car ${car.center.dx} is within 20% of the free area edge ${free.left}..${free.right}',
              );
            }
            // No face square and no summary text behind the race, and a tap where the square was sends no button.
            if (find.byKey(const Key('faceButtons')).evaluate().isNotEmpty) {
              failures.add('t=$simTime face square mounted');
            }
            if (find.byKey(const Key('inputSummary')).evaluate().isNotEmpty) {
              failures.add('t=$simTime summary text drawn');
            }
            if (!tapped) {
              tapped = true;
              // The right pad's right edge is the screen's right edge less the left pad's left margin, and a touch on each
              // pad steers its way (left -1, right +1).
              final left = tester.getRect(find.byKey(const Key('halvesLeft')));
              final right = tester.getRect(find.byKey(const Key('halvesRight')));
              if ((screen.width - right.right - left.left).abs() > 0.5) {
                failures.add(
                  't=$simTime right pad edge ${right.right} is not the screen ${screen.width} less ${left.left}',
                );
              }
              final container = ProviderScope.containerOf(tester.element(find.byType(ControllerScreen).first));
              for (final (pad, want) in [(left, -1), (right, 1)]) {
                final g = await tester.startGesture(pad.center);
                final got = container.read(padProvider).dx;
                if (got != want) failures.add('t=$simTime a touch on $pad sent $got, not $want');
                await g.up();
              }
              final g = await tester.startGesture(padLayoutClear(screen).faceButtons.center);
              final held = ProviderScope.containerOf(tester.element(find.byType(ControllerScreen).first))
                  .read(padProvider)
                  .buttons;
              if (held.any(
                (b) =>
                    const {ControllerButton.a, ControllerButton.b, ControllerButton.x, ControllerButton.y}.contains(b),
              )) {
                failures.add('t=$simTime a tap on the hidden square sent $held');
              }
              await g.up();
            }
            // (c) the pills, the map and the toasts keep clear of every pad and readout.
            final readouts = <String, Finder>{
              'lap': find.byKey(const ValueKey('phone-lap-pill')),
              'place': find.byKey(const ValueKey('phone-place-pill')),
              'map': find.byKey(const ValueKey('phone-minimap')),
              'drift': find.byKey(const Key('statusProgress')),
              for (var i = 0; i < 4; i++) 'toast$i': find.byKey(ValueKey('toast-$i')),
            };
            final seen = <String, Rect>{};
            for (final MapEntry(key: name, value: finder) in readouts.entries) {
              if (finder.evaluate().isEmpty) {
                if (!name.startsWith('toast')) failures.add('t=$simTime $name is not on screen');
                continue;
              }
              if (name.startsWith('toast')) sawToast = true;
              final r = tester.getRect(finder);
              for (final p in pads) {
                if (p.overlaps(r)) failures.add('t=$simTime $name $r over the pad or readout $p');
              }
              for (final MapEntry(key: other, value: o) in seen.entries) {
                if (o.overlaps(r)) failures.add('t=$simTime $name $r over $other $o');
              }
              seen[name] = r;
              // The mini-map is in the top-right quarter of the free area, the drift bar a real bar.
              if (name == 'map' &&
                  !(r.center.dx >= free.center.dx &&
                      r.center.dy <= free.center.dy &&
                      r.right <= free.right + 0.5 &&
                      r.top >= free.top - 0.5)) {
                failures.add('t=$simTime map $r is not in the top-right quarter of $free');
              }
              if (name == 'drift' && r.height < _minDriftBarPx) {
                failures.add('t=$simTime drift bar $r under $_minDriftBarPx px tall');
              }
              if (r.left < -0.5 || r.top < -0.5 || r.right > screen.width + 0.5 || r.bottom > screen.height + 0.5) {
                failures.add('t=$simTime $name $r off the screen');
              }
            }
            // (b) the drift bar is on this phone's own controller.
            if (find.byKey(const Key('statusProgress')).evaluate().length != 1) {
              failures.add('t=$simTime no drift bar (statusProgress)');
            }
          }
        }
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 2)));
        await tester.pump(const Duration(milliseconds: 33));
        steps++;
      }
      debugPrint('MEASURE $label frames=$frames simTime=$simTime sawToast=$sawToast free=$lastFree');
      debugPrint(
        'OFFCENTER $label before14=${maxOffPctBefore14.toStringAsFixed(2)}% max=${maxOffPct.toStringAsFixed(2)}% of the free width',
      );
      expect(sawResults, isTrue, reason: 'the race reached its results within the step cap');
      expect(frames, greaterThan(10), reason: 'the race ran long enough to measure');
      expect(failures.take(8).toList(), isEmpty, reason: '${failures.length} faults at $label');
      await tester.runAsync(host.dispose);
    });
  }
}
