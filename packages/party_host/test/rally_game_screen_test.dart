import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game_kit/game_kit.dart';
import 'package:party_host/party_host.dart' show lookSettingsProvider, rallyArtLoaderProvider, rallyArtProvider;
import 'package:party_host/src/night/night_settings.dart';
import 'package:party_host/src/night/variant.dart';
import 'package:party_host/src/providers.dart';
import 'package:party_host/src/ui/game_screen.dart';
import 'package:party_host/src/ui/pause_menu.dart';
import 'package:party_host/src/ui/rally_game_screen.dart';
import 'package:party_host/src/ui/variant_round.dart';
import 'package:rally_game/rally_game.dart';
import 'package:toy_look/toy_look.dart';

import 'support/host_harness.dart';

void main() {
  test('the helper opens the rally screen for Wind-Up Rally and the Arena for the Bumper Round', () {
    expect(openVariantRound(VariantGame.windUpRally), isA<RallyGameScreen>());
    expect(openVariantRound(VariantGame.bumperRound), isA<GameScreen>());
  });

  test('the helper hands the night settings to the rally screen', () {
    const settings = NightSettings(rallyLaps: 4, steeringHelp: RallySteeringHelp.strong, timerScale: 2.0);
    final screen = openVariantRound(VariantGame.windUpRally, settings: settings) as RallyGameScreen;
    expect(screen.laps, 4);
    expect(screen.help, SteeringHelp.strong);
    expect(screen.timerScale, 2.0);
    expect(screen.drift, DriftTiming.normal, reason: 'the night default is Normal');
  });

  test('the helper hands the Drift choice to the rally screen', () {
    final expected = {
      RallyDrift.quick: DriftTiming.quick,
      RallyDrift.normal: DriftTiming.normal,
      RallyDrift.slow: DriftTiming.slow,
    };
    for (final entry in expected.entries) {
      final screen =
          openVariantRound(VariantGame.windUpRally, settings: NightSettings(drift: entry.key)) as RallyGameScreen;
      expect(screen.drift, entry.value, reason: entry.key.name);
    }
  });

  test('the helper hands the Car speed choice to the rally screen, 1x by default', () {
    expect((openVariantRound(VariantGame.windUpRally) as RallyGameScreen).speed, 1.0);
    final fast =
        openVariantRound(VariantGame.windUpRally, settings: const NightSettings(rallySpeed: 2.0)) as RallyGameScreen;
    expect(fast.speed, 2.0);
  });

  test('the helper hands the top Car speed, 5x, to the rally screen', () {
    final top =
        openVariantRound(VariantGame.windUpRally, settings: const NightSettings(rallySpeed: 5.0)) as RallyGameScreen;
    expect(top.speed, 5.0);
  });

  /// The context the rally screen gives its board once the race has started.
  Future<ViewContext> startedContext(WidgetTester tester, List<Override> overrides) async {
    await pumpHost(tester, screen: const RallyGameScreen(laps: 3, timerScale: 0.02), overrides: overrides);
    await tester.tap(find.byKey(const Key('rallyStart')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    return tester.widget<RallyBoard>(find.byType(RallyBoard)).context;
  }

  testWidgets('a phone host that plays here gives the view its own car and pad rects', (tester) async {
    final context = await startedContext(tester, [
      ownPlayerIdProvider.overrideWithValue('p-own'),
      wholeMatchProvider.overrideWithValue(false),
      hostPadProvider.overrideWithValue((
        pxPerMm: 6.0,
        rects: (Size box) => [Rect.fromLTWH(5, box.height - 100, 120, 100)],
        hudRects: (Size box) => [Rect.fromLTWH(0, 0, box.width, 30)],
      )),
    ]);
    expect(context.playerId, 'p-own');
    expect(context.wholeMatch, isFalse);
    expect(context.padRects, hasLength(1));
    expect(context.padRects.single.width, 120);
    expect(context.hudRects, hasLength(1));
    expect(context.hudRects.single.height, 30);
    expect(context.pxPerMm, 6.0);
  });

  /// The board's painter in the started race: the camera it aims and the view it draws.
  RallyBoardPainter boardPainter(WidgetTester tester) => [
    for (final w in tester.widgetList(find.byType(CustomPaint)))
      if (w is CustomPaint && w.painter is RallyBoardPainter) w.painter! as RallyBoardPainter,
  ].single;

  testWidgets('the rally screen hands its board the art of the New look, and none while it is off', (tester) async {
    await startedContext(tester, [
      rallyArtLoaderProvider.overrideWithValue(
        () async => RallyArt(
          scenery: RallySpriteSet(day: const {}, night: const {}, tilePx: 384),
        ),
      ),
    ]);
    expect(boardPainter(tester).art, isNull, reason: 'the switch is off by default');
    final container = ProviderScope.containerOf(tester.element(find.byType(RallyBoard)));
    container.read(lookSettingsProvider.notifier).setNewLook(true);
    await tester.runAsync(() => container.read(rallyArtProvider.future));
    await tester.pump();
    expect(boardPainter(tester).art, isNotNull, reason: 'the scope around the host view hands over the art');
    container.read(lookSettingsProvider.notifier).setNewLook(false);
    await tester.pump();
    await tester.pump();
    expect(boardPainter(tester).art, isNull);
  });

  testWidgets('a phone host that plays here follows its own car, not the whole-board fit', (tester) async {
    await startedContext(tester, [
      ownPlayerIdProvider.overrideWithValue('p1'),
      wholeMatchProvider.overrideWithValue(false),
    ]);
    final painter = boardPainter(tester);
    expect(painter.cameraFocus, isNotNull, reason: 'the follow camera aims at the own car');
    final own = painter.view.cars.singleWhere((c) => c.id == 'p1');
    final box = tester.getSize(find.byType(RallyBoard));
    final at = painter.stageFor(box).project(own.x, own.y);
    expect(at.dx, inInclusiveRange(box.width * 0.25, box.width * 0.75), reason: 'the own car is drawn near the middle');
  });

  testWidgets('a tablet host keeps the whole-board fit', (tester) async {
    final context = await startedContext(tester, [
      ownPlayerIdProvider.overrideWithValue('p-own'),
      wholeMatchProvider.overrideWithValue(true),
    ]);
    expect(context.wholeMatch, isTrue);
    expect(context.padRects, isEmpty);
    expect(context.hudRects, isEmpty);
  });

  testWidgets('a phone host that does not play here has no own car', (tester) async {
    final context = await startedContext(tester, [wholeMatchProvider.overrideWithValue(false)]);
    expect(context.playerId, isNull);
  });

  /// Mounts the rally screen under a [ToyBoardTime] that follows [time] (lighting standard T2).
  Future<void> pumpUnderTime(WidgetTester tester, ValueNotifier<ToyTime> time) => pumpHost(
    tester,
    screen: ValueListenableBuilder<ToyTime>(
      valueListenable: time,
      builder: (context, value, child) => ToyBoardTime(time: value, child: child!),
      child: const RallyGameScreen(laps: 3, timerScale: 0.02),
    ),
  );

  testWidgets('a round started in a day slot draws the day board, from the host screen down', (tester) async {
    await pumpUnderTime(tester, ValueNotifier(ToyTime.day));
    await tester.tap(find.byKey(const Key('rallyStart')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(boardPainter(tester).daylight, isTrue);
  });

  testWidgets('a round started at night draws the night board', (tester) async {
    await pumpUnderTime(tester, ValueNotifier(ToyTime.night));
    await tester.tap(find.byKey(const Key('rallyStart')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(boardPainter(tester).daylight, isFalse);
  });

  testWidgets('flipping the board time mid-race and on the results card leaves the board as it was', (tester) async {
    final time = ValueNotifier(ToyTime.day);
    await pumpUnderTime(tester, time);
    await tester.tap(find.byKey(const Key('rallyStart')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    time.value = ToyTime.night;
    await tester.pump(const Duration(milliseconds: 50));
    expect(boardPainter(tester).daylight, isTrue, reason: 'mid-race');
    for (var i = 0; i < 200; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(find.byKey(const Key('rallyResults')), findsOneWidget);
    time.value = ToyTime.day;
    await tester.pump(const Duration(milliseconds: 50));
    time.value = ToyTime.night;
    await tester.pump(const Duration(milliseconds: 50));
    expect(boardPainter(tester).daylight, isTrue, reason: 'on the results card');
  });

  testWidgets('a race runs from the waiting card to its results card', (tester) async {
    // A short hard stop, so the scripted race ends on its own.
    await pumpHost(tester, screen: const RallyGameScreen(laps: 3, timerScale: 0.02));
    expect(find.text('Wind-Up Rally'), findsOneWidget);
    expect(find.byKey(const Key('rallyField')), findsNothing);
    await tester.tap(find.byKey(const Key('rallyStart')));
    await tester.pump();
    expect(find.byKey(const Key('rallyField')), findsOneWidget);
    for (var i = 0; i < 200; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(find.byKey(const Key('rallyResults')), findsOneWidget);
    expect(find.byKey(const Key('winnerBanner')), findsOneWidget);
    expect(find.textContaining('wins!'), findsOneWidget);
    expect(find.byKey(const Key('rallyAgain')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a phone host shows one countdown: no Get ready card, and the race starts about 3 s after Start', (
    tester,
  ) async {
    // The phone host asks for the 3 s "Get ready" beat; the rally's own 3-2-Go is the only countdown it should show.
    await pumpHost(
      tester,
      screen: const RallyGameScreen(laps: 3),
      overrides: [readyCountdownProvider.overrideWithValue(Pausable.ready)],
    );
    await tester.tap(find.byKey(const Key('rallyStart')));
    await tester.pump();
    expect(find.byKey(const Key('getReady')), findsNothing, reason: 'no ReadyCard over the race');

    for (var i = 0; i < 125; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    expect(boardPainter(tester).view.phase, RallyPhase.countdown, reason: 'still counting down at 2 s');

    for (var i = 0; i < 125; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    expect(boardPainter(tester).view.phase, RallyPhase.racing, reason: 'the race has started by 4 s, not about 6 s');
  });

  testWidgets('the rally screen hands its Car speed to the host view, 2x as set', (tester) async {
    await pumpHost(tester, screen: const RallyGameScreen(laps: 3, speed: 2.0));
    await tester.tap(find.byKey(const Key('rallyStart')));
    await tester.pump();
    expect(tester.widget<RallyHostView>(find.byType(RallyHostView)).speed, 2.0);
  });

  testWidgets('the rally screen hands its Car speed to the host view at the top, 5x', (tester) async {
    await pumpHost(tester, screen: const RallyGameScreen(laps: 3, speed: 5.0));
    await tester.tap(find.byKey(const Key('rallyStart')));
    await tester.pump();
    expect(tester.widget<RallyHostView>(find.byType(RallyHostView)).speed, 5.0);
  });

  testWidgets('the rally screen gives the host view 1x Car speed by default', (tester) async {
    await pumpHost(tester, screen: const RallyGameScreen(laps: 3));
    await tester.tap(find.byKey(const Key('rallyStart')));
    await tester.pump();
    expect(tester.widget<RallyHostView>(find.byType(RallyHostView)).speed, 1.0);
  });

  test('the helper hands the Car size choice to the rally screen, 100% by default', () {
    expect((openVariantRound(VariantGame.windUpRally) as RallyGameScreen).carSize, 1.0);
    final small =
        openVariantRound(VariantGame.windUpRally, settings: const NightSettings(rallyCarSize: 0.5)) as RallyGameScreen;
    expect(small.carSize, 0.5);
  });

  testWidgets('the rally screen hands its Car size to the host view, 50% as set', (tester) async {
    await pumpHost(tester, screen: const RallyGameScreen(laps: 3, carSize: 0.5));
    await tester.tap(find.byKey(const Key('rallyStart')));
    await tester.pump();
    expect(tester.widget<RallyHostView>(find.byType(RallyHostView)).carSize, 0.5);
  });

  testWidgets('the rally screen gives the host view 100% Car size by default', (tester) async {
    await pumpHost(tester, screen: const RallyGameScreen(laps: 3));
    await tester.tap(find.byKey(const Key('rallyStart')));
    await tester.pump();
    expect(tester.widget<RallyHostView>(find.byType(RallyHostView)).carSize, 1.0);
  });
}
