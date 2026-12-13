import 'package:connection/connection.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/party_host.dart';
import 'package:party_host/src/city/city_demo_snapshot.dart';
import 'package:party_host/src/city/stop_cards.dart' show stopBuildId, stopCards;
import 'package:party_host/src/city/stubs.dart';
import 'package:party_host/src/night/city_night_provider.dart';
import 'package:party_host/src/night/night_settings.dart';
import 'package:party_host/src/ui/host_map_home.dart';
import 'package:party_host/src/ui/map_home_stage.dart';
import 'package:party_host/src/ui/map_home_stop.dart';
import 'package:protocol/protocol.dart' show ChoiceShop;

import '../../support/host_harness.dart';
import '../../support/night_harness.dart';

void _pick(String id) {}
void _step(String id, int delta) {}
void _noop() {}

const _roster = [GamePlayer(id: 'p1', number: 1, nickname: 'Ann'), GamePlayer(id: 'p2', number: 2, nickname: 'Bo')];

/// Pumps [screen] with a running City Rush night under the Look [choice] and the Map setting [mapTime], plays [rounds]
/// rounds in it, and returns the daylight flag of the one map the screen draws.
Future<bool> _daylight(
  WidgetTester tester, {
  required Widget screen,
  required LookChoice choice,
  required MapTime mapTime,
  required int rounds,
}) async {
  await pumpHost(tester, screen: screen, overrides: [gamePlayersProvider.overrideWith(TestRoster.new)]);
  final container = appContainer(tester);
  (container.read(gamePlayersProvider.notifier) as TestRoster).put(_roster);
  container.read(lookSettingsProvider.notifier).setChoice(choice);
  container.read(lookSettingsProvider.notifier).setMapTime(mapTime);
  container.read(partyNightProvider.notifier).start(length: NightLength.five, awards: threeAwards);
  container.read(cityNightProvider.notifier).start(
    const NightSettings(length: NightLength.five, cityRush: true),
    const ['p1', 'p2'],
  );
  final night = container.read(cityNightProvider)!;
  for (var i = 0; i < rounds; i++) {
    night.applyRound(const StubRoundPlacing());
  }
  container.read(cityNightProvider.notifier).commit();
  await tester.pumpAndSettle();
  return tester.widget<CityMapView>(find.byType(CityMapView)).daylight;
}

/// The stage while the stop's reveal plays (no tiles to show, so the map is the board before the stop).
Widget _revealStage() => MapHomeStage(
  stop: MapHomeStop(
    game: 1,
    secondsLeft: 0,
    totalSeconds: 40,
    lockedIds: const {},
    seatCount: 2,
    isReveal: true,
    before: cityDemoSnapshot(),
    revealSteps: const [],
  ),
);

void main() {
  group('site 1: the stop reveal shows the coming game (index gamesPlayed)', () {
    Future<bool> reveal(WidgetTester t, LookChoice c, MapTime m, int rounds) =>
        _daylight(t, screen: _revealStage(), choice: c, mapTime: m, rounds: rounds);

    testWidgets('Day gives a day board', (tester) async {
      expect(await reveal(tester, LookChoice.night, MapTime.day, 1), isTrue);
    });

    testWidgets('Night gives a night board', (tester) async {
      expect(await reveal(tester, LookChoice.sunny, MapTime.night, 1), isFalse);
    });

    testWidgets('Mix after round 1 under a Sunny start shows the coming game 1, a night board', (tester) async {
      expect(await reveal(tester, LookChoice.sunny, MapTime.mix, 1), isFalse);
    });

    testWidgets('Mix after round 2 under a Sunny start shows the coming game 2, a day board', (tester) async {
      expect(await reveal(tester, LookChoice.sunny, MapTime.mix, 2), isTrue);
    });

    testWidgets('Mix after round 1 under a Night start shows the coming game 1, a day board', (tester) async {
      expect(await reveal(tester, LookChoice.night, MapTime.mix, 1), isTrue);
    });
  });

  group('the reveal and the host map home draw one time (the coming game)', () {
    for (final (choice, label) in [(LookChoice.sunny, 'Sunny'), (LookChoice.night, 'Night')]) {
      for (var rounds = 1; rounds <= 3; rounds++) {
        testWidgets('$label start, Mix after $rounds round(s): the reveal matches the host map home', (tester) async {
          final reveal = await _daylight(
            tester,
            screen: _revealStage(),
            choice: choice,
            mapTime: MapTime.mix,
            rounds: rounds,
          );
          final home = await _daylight(
            tester,
            screen: const HostMapHome(wayOn: null),
            choice: choice,
            mapTime: MapTime.mix,
            rounds: rounds,
          );
          expect(reveal, home);
        });
      }
    }
  });

  testWidgets('the shared map shop body draws the daylight flag it is given', (tester) async {
    for (final day in [true, false]) {
      await tester.pumpWidget(
        ToyLookScope(
          look: ToyLook.build(palette: ToyPalette.sunny, tv: false),
          child: MaterialApp(
            home: Scaffold(
              body: MapShopBody(
                snapshot: cityDemoSnapshot(),
                me: 'me',
                ownColor: null,
                pillText: 'Test',
                daylight: day,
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
      expect(tester.widget<CityMapView>(find.byType(CityMapView)).daylight, day);
    }
  });

  group('site 3: the host phone map home shows the coming game (index gamesPlayed)', () {
    Future<bool> home(WidgetTester t, LookChoice c, MapTime m, int rounds) =>
        _daylight(t, screen: const HostMapHome(wayOn: null), choice: c, mapTime: m, rounds: rounds);

    testWidgets('Day gives a day board', (tester) async {
      expect(await home(tester, LookChoice.night, MapTime.day, 1), isTrue);
    });

    testWidgets('Night gives a night board', (tester) async {
      expect(await home(tester, LookChoice.sunny, MapTime.night, 1), isFalse);
    });

    testWidgets('Mix after round 1 shows the coming game 1, a day board under a Night start', (tester) async {
      expect(await home(tester, LookChoice.night, MapTime.mix, 1), isTrue);
    });

    testWidgets('Mix after round 1 shows the coming game 1, a night board under a Sunny start', (tester) async {
      expect(await home(tester, LookChoice.sunny, MapTime.mix, 1), isFalse);
    });
  });
}
