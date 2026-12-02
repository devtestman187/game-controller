// Checks for the sim's stop strategies and seat mixes (strategies.dart). A plain Dart script: run with
// `dart run tools/sim/strategies_test.dart`. Prints PASS or FAIL per check and sets the exit code to 1 when any check fails.
import 'dart:io';
import 'dart:math';

import '../../packages/party_host/lib/src/city/rules.dart';
import 'bots.dart';
import 'night_sim.dart';
import 'sim_cell.dart';
import 'sim_rules.dart';
import 'stop_model.dart';
import 'strategies.dart';

/// Stop decisions per check: each one uses its own seed, 1 to this.
const stopSeeds = 200;

/// Nights per equivalence and comparison check.
const nightSeeds = 50;

/// Players in each night of the night checks.
const nightPlayers = 4;

/// Seats in each seat-mix check.
const mixSeats = 5;

void check(String name, bool ok) {
  if (ok) {
    print('PASS $name');
  } else {
    print('FAIL $name');
    exitCode = 1;
  }
}

/// Always saves when it can build, and never picks Roadworks.
const alwaysSave = BotProfile(
  name: 'always-save',
  skill: 0,
  noise: 1.4,
  saveChance: 1,
  roadworksChance: 0,
  gatePolicy: GatePolicy.leader,
  noGateChance: 1,
);

/// Never saves when it can build, and never picks Roadworks.
const neverSave = BotProfile(
  name: 'never-save',
  skill: 0,
  noise: 1.4,
  saveChance: 0,
  roadworksChance: 0,
  gatePolicy: GatePolicy.leader,
  noGateChance: 1,
);

/// The shipping City rules with a 3-Bolt tile (buildCap 3, so a full Build is 9 Bolts) and the Roadworks variant r2.
final rules = cityRulesWith(CityRules.standard, tileCost: 3);
final sim = SimRules(city: rules, roadworks: RoadworksVariant.r2);

/// The choices [strategy] makes for [profile] over seeds 1 to [stopSeeds], with the given stop state.
List<LastPlaceChoice> choices(
  Strategy strategy,
  BotProfile profile, {
  bool canBuild = true,
  bool roadworks = false,
  int bolts = 0,
}) => [
  for (var seed = 1; seed <= stopSeeds; seed++)
    chooseStopStrategy(
      strategy,
      profile,
      Random(seed),
      canBuild: canBuild,
      roadworksAvailable: roadworks,
      bolts: bolts,
      rules: rules,
    ),
];

/// The Bolts held by every player after the first stop of a four-adult app night with [strategies].
int heldAfterFirstStop(List<Strategy>? strategies, int seed) {
  final result = simulateNight(
    NightConfig(
      rules: sim,
      profiles: List.filled(nightPlayers, adultBot),
      games: 1,
      stopModel: StopModel.app,
      strategies: strategies,
    ),
    seed,
  );
  return result.bolts.fold(0, (total, bolts) => total + bolts);
}

/// Whether two nights ended the same: the tiles and Bolts after every stop, the crews, the gates and the champions.
bool sameNight(NightResult a, NightResult b) =>
    a.tilesAfterGame.toString() == b.tilesAfterGame.toString() &&
    a.bolts.join(',') == b.bolts.join(',') &&
    a.roadworksCrews == b.roadworksCrews &&
    a.roadworksUsers.toString() == b.roadworksUsers.toString() &&
    a.gatesReceived.join(',') == b.gatesReceived.join(',') &&
    a.champions.toString() == b.champions.toString();

void main() {
  // The seat mixes: which strategy each seat plays.
  check(
    'mix allBuild: every seat builds at once',
    strategiesFor('allBuild', mixSeats).toString() ==
        List.filled(mixSeats, Strategy.buildAtOnce).toString(),
  );
  check(
    'mix allSave: every seat saves first',
    strategiesFor('allSave', mixSeats).toString() ==
        List.filled(mixSeats, Strategy.saveFirst).toString(),
  );
  check(
    'mix allMixed: every seat plays the old bot rule',
    strategiesFor('allMixed', mixSeats).toString() ==
        List.filled(mixSeats, Strategy.mixed).toString(),
  );
  check(
    'mix seat2: even seats build at once, odd seats save first',
    strategiesFor('seat2', mixSeats).toString() == '[Strategy.buildAtOnce, Strategy.saveFirst, Strategy.buildAtOnce, Strategy.saveFirst, Strategy.buildAtOnce]',
  );
  check(
    'mix seat3: seats cycle build at once, save first, mixed by seat % 3',
    strategiesFor('seat3', mixSeats).toString() == '[Strategy.buildAtOnce, Strategy.saveFirst, Strategy.mixed, Strategy.buildAtOnce, Strategy.saveFirst]',
  );
  check(
    'only seat2 and seat3 are seat mixes',
    isSeatMix('seat2') &&
        isSeatMix('seat3') &&
        !isSeatMix('allBuild') &&
        !isSeatMix('allSave') &&
        !isSeatMix('allMixed'),
  );
  check(
    'strategyMixNames lists all five mixes',
    strategyMixNames.join(',') == 'allBuild,allSave,allMixed,seat2,seat3',
  );

  // buildAtOnce never saves while it can build, and saves only when nothing is affordable.
  check(
    'buildAtOnce builds, never saves, when a tile is affordable',
    choices(
      Strategy.buildAtOnce,
      adultBot,
      bolts: rules.tileCost,
    ).every((choice) => choice == LastPlaceChoice.build),
  );
  check(
    'buildAtOnce saves when it cannot afford a tile',
    choices(
      Strategy.buildAtOnce,
      adultBot,
      canBuild: false,
      bolts: rules.tileCost - 1,
    ).every((choice) => choice == LastPlaceChoice.save),
  );

  // saveFirst saves until it holds a full Build (buildCap tiles at tileCost), then builds.
  final fullBuild = rules.buildCap * rules.tileCost;
  check(
    'saveFirst saves while it holds less than a full Build',
    choices(
      Strategy.saveFirst,
      adultBot,
      bolts: fullBuild - 1,
    ).every((choice) => choice == LastPlaceChoice.save),
  );
  check(
    'saveFirst builds once it holds a full Build',
    choices(
      Strategy.saveFirst,
      adultBot,
      bolts: fullBuild,
    ).every((choice) => choice == LastPlaceChoice.build),
  );

  // mixed is the old bot rule: the same draws give the same choice as BotProfile.chooseLastPlace.
  var sameAsOldRule = true;
  for (var seed = 1; seed <= stopSeeds; seed++) {
    for (final profile in [adultBot, childBot, alwaysSave, neverSave]) {
      for (final canBuild in [false, true]) {
        for (final roadworks in [false, true]) {
          final old = profile.chooseLastPlace(
            Random(seed),
            canBuild: canBuild,
            roadworksAvailable: roadworks,
          );
          final now = chooseStopStrategy(
            Strategy.mixed,
            profile,
            Random(seed),
            canBuild: canBuild,
            roadworksAvailable: roadworks,
            bolts: 0,
            rules: rules,
          );
          if (old != now) sameAsOldRule = false;
        }
      }
    }
  }
  check(
    'mixed gives the same choice as chooseLastPlace on every draw',
    sameAsOldRule,
  );
  check(
    'mixed with saveChance 1 always saves when it can build',
    choices(
      Strategy.mixed,
      alwaysSave,
    ).every((choice) => choice == LastPlaceChoice.save),
  );
  check(
    'mixed with saveChance 0 never saves when it can build',
    choices(
      Strategy.mixed,
      neverSave,
    ).every((choice) => choice == LastPlaceChoice.build),
  );

  // Every strategy takes Roadworks when it is offered and the profile's roll passes, and never otherwise.
  final alwaysRoadworks = adultBot.withRoadworksChance(1);
  final neverRoadworks = adultBot.withRoadworksChance(0);
  for (final strategy in Strategy.values) {
    check(
      '${strategy.name} takes Roadworks when offered and the roll passes',
      choices(
        strategy,
        alwaysRoadworks,
        roadworks: true,
      ).every((choice) => choice == LastPlaceChoice.roadworks),
    );
    check(
      '${strategy.name} never takes Roadworks when it is not offered',
      choices(
        strategy,
        alwaysRoadworks,
      ).every((choice) => choice != LastPlaceChoice.roadworks),
    );
    check(
      '${strategy.name} never takes Roadworks when the roll fails',
      choices(
        strategy,
        neverRoadworks,
        roadworks: true,
      ).every((choice) => choice != LastPlaceChoice.roadworks),
    );
  }

  // A night with no strategies plays the same as one where every seat is mixed: the same draws, the same nights.
  final mixedProfiles = populationProfiles(mixedPopulation, nightPlayers);
  var sameNights = true;
  for (var seed = 1; seed <= nightSeeds; seed++) {
    final none = simulateNight(
      NightConfig(
        rules: sim,
        profiles: mixedProfiles,
        games: rules.nightGames,
        stopModel: StopModel.app,
      ),
      seed,
    );
    final allMixed = simulateNight(
      NightConfig(
        rules: sim,
        profiles: mixedProfiles,
        games: rules.nightGames,
        stopModel: StopModel.app,
        strategies: strategiesFor('allMixed', nightPlayers),
      ),
      seed,
    );
    if (!sameNight(none, allMixed)) sameNights = false;
  }
  check(
    'a night with no strategies equals an allMixed night for $nightSeeds seeds',
    sameNights,
  );

  // Saving first leaves more Bolts after the first stop than building at once.
  var savedBolts = 0;
  var builtBolts = 0;
  for (var seed = 1; seed <= stopSeeds; seed++) {
    savedBolts += heldAfterFirstStop(
      List.filled(nightPlayers, Strategy.saveFirst),
      seed,
    );
    builtBolts += heldAfterFirstStop(
      List.filled(nightPlayers, Strategy.buildAtOnce),
      seed,
    );
  }
  check(
    'saveFirst nights hold more Bolts after stop 1 than buildAtOnce nights, over $stopSeeds seeds',
    savedBolts > builtBolts,
  );
}
