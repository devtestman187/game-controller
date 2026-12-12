import 'package:connection/connection.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/party_host.dart';
import 'package:party_host/src/city/board.dart';
import 'package:party_host/src/city/rules.dart';
import 'package:party_host/src/night/city_night_provider.dart';
import 'package:party_host/src/night/night_settings.dart';
import 'package:party_host/src/ui/map_home_stage.dart';
import 'package:party_host/src/ui/stop_reveal_map.dart';
import 'package:protocol/protocol.dart';

import '../../support/all_looks.dart';
import '../../support/host_harness.dart';
import '../../support/night_harness.dart';
import 'city_art_support.dart';

const _names = {'p1': 'Ann', 'p2': 'Bo', 'p3': 'Cy'};

final _board = boardFor(_names.length);

/// A board with three seats, each on its own road, no tiles built.
CitySnapshot _before() => CitySnapshot(
  board: _board,
  rules: CityRules.standard,
  tilesBuilt: {for (final district in _board.districts.take(3)) district.id: 0},
  tokens: [
    for (var i = 0; i < _names.length; i++)
      Token(playerId: _names.keys.elementAt(i), roadId: _board.districts[i].id, tilePosition: 0),
  ],
  bolts: null,
  hasRoadworks: false,
);

/// The map the test finds: the one CityMapView under [key].
CityMapView _mapUnder(WidgetTester tester, Key key) =>
    tester.widget<CityMapView>(find.descendant(of: find.byKey(key), matching: find.byType(CityMapView)));

void main() {
  testWidgets('StopRevealMap passes its slotOf to the map it draws', (tester) async {
    final before = _before();
    // p1 wears colour slot 4 (1 to 6); p2 has no character, so its answer is null.
    int? slotOf(String id) => id == 'p1' ? 4 : null;
    await pumpHostLook(
      tester,
      HostLook.menu,
      screen: StopRevealMap(
        steps: const [],
        before: before,
        nameOf: (id) => _names[id]!,
        colorOf: (id) => Colors.red,
        slotOf: slotOf,
      ),
    );
    await tester.pump();
    final map = tester.widget<CityMapView>(find.byType(CityMapView));
    expect(map.slotOf, isNotNull, reason: 'the reveal hands its slot lookup to the map');
    expect(map.slotOf!('p1'), 4);
    expect(map.slotOf!('p2'), isNull);
  });

  testWidgets('the map home stage passes each chosen character colour slot to its map', (tester) async {
    await pumpHost(tester, screen: const MapHomeStage(), overrides: [gamePlayersProvider.overrideWith(TestRoster.new)]);
    final container = appContainer(tester);
    (container.read(gamePlayersProvider.notifier) as TestRoster).put([
      const GamePlayer(
        id: 'p1',
        number: 1,
        nickname: 'Ann',
        character: PlayerCharacter(colourSlot: 4, accessory: PlayerAccessory.crown),
      ),
      const GamePlayer(id: 'p2', number: 2, nickname: 'Bo'),
    ]);
    container.read(partyNightProvider.notifier).start(length: NightLength.five, awards: threeAwards);
    container.read(cityNightProvider.notifier).start(
      const NightSettings(length: NightLength.five, cityRush: true),
      const ['p1', 'p2'],
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('mapHomeMap')), findsOneWidget);
    final map = _mapUnder(tester, const Key('mapHomeMap'));
    expect(map.slotOf, isNotNull, reason: 'the home map hands its slot lookup to the map');
    expect(map.slotOf!('p1'), 4, reason: 'p1 chose colour slot 4');
    expect(map.slotOf!('p2'), isNull, reason: 'p2 chose no character, so the seat decides');
  });
}
