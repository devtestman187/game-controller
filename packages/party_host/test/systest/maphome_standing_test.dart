import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/src/city/art/city_standing.dart';
import 'package:party_host/src/city/city_night.dart';
import 'package:party_host/src/city/city_snapshot.dart';
import 'package:party_host/src/city/night_adapter.dart';
import 'package:party_host/src/city/stubs.dart';
import 'package:party_host/src/night/night_final.dart';
import 'package:party_host/src/night/night_state.dart';

import '../support/night_harness.dart';

/// Places the players in the order given, first place first.
final class _Order implements RoundPlacing {
  const _Order(this.order);

  final List<String> order;

  @override
  Map<String, int> placeRound(List<String> playerIds) => {for (final (i, id) in order.indexed) id: i + 1};
}

/// One game of a scripted night: the finishing [order] and the tiles each player wants to build at the stop (a player
/// builds fewer when short of Bolts, and none past the end of their road). A [draw] is a drawn team round, which pays
/// everyone the same.
typedef _Game = ({List<String> order, Map<String, int> builds, bool draw});

_Game _game(List<String> order, [Map<String, int> builds = const {}]) => (order: order, builds: builds, draw: false);

_Game _draw(List<String> order, [Map<String, int> builds = const {}]) => (order: order, builds: builds, draw: true);

/// The ids `p1` up.
List<String> _ids(int count) => [for (var i = 1; i <= count; i++) 'p$i'];

/// A night played by hand: the games in order, each applied and then built as the script says.
CityNight _play(int players, List<_Game> games) {
  final night = CityNight.start(playerIds: _ids(players), decider: NightChampionDecider());
  for (final game in games) {
    night.applyRound(_Order(game.order), teamDraw: game.draw);
    for (final MapEntry(:key, :value) in game.builds.entries) {
      var count = value;
      while (count > 0 &&
          (night.tilesLeft(key) < count ||
              night.bolts(key) < night.rules.tileCost * count ||
              count > night.rules.buildCap)) {
        count--;
      }
      if (count > 0) night.build(key, count);
    }
  }
  return night;
}

/// The rank of [id] by the plain rule, with no chain: one more than the players strictly ahead (fewer tiles to go, or as
/// few and more Bolts).
int _rankByHand(CityNight night, String id) {
  int toGo(String p) => night.roadOf(p).length - 1 - night.tokenOf(p)!.tilePosition;
  final mine = (toGo(id), -night.bolts(id));
  var ahead = 0;
  for (final other in night.playerIds) {
    final theirs = (toGo(other), -night.bolts(other));
    if (theirs.$1 < mine.$1 || (theirs.$1 == mine.$1 && theirs.$2 < mine.$2)) ahead++;
  }
  return 1 + ahead;
}

final _nights = <String, (int, List<_Game>)>{
  'a clear leader on tiles (4 players)': (
    4,
    [
      _game(_ids(4), {'p1': 1, 'p2': 1}),
      _game(['p2', 'p1', 'p3', 'p4'], {'p1': 1, 'p2': 1}),
      _game(['p1', 'p2', 'p3', 'p4'], {'p1': 1}),
    ],
  ),
  'level on tiles, split by Bolts (3 players)': (
    3,
    [
      _game(['p1', 'p2', 'p3'], {'p1': 1, 'p2': 1}),
      _game(['p2', 'p1', 'p3'], {'p1': 1, 'p2': 1}),
      _game(['p1', 'p2', 'p3']),
      _game(['p1', 'p3', 'p2']),
    ],
  ),
  'a drawn night, everyone shares first (4 players)': (
    4,
    [
      _draw(_ids(4), {'p1': 1, 'p2': 1, 'p3': 1, 'p4': 1}),
      _draw(_ids(4), {'p1': 1, 'p2': 1, 'p3': 1, 'p4': 1}),
    ],
  ),
  'three level on tiles, split by Bolts, two behind (5 players)': (
    5,
    [
      _game(['p1', 'p2', 'p3', 'p4', 'p5'], {'p1': 1, 'p2': 1, 'p3': 1}),
      _draw(_ids(5), {'p1': 1, 'p2': 1, 'p3': 1}),
      _draw(_ids(5), {'p4': 1}),
    ],
  ),
  'eight players, a tie in the middle and nobody built (8 players)': (
    8,
    [
      _game(_ids(8), {'p3': 1, 'p4': 1, 'p5': 1}),
      _game(['p8', 'p7', 'p6', 'p5', 'p4', 'p3', 'p2', 'p1'], {'p3': 1, 'p4': 1}),
      _game(_ids(8)),
    ],
  ),
  'a whole five-game night, the last game doubled (6 players)': (
    6,
    [
      _game(_ids(6), {'p1': 1, 'p2': 1}),
      _game(['p6', 'p5', 'p4', 'p3', 'p2', 'p1'], {'p6': 1, 'p5': 1, 'p4': 1}),
      _game(['p3', 'p1', 'p2', 'p4', 'p5', 'p6'], {'p3': 1, 'p1': 1}),
      _game(['p2', 'p4', 'p1', 'p3', 'p6', 'p5'], {'p2': 2, 'p4': 1}),
      _game(['p1', 'p2', 'p3', 'p4', 'p5', 'p6'], {'p1': 2, 'p2': 1}),
    ],
  ),
};

/// map-home Part A, MH4 (docs/test/system-test-plan.md): the standing helper ranks players by tiles to the Plaza, then
/// Bolts, tied players one number, and its first place is the night's champions as [finalOutcome] names them, in six
/// scripted nights.
void main() {
  for (final MapEntry(key: name, value: (players, games)) in _nights.entries) {
    test('MH4: $name: the standings match the rule and the champions', () {
      final night = _play(players, games);
      final standings = cityStandings(citySnapshot(night));
      expect(standings.map((s) => s.playerId).toSet(), night.playerIds.toSet(), reason: 'everyone is ranked once');
      expect(standings, hasLength(players));

      for (final s in standings) {
        final token = night.tokenOf(s.playerId)!;
        expect(s.tilesToGo, night.roadOf(s.playerId).length - 1 - token.tilePosition, reason: '${s.playerId} to go');
        expect(s.bolts, night.bolts(s.playerId), reason: '${s.playerId} Bolts');
        expect(s.rank, _rankByHand(night, s.playerId), reason: '${s.playerId} rank');
      }
      for (var i = 1; i < standings.length; i++) {
        expect(standings[i].rank, greaterThanOrEqualTo(standings[i - 1].rank), reason: 'listed best first');
      }

      final state = NightState.start(length: NightLength.five, awards: threeAwards);
      final champions = finalOutcome(state, night, const []).champions;
      expect(
        {for (final s in standings.where((s) => s.rank == 1)) s.playerId},
        champions,
        reason: 'first place is the crown',
      );
    });
  }

  test('MH4: tilesToGo counts the tiles between the token and the Plaza', () {
    final night = _play(4, [
      _game(_ids(4), {'p1': 1}),
    ]);
    final snapshot = citySnapshot(night);
    final token = night.tokenOf('p1')!;
    expect(tilesToGo(snapshot, token), night.roadOf('p1').length - 1 - token.tilePosition);
    expect(tilesToGo(snapshot, night.tokenOf('p2')!), night.roadOf('p2').length - 1, reason: 'a token at the start');
  });
}
