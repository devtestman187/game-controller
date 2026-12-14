// ignore_for_file: avoid_print
import 'package:connection/connection.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/party_host.dart';
import 'package:party_host/src/city/art/city_painter.dart';
import 'package:party_host/src/city/city_demo_snapshot.dart';
import 'package:party_host/src/city/city_snapshot.dart';
import 'package:party_host/src/city/stop_cards.dart' show stopBuildId, stopCards;
import 'package:party_host/src/city/stubs.dart';
import 'package:party_host/src/night/city_night_provider.dart';
import 'package:party_host/src/night/night_settings.dart';
import 'package:party_host/src/night/opening_plan.dart';
import 'package:party_host/src/title/title_clock.dart';
import 'package:party_host/src/ui/map_home_stage.dart';
import 'package:party_host/src/ui/map_home_stop.dart';
import 'package:party_host/src/ui/opening_screen.dart';
import 'package:protocol/protocol.dart' show ChoiceShop;

import '../support/all_looks.dart';
import '../support/dark_share_support.dart';
import '../support/host_harness.dart';
import '../support/night_harness.dart';
import '../support/pixels.dart';
import 'art/city_art_support.dart';

/// Section 6 of docs/design/lighting.md, "the play area stays bright", on every City-family night screen: the Title, the
/// lobby, the opening (its first beat and its Bolts map), the map home, the shop and the stop reveal. Each is drawn at night
/// with the dusk tint on; under 5% of the board's pixels may be near black (relative luminance below 0.01), with the boxes
/// of texts and tokens left out. Each screen's measured share is printed.
///
/// The dusk itself is checked too: every board a night screen draws has its dusk on (the dusk is the screen's own board
/// time, never a separate switch), so a night screen that draws no tint fails here.

const _roster = [GamePlayer(id: 'p1', number: 1, nickname: 'Ann'), GamePlayer(id: 'p2', number: 2, nickname: 'Bo')];
final _origin = DateTime(2026, 12, 8, 12);

void _pick(String id) {}
void _step(String id, int delta) {}
void _noop() {}

/// Checks the screen on the test view: every board has its dusk on, and the dark share is under the limit.
Future<void> _expectBright(WidgetTester tester, String screen) async {
  final views = boardViews(tester);
  expect(views, isNotEmpty, reason: '$screen draws a board');
  final pixels = await screenPixels(tester);
  final result = measureDarkShare(pixels, boardRect(tester), textAndTokenBoxes(tester));
  final dusk = views.every((view) => view.dusk);
  print('dark share $screen (dusk ${dusk ? 'on' : 'off'}): $result');
  for (final view in views) {
    expect(view.daylight, isFalse, reason: '$screen is a night screen');
    expect(view.dusk, isTrue, reason: '$screen: a night board draws the dusk tint');
  }
  expect(result.share, lessThan(darkShareLimit), reason: '$screen: $result');
}

Future<void> _pumpNight(WidgetTester tester, Widget screen, MapTime time) async {
  await pumpHost(tester, screen: screen, overrides: [gamePlayersProvider.overrideWith(TestRoster.new)]);
  final container = appContainer(tester);
  (container.read(gamePlayersProvider.notifier) as TestRoster).put(_roster);
  container.read(lookSettingsProvider.notifier).setChoice(LookChoice.night);
  container.read(lookSettingsProvider.notifier).setMapTime(time);
  container.read(partyNightProvider.notifier).start(length: NightLength.five, awards: threeAwards);
  container.read(cityNightProvider.notifier).start(
    const NightSettings(length: NightLength.five, cityRush: true),
    const ['p1', 'p2'],
  );
  final night = container.read(cityNightProvider)!;
  night.applyRound(const StubRoundPlacing());
  container.read(cityNightProvider.notifier).commit();
  await tester.pumpAndSettle();
}

MapHomeStage _stage({required bool reveal}) => MapHomeStage(
  stop: MapHomeStop(
    game: 1,
    secondsLeft: 30,
    totalSeconds: 40,
    lockedIds: const {},
    seatCount: 2,
    isReveal: reveal,
    before: cityDemoSnapshot(),
    revealSteps: const [],
  ),
);

Future<void> _opening(WidgetTester tester, {required int nexts}) async {
  await pumpHost(
    tester,
    screen: Consumer(
      builder: (BuildContext context, WidgetRef ref, Widget? _) {
        final night = ref.watch(cityNightProvider);
        if (night == null) return const SizedBox();
        return OpeningScreen(
          plan: OpeningPlan.from(night: night, kids: false, long: true),
          snapshot: citySnapshot(night),
          nameOf: (id) => id,
        );
      },
    ),
  );
  final container = appContainer(tester);
  container.read(lookSettingsProvider.notifier).setChoice(LookChoice.night);
  container.read(lookSettingsProvider.notifier).setMapTime(MapTime.night);
  container.read(cityNightProvider.notifier).start(
    const NightSettings(length: NightLength.five, cityRush: true),
    const ['p1', 'p2'],
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 300));
  for (var i = 0; i < nexts; i++) {
    await tester.tap(find.byKey(const Key('openingNext')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
  }
  for (var i = 0; i < 4; i++) {
    await tester.pump(const Duration(seconds: 1));
  }
}

void main() {
  testWidgets('title: the night board stays bright', (tester) async {
    await pumpHostLook(
      tester,
      HostLook.tv,
      clock: () => DateTime(2026, 12, 8, 23),
      screen: const TitleScene(stage: TitleStage.home),
      stillSky: false,
      overrides: [
        titleClockProvider.overrideWithValue(() => _origin.subtract(const Duration(milliseconds: 500))),
        titleClockOriginProvider.overrideWithValue(_origin),
      ],
    );
    await tester.pump();
    final painter = tester
        .widgetList<CustomPaint>(find.descendant(of: find.byType(CityMapView), matching: find.byType(CustomPaint)))
        .map((paint) => paint.painter)
        .whereType<CityPainter>()
        .first;
    await untilBuilt(tester, painter.cache, tester.getSize(find.byType(CityMapView)), () {});
    await tester.pump(const Duration(seconds: 3));
    await _expectBright(tester, 'title');
  });

  testWidgets('lobby: the night board stays bright', (tester) async {
    await _pumpNight(tester, const NightLobbyScreen(), MapTime.night);
    await tester.pump(const Duration(milliseconds: 300));
    await _expectBright(tester, 'lobby');
  });

  testWidgets('opening: the first beat stays bright', (tester) async {
    await _opening(tester, nexts: 0);
    await _expectBright(tester, 'opening beat');
  });

  testWidgets('opening: the Bolts map stays bright', (tester) async {
    await _opening(tester, nexts: 3);
    await _expectBright(tester, 'opening bolts map');
  });

  testWidgets('map home: the night board stays bright', (tester) async {
    await _pumpNight(tester, _stage(reveal: false), MapTime.night);
    await _expectBright(tester, 'map home');
  });

  testWidgets('shop: the night board stays bright', (tester) async {
    tester.view.physicalSize = const Size(960, 540);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ToyLookScope(
        look: ToyLook.build(palette: ToyPalette.night, tv: false),
        child: MaterialApp(
          home: Scaffold(
            body: MapShopBody(
              snapshot: cityDemoSnapshot(),
              me: 'me',
              ownColor: null,
              pillText: 'Test',
              round: MapShopRound(
                cards: stopCards(bolts: 3, tileCost: 3, buildCap: 1, tilesLeft: 1, nextTileGated: false),
                pickedId: stopBuildId,
                count: 1,
                locked: false,
                isPaused: false,
                leftMs: () => 30000,
              ),
              shop: const ChoiceShop(bolts: 3, tilesBuilt: 0, roadLength: 4, tokenIndex: 0),
              actions: const MapShopActions(onPick: _pick, onStep: _step, onLock: _noop, onUndo: _noop),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    await _expectBright(tester, 'shop');
  });

  testWidgets('stop reveal: the night board stays bright', (tester) async {
    await _pumpNight(tester, _stage(reveal: true), MapTime.night);
    await _expectBright(tester, 'stop reveal');
  });
}
