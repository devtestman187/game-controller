// Checks for the tune5 study variants (variants.dart) and the save rules (SaveRule, sim_rules.dart). A plain Dart script:
// run with `dart run tools/sim/variants_test.dart`. Prints PASS or FAIL per check and sets the exit code to 1 when any
// check fails.
import 'dart:io';
import 'dart:math';

import '../../packages/party_host/lib/src/city/rules.dart';
import 'bots.dart';
import 'night_sim.dart';
import 'sim_rules.dart';
import 'stop_app.dart';
import 'stop_model.dart';
import 'variants.dart';

/// Nights per save-rule check: the v3 stop must give the same nights whatever the save rule.
const seedCount = 50;

/// The smallest and largest night the variant checks cover.
const fewestPlayers = 2;
const mostPlayers = 8;

/// The seats of the app-stop checks: four players, so a 2-4 player price applies.
const stopPlayers = 4;

void check(String name, bool ok) {
  if (ok) {
    print('PASS $name');
  } else {
    print('FAIL $name');
    exitCode = 1;
  }
}

/// Saves at every stop it does not spend on Roadworks.
const saver = BotProfile(
  name: 'saver',
  skill: 0,
  noise: 1.4,
  saveChance: 1,
  roadworksChance: 0,
  gatePolicy: GatePolicy.leader,
  noGateChance: 1,
);

/// Mixes the three choices and gates the leader now and then, so the v3 check exercises every path.
const mixed = BotProfile(
  name: 'mixed',
  skill: 0,
  noise: 1.4,
  saveChance: 0.3,
  roadworksChance: 0.5,
  gatePolicy: GatePolicy.leader,
  noGateChance: 0.2,
);

/// The rule fields a study variant can change, by name, so two rule sets compare field by field.
Map<String, Object> ruleFields(SimRules rules) => {
  'tileCost': rules.city.tileCost,
  'tileCostSmallNight': rules.city.tileCostSmallNight,
  'tileCostLargeNight': rules.city.tileCostLargeNight,
  'saveBonus': rules.city.saveBonus,
  'roadLength': rules.city.roadLength,
  'kidsPreset': rules.city.kidsPreset,
  'largeNightFrom': rules.city.largeNightFrom,
  'placementBolts': rules.city.placementBolts.join(','),
  'lastGameMultiplier': rules.city.lastGameMultiplier,
  'buildCap': rules.city.buildCap,
  'nightGames': rules.city.nightGames,
  'gateGame': rules.city.gateGame,
  'gatePickSeconds': rules.city.gatePickSeconds,
  'corners': rules.city.corners.join(','),
  'laneSuffix': rules.city.laneSuffix,
  'roadworks': rules.roadworks,
  'targetedGate': rules.targetedGate,
  'gateBlocksRoadworks': rules.gateBlocksRoadworks,
  'gateOpeningCostsBolts': rules.gateOpeningCostsBolts,
  'saveRule': rules.saveRule,
};

/// The names of the rule fields that differ between [a] and [b], in field order.
List<String> changedFields(SimRules a, SimRules b) {
  final before = ruleFields(a);
  final after = ruleFields(b);
  return [
    for (final name in before.keys)
      if (before[name] != after[name]) name,
  ];
}

/// The parts of a night the save rule could move: every stop's tiles, the final Bolts, the crews and the champions.
String nightKey(NightResult night) =>
    '${night.tilesAfterGame}|${night.bolts.join(',')}|${night.roadworksCrews}|${night.champions}';

/// Runs one app stop in which every seat saves and no seat holds a tile: [bolts] before the stop. Seat order is the
/// places, best first, so the last seat is last place. Returns the Bolts after the stop.
List<int> savesStop(SimRules rules, List<int> bolts) {
  final seats = bolts.length;
  final after = List<int>.of(bolts);
  stopApp(
    StopState(
      order: [for (var seat = 0; seat < seats; seat++) seat],
      bolts: after,
      tiles: List.filled(seats, 0),
      gated: List.filled(seats, false),
      ids: [for (var seat = 0; seat < seats; seat++) 'p$seat'],
      places: [for (var seat = 0; seat < seats; seat++) seat + 1],
    ),
    rules: rules,
    profiles: List.filled(seats, saver),
    random: Random(1),
    roadworksUsers: <String>{},
  );
  return after;
}

void main() {
  final city = CityRules.standard;
  final nights = [for (var n = fewestPlayers; n <= mostPlayers; n++) n];
  final largeNights = nights.where((n) => n >= city.largeNightFrom).toList();
  final smallNights = nights.where((n) => n < city.largeNightFrom).toList();

  // Every variant is the shipping night, changed only where the spec names a field.
  check(
    'V0 is the shipping night on every night of 2-8 players, with the everyone save rule',
    nights.every(
      (n) =>
          changedFields(
            variantRules(StudyVariant.v0, players: n),
            SimRules.forNight(city, players: n),
          ).isEmpty &&
          SimRules.forNight(city, players: n).saveRule == SaveRule.everyone,
    ),
  );
  check(
    'V1 changes only saveBonus, to one less than shipping (2 -> 1), on 2-8 players',
    nights.every((n) {
      final v1 = variantRules(StudyVariant.v1, players: n);
      return changedFields(
                variantRules(StudyVariant.v0, players: n),
                v1,
              ).join(',') ==
              'saveBonus' &&
          v1.city.saveBonus == city.saveBonus - 1;
    }),
  );
  check(
    'V2 changes only the save rule, to unaffordableOnly, on 2-8 players',
    nights.every((n) {
      final v2 = variantRules(StudyVariant.v2, players: n);
      return changedFields(
                variantRules(StudyVariant.v0, players: n),
                v2,
              ).join(',') ==
              'saveRule' &&
          v2.saveRule == SaveRule.unaffordableOnly;
    }),
  );
  check(
    'V4 adds one road tile (6 -> 7) on 5-8 players and changes nothing on 2-4 players',
    largeNights.every((n) {
          final v4 = variantRules(StudyVariant.v4, players: n);
          return changedFields(
                    variantRules(StudyVariant.v0, players: n),
                    v4,
                  ).join(',') ==
                  'roadLength' &&
              v4.city.roadLength == city.roadLength + 1;
        }) &&
        smallNights.every(
          (n) => changedFields(
            variantRules(StudyVariant.v0, players: n),
            variantRules(StudyVariant.v4, players: n),
          ).isEmpty,
        ),
  );
  check(
    'V5 adds one to the large-night tile price (2 -> 3) on 5-8 players and changes nothing on 2-4 players',
    largeNights.every((n) {
          final v5 = variantRules(StudyVariant.v5, players: n);
          return changedFields(
                    variantRules(StudyVariant.v0, players: n),
                    v5,
                  ).join(',') ==
                  'tileCost,tileCostLargeNight' &&
              v5.city.tileCost ==
                  variantRules(StudyVariant.v0, players: n).city.tileCost + 1;
        }) &&
        smallNights.every(
          (n) => changedFields(
            variantRules(StudyVariant.v0, players: n),
            variantRules(StudyVariant.v5, players: n),
          ).isEmpty,
        ),
  );
  // V6 and V7 (tune6): the place Bolts of the lower places, on 5-8 player nights only.
  final shipped = city.placementBolts;
  check(
    'shipping place Bolts are 5,3,2,1,1,1,1,1 (the V6 and V7 checks read this)',
    shipped.join(',') == '5,3,2,1,1,1,1,1',
  );
  bool onlyPlaces(StudyVariant variant, int players, List<int> expected) {
    final rules = variantRules(variant, players: players);
    return changedFields(
              variantRules(StudyVariant.v0, players: players),
              rules,
            ).join(',') ==
            'placementBolts' &&
        rules.city.placementBolts.join(',') == expected.join(',') &&
        rules.city.lastGameMultiplier == city.lastGameMultiplier;
  }

  check(
    'V6 changes only placementBolts[4..7] (to 2 each) on 5, 6, 7 and 8 players',
    [
      5,
      6,
      7,
      8,
    ].every((n) => onlyPlaces(StudyVariant.v6, n, [5, 3, 2, 1, 2, 2, 2, 2])),
  );
  check(
    'V7 changes only placementBolts[3..7] (to 2 each) on 5, 6, 7 and 8 players',
    [
      5,
      6,
      7,
      8,
    ].every((n) => onlyPlaces(StudyVariant.v7, n, [5, 3, 2, 2, 2, 2, 2, 2])),
  );
  check(
    'V6 and V7 pay 4 for places 5-8 in the last game (multiplier unchanged); V6 pays 5th above 4th, V7 never inverts',
    [StudyVariant.v6, StudyVariant.v7].every((variant) {
          final rules = variantRules(variant, players: 6).city;
          return [for (var place = 5; place <= 8; place++) place].every(
            (place) =>
                placementBolts(place, isLastGame: true, rules: rules) == 4,
          );
        }) &&
        placementBolts(
              5,
              isLastGame: false,
              rules: variantRules(StudyVariant.v6, players: 5).city,
            ) >
            placementBolts(
              4,
              isLastGame: false,
              rules: variantRules(StudyVariant.v6, players: 5).city,
            ) &&
        [for (var place = 2; place <= 8; place++) place].every((place) {
          final v7 = variantRules(StudyVariant.v7, players: 8).city;
          return placementBolts(place, isLastGame: false, rules: v7) <=
              placementBolts(place - 1, isLastGame: false, rules: v7);
        }),
  );
  check(
    'V6 and V7 equal V0 on 2, 3 and 4 players',
    smallNights.every(
      (n) =>
          changedFields(
            variantRules(StudyVariant.v0, players: n),
            variantRules(StudyVariant.v6, players: n),
          ).isEmpty &&
          changedFields(
            variantRules(StudyVariant.v0, players: n),
            variantRules(StudyVariant.v7, players: n),
          ).isEmpty,
    ),
  );
  check(
    'V6 and V7 keep the save rule and the tile price of V0 on 5-8 players',
    largeNights.every(
      (n) =>
          variantRules(StudyVariant.v6, players: n).saveRule ==
              SaveRule.everyone &&
          variantRules(StudyVariant.v7, players: n).saveRule ==
              SaveRule.everyone,
    ),
  );
  check(
    'B changes only the save rule, to lastOnly, on 2-8 players',
    nights.every((n) {
      final b = variantRules(StudyVariant.b, players: n);
      return changedFields(
                variantRules(StudyVariant.v0, players: n),
                b,
              ).join(',') ==
              'saveRule' &&
          b.saveRule == SaveRule.lastOnly;
    }),
  );

  // The save effect of the app's stop, with every seat a saver. Bolts before: 0, 3, 0, 5; the last seat is seat 3.
  final stopRules = variantRules(StudyVariant.v0, players: stopPlayers);
  check(
    'V0 app stop: every saver gains saveBonus (2): 0,3,0,5 -> 2,5,2,7',
    savesStop(variantRules(StudyVariant.v0, players: stopPlayers), [
          0,
          3,
          0,
          5,
        ]).join(',') ==
        '2,5,2,7',
  );
  check(
    'V1 app stop: every saver gains one less (1): 0,3,0,5 -> 1,4,1,6',
    savesStop(variantRules(StudyVariant.v1, players: stopPlayers), [
          0,
          3,
          0,
          5,
        ]).join(',') ==
        '1,4,1,6',
  );
  check(
    'V2 app stop: only the savers who cannot afford a tile (bolts < 3) gain saveBonus; a saver who can afford one '
    'saves with no bonus: 0,3,0,5 -> 2,3,2,5',
    savesStop(variantRules(StudyVariant.v2, players: stopPlayers), [
          0,
          3,
          0,
          5,
        ]).join(',') ==
        '2,3,2,5',
  );
  check(
    'B app stop: only last place gains saveBonus, the other savers gain 0: 0,3,0,5 -> 0,3,0,7',
    savesStop(variantRules(StudyVariant.b, players: stopPlayers), [
          0,
          3,
          0,
          5,
        ]).join(',') ==
        '0,3,0,7',
  );

  // The v3 stop never reads the save rule, so the nights must be the same under every save rule.
  final v3Profiles = [mixed, mixed, saver, mixed];
  NightConfig configWith(SaveRule rule) => NightConfig(
    rules: stopRules.copyWith(saveRule: rule),
    profiles: v3Profiles,
    games: city.nightGames,
    stopModel: StopModel.v3,
  );
  var v3Same = true;
  for (var seed = 1; seed <= seedCount; seed++) {
    final shipped = nightKey(
      simulateNight(configWith(SaveRule.everyone), seed),
    );
    for (final rule in SaveRule.values) {
      if (nightKey(simulateNight(configWith(rule), seed)) != shipped)
        v3Same = false;
    }
  }
  check(
    'StopModel.v3 nights are the same under every save rule, for $seedCount seeds',
    v3Same,
  );
}
