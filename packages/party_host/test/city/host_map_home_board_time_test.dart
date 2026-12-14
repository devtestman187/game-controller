import 'package:connection/connection.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/party_host.dart';
import 'package:party_host/src/night/city_night_provider.dart';
import 'package:party_host/src/night/night_settings.dart';
import 'package:party_host/src/ui/host_map_home.dart';

import '../support/host_harness.dart';
import '../support/night_harness.dart';

const _roster = [GamePlayer(id: 'p1', number: 1, nickname: 'Ann'), GamePlayer(id: 'p2', number: 2, nickname: 'Bo')];

/// Pumps the host map home over a running City Rush night with the Map setting [mapTime], under [board], a
/// ToyBoardTime the test puts above the screen. Returns the daylight flag the map is drawn with.
Future<bool> _homeDaylight(WidgetTester tester, {required MapTime mapTime, required ToyTime board}) async {
  await pumpHost(
    tester,
    screen: ToyBoardTime(time: board, child: const HostMapHome(wayOn: null)),
    overrides: [gamePlayersProvider.overrideWith(TestRoster.new)],
  );
  final container = appContainer(tester);
  (container.read(gamePlayersProvider.notifier) as TestRoster).put(_roster);
  container.read(lookSettingsProvider.notifier).setMapTime(mapTime);
  container.read(partyNightProvider.notifier).start(length: NightLength.five, awards: threeAwards);
  container.read(cityNightProvider.notifier).start(
    const NightSettings(length: NightLength.five, cityRush: true),
    const ['p1', 'p2'],
  );
  await tester.pumpAndSettle();
  return tester.widget<CityMapView>(find.byType(CityMapView)).daylight;
}

void main() {
  // The map home takes the board time above it (ToyBoardTime), not the Map setting: the setting already reached the
  // root, so a board set above the screen decides what the screen draws.
  testWidgets('the map home draws night under a night board, even when the Map setting says day', (tester) async {
    expect(await _homeDaylight(tester, mapTime: MapTime.day, board: ToyTime.night), isFalse);
  });

  testWidgets('the map home draws day under a day board, even when the Map setting says night', (tester) async {
    expect(await _homeDaylight(tester, mapTime: MapTime.night, board: ToyTime.day), isTrue);
  });
}
