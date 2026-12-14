// ignore_for_file: implementation_imports
import 'package:controller/src/gyro.dart';
import 'package:controller/src/host/host_games.dart';
import 'package:controller/src/layout.dart' show phonePxPerMm;
import 'package:controller/src/ui/joined_view.dart' show leftPadRects, rightPadRects;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game_kit/game_kit.dart';
import 'package:party_host/party_host.dart' show ToyLook, ToyLookScope, ToyPalette;
import 'package:party_host/src/ui/rally_game_screen.dart';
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

Rect _global(RenderBox box, Rect local) =>
    Rect.fromPoints(box.localToGlobal(local.topLeft), box.localToGlobal(local.bottomRight));

RallyView _view({double lastCall = 0, double time = 12}) {
  final slots = [for (var i = 1; i <= 4; i++) RallySlot('p$i', SlotKind.phone)];
  final base = RallySim(track: RallyTrack.loopA, slots: slots).view;
  return RallyView(track: base.track, time: time, cars: base.cars, laps: base.laps, lastCallRemaining: lastCall);
}

void main() {
  setUpAll(loadHostFonts);
  setUpAll(loadPuzzles);
  setUpAll(loadIconFont);

  // A toast is up in the landscape HUD: with the real halves pad rects, it stays in the column between the pads.
  for (final size in _sizes) {
    testWidgets('landscape ${size.width.toInt()}x${size.height.toInt()}: a toast overlaps no pad and no readout', (
      tester,
    ) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final pads = leftPadRects(size, mode: PadMode.halves, mm: phonePxPerMm);
      final huds = rightPadRects(size, mode: PadMode.halves, mm: phonePxPerMm);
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
      );
      await frame(_view());
      await frame(_view(lastCall: 5, time: 12.1));
      await tester.pump(const Duration(milliseconds: 50));
      expect(find.byKey(const ValueKey('toast-0')), findsOneWidget, reason: 'a toast is up');
      expect(find.byKey(const Key('statusProgress')), findsOneWidget, reason: 'the drift bar is up');
      final screen = Offset.zero & size;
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
    });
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
      while (simTime < 14 && steps < 1500) {
        final boards = find.byType(RallyBoard);
        if (boards.evaluate().isNotEmpty) {
          final board = tester.widget<RallyBoard>(boards.first);
          final view = board.frame.view;
          simTime = view.time;
          // A weaving thumb: left for a second, right for the next.
          ownClientOf(host).sendInput({}, dx: (simTime.floor().isEven ? 1 : -1));
          if (view.phase == RallyPhase.racing && simTime > 4 && steps % 8 == 0) {
            frames++;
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
            // (c) the pills, the map and the toasts keep clear of every pad and readout.
            final readouts = <String, Finder>{
              'lap': find.byKey(const ValueKey('phone-lap-pill')),
              'place': find.byKey(const ValueKey('phone-place-pill')),
              'map': find.byKey(const ValueKey('phone-minimap')),
              for (var i = 0; i < 4; i++) 'toast$i': find.byKey(ValueKey('toast-$i')),
            };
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
      debugPrint('MEASURE $label frames=$frames simTime=$simTime sawToast=$sawToast');
      expect(frames, greaterThan(10), reason: 'the race ran long enough to measure');
      expect(failures.take(8).toList(), isEmpty, reason: '${failures.length} faults at $label');
      await tester.runAsync(host.dispose);
    });
  }
}
