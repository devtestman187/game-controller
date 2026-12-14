// Board time follows a recorded round: a map screen that is already mounted draws the coming game's time as soon as
// the round is recorded, not only when the stop is committed (Dec 14 report, followups-2 slice D).
import 'package:connection/connection.dart' show GamePlayer;
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/party_host.dart' show gamePlayersProvider, partyNightProvider;
import 'package:party_host/src/city/art/city_map_view.dart';
import 'package:party_host/src/look_providers.dart' show lookSettingsProvider;
import 'package:party_host/src/look_settings.dart' show MapTime;
import 'package:party_host/src/night/city_night_provider.dart' show cityNightProvider;
import 'package:party_host/src/night/night_settings.dart' show NightSettings;
import 'package:party_host/src/night/night_state.dart' show NightLength;
import 'package:party_host/src/ui/map_home_stage.dart' show MapHomeStage;
import 'package:toy_look/toy_look.dart' show LookChoice;

import '../support/host_harness.dart';
import '../support/night_harness.dart';

const _players = [GamePlayer(id: 'p1', number: 1, nickname: 'P1'), GamePlayer(id: 'p2', number: 2, nickname: 'P2')];

/// Mounts the map home under Look Sunny and [mapTime] on a started City Rush night of two players.
Future<void> _mountNight(WidgetTester tester, {required MapTime mapTime}) async {
  await pumpHost(tester, screen: const MapHomeStage(), overrides: [gamePlayersProvider.overrideWith(TestRoster.new)]);
  final container = appContainer(tester);
  (container.read(gamePlayersProvider.notifier) as TestRoster).put(_players);
  container.read(lookSettingsProvider.notifier).setChoice(LookChoice.sunny);
  container.read(lookSettingsProvider.notifier).setMapTime(mapTime);
  container.read(partyNightProvider.notifier).start(length: NightLength.five, awards: threeAwards);
  container.read(cityNightProvider.notifier).start(
    const NightSettings(length: NightLength.five, cityRush: true),
    const ['p1', 'p2'],
  );
  await tester.pumpAndSettle();
}

/// The daylight flag of the one map the mounted screen draws.
bool _daylight(WidgetTester tester) => tester.widget<CityMapView>(find.byType(CityMapView)).daylight;

/// A round won by p1, recorded through the party night (the real entry, which also records it into the City Rush night).
void _recordRound(WidgetTester tester) {
  appContainer(tester)
      .read(partyNightProvider.notifier)
      .recordRound(roundResult(points: {'p1': 5, 'p2': 2}, winners: {'p1'}));
}

void main() {
  testWidgets('(a) a mounted map on a Sunny Mix City Rush night starts on a day board', (tester) async {
    await _mountNight(tester, mapTime: MapTime.mix);
    expect(_daylight(tester), isTrue, reason: 'Sunny start: game 1 is a day board');
  });

  testWidgets('(b) recording a round changes the mounted map before any stop is committed', (tester) async {
    await _mountNight(tester, mapTime: MapTime.mix);
    _recordRound(tester);
    await tester.pumpAndSettle();
    expect(appContainer(tester).read(cityNightProvider)!.gamesPlayed, 1);
    expect(_daylight(tester), isFalse, reason: 'after game 1 the coming game (2) is night under Mix');
  });

  testWidgets('(c) the map does not flip again when the stop is committed (both night)', (tester) async {
    await _mountNight(tester, mapTime: MapTime.mix);
    _recordRound(tester);
    await tester.pumpAndSettle();
    final beforeStop = _daylight(tester);
    appContainer(tester).read(cityNightProvider.notifier).commitStop(1);
    await tester.pumpAndSettle();
    expect(_daylight(tester), beforeStop, reason: 'the commitStop must not change the coming game');
    expect(beforeStop, isFalse, reason: 'the coming game (2) is night');
  });

  testWidgets('(d) an ending round (endNow) updates the mounted map to the coming game', (tester) async {
    await _mountNight(tester, mapTime: MapTime.mix);
    _recordRound(tester);
    await tester.pumpAndSettle();
    expect(_daylight(tester), isFalse, reason: 'after game 1 the coming game (2) is night');
    appContainer(tester)
        .read(partyNightProvider.notifier)
        .endNow(roundResult(points: {'p1': 4, 'p2': 3}, winners: {'p1'}));
    await tester.pumpAndSettle();
    expect(appContainer(tester).read(cityNightProvider)!.gamesPlayed, 2);
    expect(_daylight(tester), isTrue, reason: 'after game 2 the coming game (3) is day under Mix');
  });

  testWidgets('(e) with Map time Day, a recorded round and its stop leave the mounted map on day', (tester) async {
    await _mountNight(tester, mapTime: MapTime.day);
    expect(_daylight(tester), isTrue);
    _recordRound(tester);
    await tester.pumpAndSettle();
    expect(_daylight(tester), isTrue, reason: 'Map time Day: every game is a day board');
    appContainer(tester).read(cityNightProvider.notifier).commitStop(1);
    await tester.pumpAndSettle();
    expect(_daylight(tester), isTrue, reason: 'Map time Day: the stop changes nothing');
  });
}
