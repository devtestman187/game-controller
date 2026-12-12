import 'package:connection/connection.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/party_host.dart';
import 'package:party_host/src/night/city_night_provider.dart';
import 'package:party_host/src/night/night_settings.dart';
import 'package:party_host/src/ui/map_home_stage.dart';

import '../../support/host_harness.dart';
import '../../support/night_harness.dart';

/// Pumps the map home stage between games with the Look choice [choice] and the Map setting [mapTime], and returns the
/// daylight flag the stage's map is drawn with.
Future<bool> _stageDaylight(WidgetTester tester, {required LookChoice choice, required MapTime mapTime}) async {
  await pumpHost(tester, screen: const MapHomeStage(), overrides: [gamePlayersProvider.overrideWith(TestRoster.new)]);
  final container = appContainer(tester);
  (container.read(gamePlayersProvider.notifier) as TestRoster).put([
    const GamePlayer(id: 'p1', number: 1, nickname: 'Ann'),
    const GamePlayer(id: 'p2', number: 2, nickname: 'Bo'),
  ]);
  container.read(lookSettingsProvider.notifier).setChoice(choice);
  container.read(lookSettingsProvider.notifier).setMapTime(mapTime);
  container.read(partyNightProvider.notifier).start(length: NightLength.five, awards: threeAwards);
  container.read(cityNightProvider.notifier).start(
    const NightSettings(length: NightLength.five, cityRush: true),
    const ['p1', 'p2'],
  );
  await tester.pumpAndSettle();
  expect(find.byKey(const Key('mapHomeMap')), findsOneWidget);
  final map = tester.widget<CityMapView>(
    find.descendant(of: find.byKey(const Key('mapHomeMap')), matching: find.byType(CityMapView)),
  );
  return map.daylight;
}

void main() {
  // The coming game is game 0 (no round has been applied), so Mix shows the time the Look palette gives at night start.
  testWidgets('the map home stage draws a Day setting on a day board', (tester) async {
    expect(await _stageDaylight(tester, choice: LookChoice.night, mapTime: MapTime.day), isTrue);
  });

  testWidgets('the map home stage draws a Night setting on a night board', (tester) async {
    expect(await _stageDaylight(tester, choice: LookChoice.sunny, mapTime: MapTime.night), isFalse);
  });

  testWidgets('Mix at game 0 follows a Sunny palette at night start (day board)', (tester) async {
    expect(await _stageDaylight(tester, choice: LookChoice.sunny, mapTime: MapTime.mix), isTrue);
  });

  testWidgets('Mix at game 0 follows a Night palette at night start (night board)', (tester) async {
    expect(await _stageDaylight(tester, choice: LookChoice.night, mapTime: MapTime.mix), isFalse);
  });
}
