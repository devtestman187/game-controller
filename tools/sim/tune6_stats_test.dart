// Checks for the tune6 stats (tune6_stats.dart): the bottom half and its ties, the bottom-half end distance and the
// comeback rate on hand-built nights, and that reading them draws no random numbers. A plain Dart script: run with
// `dart run tools/sim/tune6_stats_test.dart`. Prints PASS or FAIL per check and sets the exit code to 1 when any check
// fails.
import 'dart:io';

import '../../packages/party_host/lib/src/city/rules.dart';
import 'bots.dart';
import 'night_sim.dart';
import 'stop_model.dart';
import 'tune6_stats.dart';
import 'variants.dart';

/// The road length of every hand-built night.
final roadLength = CityRules.standard.roadLength;

void check(String name, bool ok) {
  if (ok) {
    print('PASS $name');
  } else {
    print('FAIL $name');
    exitCode = 1;
  }
}

/// A night of 5 games whose standing after game 2 (the middle game) and at the end are given as road tiles LEFT per
/// player. Only the fields the stats read are meaningful.
NightResult handNight(
  List<int> midLeft,
  List<int> endLeft, {
  List<List<int>>? perGame,
}) {
  final games = CityRules.standard.nightGames;
  List<int> built(List<int> left) => [for (final l in left) roadLength - l];
  return NightResult(
    games: games,
    tiles: built(endLeft),
    bolts: List.filled(endLeft.length, 0),
    tilesAfterGame:
        perGame ??
        [
          for (var game = 1; game <= games; game++)
            game < games ~/ 2
                ? List.filled(endLeft.length, 0)
                : (game == games ~/ 2 ? built(midLeft) : built(endLeft)),
        ],
    finalPlaces: const [],
    champions: const {},
    midLeaders: const {},
    midLast: 'p0',
    firstPlazaGame: null,
    gatedPlayer: null,
    gatesReceived: List.filled(endLeft.length, 0),
    roadworksUsers: const {},
    roadworksCrews: 0,
    leaderReachedPlaza: false,
    arrivalStop: List.filled(endLeft.length, null),
    championsV3: const {},
    brokeStops: List.filled(endLeft.length, 0),
  );
}

/// The parts of a night the stats could disturb: the tiles after each stop, the Bolts, the crews and the champions.
String nightKey(NightResult night) =>
    '${night.tilesAfterGame}|${night.bolts.join(',')}|${night.roadworksCrews}|${night.champions}';

void main() {
  // The bottom half: players strictly behind the ceil(n/2)-th player; those tied with that player are top half.
  check(
    '5 players: the bottom half is the 2 players behind the 3rd',
    bottomHalf([0, 1, 2, 5, 6]).join(',') == '3,4',
  );
  check(
    '7 players: the bottom half is at most 3 (behind the 4th)',
    bottomHalf([0, 1, 2, 3, 4, 5, 6]).join(',') == '4,5,6',
  );
  check(
    '7 players, tie at the cut: players tied with the 4th (3 tiles left) are top half',
    bottomHalf([0, 1, 2, 3, 3, 5, 6]).join(',') == '5,6',
  );
  check(
    '5 players, tie across the cut (3rd and 4th both at 2): neither is bottom half',
    bottomHalf([0, 1, 2, 2, 6]).join(',') == '4',
  );
  check(
    'every player tied: no bottom half',
    bottomHalf([4, 4, 4, 4, 4]).isEmpty,
  );
  check(
    'the seat order never decides a half',
    bottomHalf([6, 0, 5, 1, 2]).join(',') == '0,2',
  );

  // Bottom-half end distance: the mean tiles left over every bottom-half player of every night.
  final comeback = handNight([0, 1, 2, 5, 6], [4, 3, 2, 0, 1]);
  final noComeback = handNight([0, 1, 2, 5, 6], [0, 1, 2, 3, 5]);
  check(
    'end distance of one night: end left 4,3,2,0,1, the 3rd has 2 left, so the bottom half is p0 (4) and p1 (3): 3.5',
    bottomHalfEndDistance([comeback], roadLength: roadLength) == 3.5,
  );
  check(
    'end distance is pooled over the bottom-half players of all nights: (4+3+3+5)/4 = 3.75',
    bottomHalfEndDistance([comeback, noComeback], roadLength: roadLength) ==
        3.75,
  );
  check(
    'end distance is 0 for no nights and for nights with no bottom half',
    bottomHalfEndDistance(const [], roadLength: roadLength) == 0 &&
        bottomHalfEndDistance([
              handNight([4, 4, 4, 4, 4], [4, 4, 4, 4, 4]),
            ], roadLength: roadLength) ==
            0,
  );

  // Comeback: a player in the bottom half after game 2 who ends in the top half.
  check(
    '5 players: a bottom-half player after game 2 (p3) ends top half: a comeback',
    comebackRate([
          handNight([0, 1, 2, 5, 6], [5, 3, 4, 0, 6]),
        ], roadLength: roadLength) ==
        1.0,
  );
  check(
    'no comeback: the same two stay in the bottom half',
    comebackRate([noComeback], roadLength: roadLength) == 0.0,
  );
  check(
    'two comebacks in one night count once (rate 1.0, not 2.0)',
    comebackRate([
          handNight([0, 1, 2, 5, 6], [4, 5, 3, 0, 1]),
        ], roadLength: roadLength) ==
        1.0,
  );
  check(
    '7 players, tie at the cut after game 2: p5 and p6 are the bottom half and both end top half: a comeback',
    comebackRate([
          handNight([0, 1, 2, 3, 3, 5, 6], [5, 6, 4, 3, 3, 0, 1]),
        ], roadLength: roadLength) ==
        1.0,
  );
  check(
    '7 players, tie at the cut: p3 and p4 start top half, so falling is no comeback; p5 and p6 stay bottom: 0',
    comebackRate([
          handNight([0, 1, 2, 3, 3, 5, 6], [0, 1, 2, 5, 6, 6, 6]),
        ], roadLength: roadLength) ==
        0.0,
  );
  check(
    'rate over 4 nights: one comeback, none, two in one night, no bottom half at all: 2 / 4',
    comebackRate([
          handNight([0, 1, 2, 5, 6], [5, 3, 4, 0, 6]),
          noComeback,
          comeback,
          handNight([4, 4, 4, 4, 4], [1, 2, 3, 4, 5]),
        ], roadLength: roadLength) ==
        0.5,
  );
  check(
    'comeback rate of no nights is 0',
    comebackRate(const [], roadLength: roadLength) == 0,
  );

  // The middle game of 5 is game 2: with a different standing after every game, only game 2's entry (index 1) is read.
  final distinct = handNight(
    [0, 0, 0, 0, 0],
    [0, 0, 0, 0, 0],
    perGame: [
      for (var game = 1; game <= 5; game++)
        [for (var seat = 0; seat < 5; seat++) game * 10 + seat],
    ],
  );
  check(
    'midTilesLeft of 5 distinct games is game 2 (tilesAfterGame[1]), not game 1 or game 3',
    midTilesLeft(distinct, roadLength).join(',') ==
        [for (var seat = 0; seat < 5; seat++) roadLength - (20 + seat)]
            .join(','),
  );

  // No random numbers: the stats take no Random, read only finished results, and the sim itself is unchanged by this
  // slice. A seeded night gives the same result before and after the stats read it, and the stats give the same values
  // twice.
  final rules = variantRules(StudyVariant.v0, players: 5);
  final config = NightConfig(
    rules: rules,
    profiles: [adultBot, childBot, adultBot, childBot, adultBot],
    games: rules.city.nightGames,
    stopModel: StopModel.app,
    teamRoundChance: 0.2,
  );
  final before = simulateNight(config, 17);
  final keyBefore = nightKey(before);
  final firstRate = comebackRate([before], roadLength: rules.city.roadLength);
  final firstDistance = bottomHalfEndDistance([
    before,
  ], roadLength: rules.city.roadLength);
  final after = simulateNight(config, 17);
  check(
    'reading the stats leaves the night unchanged and a later night from the same seed equal',
    nightKey(before) == keyBefore && nightKey(after) == keyBefore,
  );
  check(
    'the stats give the same values on a second read of a seeded night',
    comebackRate([after], roadLength: rules.city.roadLength) == firstRate &&
        bottomHalfEndDistance([after], roadLength: rules.city.roadLength) ==
            firstDistance,
  );
  check(
    'the standing after game 2 is a full standing: one entry per player, taken after the middle game',
    midTilesLeft(before, rules.city.roadLength).length == 5 &&
        midTilesLeft(before, rules.city.roadLength).join(',') ==
            [
              for (final tiles in before.tilesAfterGame[1])
                rules.city.roadLength - tiles,
            ].join(','),
  );
}
