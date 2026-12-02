// Checks for the Plaza arrival stop, the V3 ranking and the broke stops (night_sim.dart). A plain Dart script: run
// with `dart run tools/sim/arrival_test.dart`. Prints PASS or FAIL per check and sets the exit code to 1 when any
// check fails.
import 'dart:io';

import '../../packages/party_host/lib/src/city/rules.dart';
import 'bots.dart';
import 'night_sim.dart';
import 'sim_rules.dart';
import 'stop_model.dart';

/// Nights per check that needs many seeds.
const seedCount = 300;

/// Nights per check of the existing fields, for each stop model.
const equalSeedCount = 50;

/// Players in the four-player nights of the arrival and broke checks.
const fourPlayers = 4;

/// Players in the six-adult nights of the V3 check.
const sixPlayers = 6;

/// The Bolts a tile costs in the all-broke check: a price no player reaches, so every stop is a broke stop.
const unreachableTileCost = 100;

void check(String name, bool ok) {
  if (ok) {
    print('PASS $name');
  } else {
    print('FAIL $name');
    exitCode = 1;
  }
}

/// The 1-based game after whose stop [player] first has a complete road, or null when it never does.
int? expectedArrival(NightResult night, int player, int roadLength) {
  for (var game = 0; game < night.tilesAfterGame.length; game++) {
    if (night.tilesAfterGame[game][player] == roadLength) return game + 1;
  }
  return null;
}

/// The ids of the players in place 1 of [places].
Set<String> firstPlaceIds(List<FinalPlace> places) => {
  for (final entry in places)
    if (entry.place == 1) entry.playerId,
};

/// The place of each player in [places], by id.
Map<String, int> placeById(List<FinalPlace> places) => {
  for (final entry in places) entry.playerId: entry.place,
};

/// Whether two sets of ids hold the same ids.
bool sameIds(Set<String> a, Set<String> b) =>
    a.length == b.length && a.containsAll(b);

/// Whether [counts] (the broke stops of each player, night by night) is not every player broke at every stop: false
/// when every count is [games].
bool brokeShapeOk(List<List<int>> counts, int games) =>
    !counts.every((night) => night.every((count) => count == games));

/// A night of [players] adult bots on [rules] for [games] games.
NightConfig adultNight(
  SimRules rules,
  int players,
  int games, {
  StopModel stopModel = StopModel.v3,
}) => NightConfig(
  rules: rules,
  profiles: List.filled(players, adultBot),
  games: games,
  stopModel: stopModel,
);

void main() {
  final city = CityRules.standard;
  final fourRules = SimRules.forNight(city, players: fourPlayers);
  final sixRules = SimRules.forNight(city, players: sixPlayers);

  // (a) The arrival stop of each player is the first game whose stop leaves its road complete.
  var arrivalMatches = true;
  var earliestMatches = true;
  var arrivedNights = 0;
  for (var seed = 0; seed < seedCount; seed++) {
    final night = simulateNight(
      adultNight(fourRules, fourPlayers, city.nightGames),
      seed,
    );
    if (night.arrivalStop.length != fourPlayers) arrivalMatches = false;
    for (var player = 0; player < night.arrivalStop.length; player++) {
      if (night.arrivalStop[player] !=
          expectedArrival(night, player, fourRules.city.roadLength)) {
        arrivalMatches = false;
      }
    }
    final arrived = [
      for (final stop in night.arrivalStop)
        if (stop != null) stop,
    ];
    if (arrived.isNotEmpty) arrivedNights++;
    final earliest = arrived.isEmpty
        ? null
        : arrived.reduce((a, b) => a < b ? a : b);
    if (earliest != night.firstPlazaGame) earliestMatches = false;
  }
  check(
    'arrival: each arrivalStop is the first game whose stop completes the road, or null ($seedCount seeds)',
    arrivalMatches,
  );
  check(
    'arrival: the earliest arrivalStop equals firstPlazaGame, and both are null with no arrival ($seedCount seeds)',
    earliestMatches,
  );
  print('INFO nights with a Plaza arrival: $arrivedNights of $seedCount');

  // (b) The V3 ranking: an earlier arrival first, then distance, then Bolts; never-arrived players last.
  final earlierArrival = placeById(
    rankPlazaFirst([
      (playerId: 'late', arrivalStop: 3, distanceTiles: 6, boltsLeft: 9),
      (playerId: 'early', arrivalStop: 2, distanceTiles: 6, boltsLeft: 0),
    ]),
  );
  check(
    'rankPlazaFirst: an earlier arrival ranks above a later one with more Bolts',
    earlierArrival['early'] == 1 && earlierArrival['late'] == 2,
  );

  final sameArrivalBolts = placeById(
    rankPlazaFirst([
      (playerId: 'fewer', arrivalStop: 2, distanceTiles: 6, boltsLeft: 1),
      (playerId: 'more', arrivalStop: 2, distanceTiles: 6, boltsLeft: 5),
    ]),
  );
  check(
    'rankPlazaFirst: the same arrival stop falls through to Bolts',
    sameArrivalBolts['more'] == 1 && sameArrivalBolts['fewer'] == 2,
  );

  final sameArrivalDistance = placeById(
    rankPlazaFirst([
      (playerId: 'shorter', arrivalStop: 2, distanceTiles: 5, boltsLeft: 9),
      (playerId: 'longer', arrivalStop: 2, distanceTiles: 6, boltsLeft: 0),
    ]),
  );
  check(
    'rankPlazaFirst: the same arrival stop falls through to distance before Bolts',
    sameArrivalDistance['longer'] == 1 && sameArrivalDistance['shorter'] == 2,
  );

  final neverArrived = placeById(
    rankPlazaFirst([
      (playerId: 'short', arrivalStop: null, distanceTiles: 3, boltsLeft: 9),
      (playerId: 'longer', arrivalStop: null, distanceTiles: 4, boltsLeft: 0),
    ]),
  );
  check(
    'rankPlazaFirst: players who never arrived rank by distance, then Bolts',
    neverArrived['longer'] == 1 && neverArrived['short'] == 2,
  );

  final arrivedAboveNever = placeById(
    rankPlazaFirst([
      (playerId: 'never', arrivalStop: null, distanceTiles: 5, boltsLeft: 9),
      (playerId: 'arrived', arrivalStop: 5, distanceTiles: 6, boltsLeft: 0),
    ]),
  );
  check(
    'rankPlazaFirst: an arrival ranks above a player who never arrived',
    arrivedAboveNever['arrived'] == 1 && arrivedAboveNever['never'] == 2,
  );

  final tied = rankPlazaFirst([
    (playerId: 'a', arrivalStop: 2, distanceTiles: 6, boltsLeft: 5),
    (playerId: 'b', arrivalStop: 2, distanceTiles: 6, boltsLeft: 5),
    (playerId: 'c', arrivalStop: null, distanceTiles: 4, boltsLeft: 0),
  ]);
  check(
    'rankPlazaFirst: players tied on all three share a place (1, 1, 3)',
    tied.map((entry) => entry.place).join(',') == '1,1,3',
  );

  // (c) championsV3 is the place-1 set of rankPlazaFirst; it differs from champions on some six-adult nights.
  var emptySets = 0;
  var v3Differs = 0;
  var v3WiringBroken = 0;
  var loneLeaderNights = 0;
  var loneLeaderMismatch = 0;
  for (var seed = 0; seed < seedCount; seed++) {
    final night = simulateNight(
      adultNight(sixRules, sixPlayers, city.nightGames),
      seed,
    );
    if (night.championsV3.isEmpty || night.champions.isEmpty) emptySets++;
    if (!sameIds(night.championsV3, night.champions)) v3Differs++;
    final wired = rankPlazaFirst([
      for (var player = 0; player < sixPlayers; player++)
        (
          playerId: 'p$player',
          arrivalStop: night.arrivalStop[player],
          distanceTiles: night.tiles[player],
          boltsLeft: night.bolts[player],
        ),
    ]);
    if (!sameIds(night.championsV3, firstPlaceIds(wired))) v3WiringBroken++;
    final mostTiles = night.tiles.reduce((a, b) => a > b ? a : b);
    final leaders = [
      for (var player = 0; player < sixPlayers; player++)
        if (night.tiles[player] == mostTiles) player,
    ];
    if (leaders.length == 1) {
      loneLeaderNights++;
      if (!sameIds(night.championsV3, night.champions)) loneLeaderMismatch++;
    }
  }
  check(
    'V3: championsV3 and champions are both non-empty on every night ($seedCount seeds)',
    emptySets == 0,
  );
  check(
    'V3: championsV3 is the place-1 set of rankPlazaFirst over arrivals, tiles and Bolts',
    v3WiringBroken == 0,
  );
  check(
    'V3: championsV3 equals champions on every night where one player alone has the longest road ($seedCount seeds)',
    loneLeaderMismatch == 0,
  );
  check(
    'V3: championsV3 differs from champions on some night ($seedCount seeds, 6 adults)',
    v3Differs > 0,
  );
  print(
    'INFO nights where championsV3 differs from champions: $v3Differs of $seedCount (6 adults)',
  );
  print(
    'INFO nights where one player alone has the longest road: $loneLeaderNights of $seedCount (6 adults)',
  );

  // (d) brokeStops counts the stops at which a player held fewer Bolts than one tile costs.
  var shapeOk = true;
  var brokeTotal = 0;
  final brokeNights = <List<int>>[];
  for (var seed = 0; seed < seedCount; seed++) {
    final night = simulateNight(
      adultNight(fourRules, fourPlayers, city.nightGames),
      seed,
    );
    if (night.brokeStops.length != fourPlayers) shapeOk = false;
    for (final count in night.brokeStops) {
      if (count < 0 || count > city.nightGames) shapeOk = false;
    }
    brokeTotal += night.brokeStops.fold<int>(0, (a, b) => a + b);
    brokeNights.add(night.brokeStops);
  }
  check(
    'broke: brokeStops has one count per player, each from 0 to the games ($seedCount seeds)',
    shapeOk,
  );
  check(
    'broke: some player is short of a tile price at some stop with tileCost 3 ($seedCount seeds)',
    brokeTotal > 0,
  );
  print('INFO broke stops over $seedCount nights of 4 adults: $brokeTotal');
  // (i) The shape check refuses a night where every player is broke at every stop; the old check passed that night.
  final allBroke = [List.filled(fourPlayers, city.nightGames)];
  final someNotBroke = [
    [0, city.nightGames, 1, city.nightGames],
  ];
  check(
    'broke: brokeShapeOk refuses a hand-built night where every player is broke at every stop',
    !brokeShapeOk(allBroke, city.nightGames),
  );
  check(
    'broke: brokeShapeOk accepts a hand-built night where some player is not broke at some stop',
    brokeShapeOk(someNotBroke, city.nightGames),
  );
  check(
    'broke: no seed gives a night where every player is broke at every stop ($seedCount seeds)',
    brokeShapeOk(brokeNights, city.nightGames),
  );
  // (ii) Over the seeds, some night has a player below the game count at some stop.
  check(
    'broke: some night has a player below the games count at some stop ($seedCount seeds)',
    brokeNights.any((night) => night.any((count) => count < city.nightGames)),
  );
  // (iii) The simulator's own all-broke path: with a tile price no player reaches, every player is broke at every
  // stop, and brokeShapeOk refuses those nights.
  final unreachableRules = SimRules.forNight(
    cityRulesWith(CityRules.standard, tileCost: unreachableTileCost),
    players: fourPlayers,
  );
  final allBrokeNights = <List<int>>[];
  for (var seed = 0; seed < seedCount; seed++) {
    final night = simulateNight(
      adultNight(unreachableRules, fourPlayers, city.nightGames),
      seed,
    );
    allBrokeNights.add(night.brokeStops);
  }
  final everyoneBrokeEverywhere = allBrokeNights.every(
    (night) => night.every((count) => count == city.nightGames),
  );
  check(
    'broke: the simulated all-broke nights have every player broke at every stop, and brokeShapeOk refuses them ($seedCount seeds)',
    everyoneBrokeEverywhere && !brokeShapeOk(allBrokeNights, city.nightGames),
  );

  // (e) The existing fields: champions are the place-1 ids of rankFinal over the final tiles and Bolts.
  for (final model in [StopModel.v3, StopModel.app]) {
    var winnersMatch = true;
    for (var seed = 0; seed < equalSeedCount; seed++) {
      final night = simulateNight(
        adultNight(fourRules, fourPlayers, city.nightGames, stopModel: model),
        seed,
      );
      final roadLength = fourRules.city.roadLength;
      final standings = rankFinal([
        for (var player = 0; player < fourPlayers; player++)
          (
            playerId: 'p$player',
            reachedPlaza: night.tiles[player] == roadLength,
            distanceTiles: night.tiles[player],
            boltsLeft: night.bolts[player],
          ),
      ]);
      if (!sameIds(night.champions, firstPlaceIds(standings)))
        winnersMatch = false;
    }
    check(
      'existing: champions are the rankFinal place-1 ids, ${model.name} ($equalSeedCount seeds)',
      winnersMatch,
    );
  }
}
