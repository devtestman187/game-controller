// Checks for team rounds in the night simulator (NightConfig.teamRoundChance). A plain Dart script: run with
// `dart run tools/sim/team_round_test.dart`. Prints PASS or FAIL per check and sets the exit code to 1 when any check
// fails. A team round pays through the app's teamPlacementBolts and teamDrawBolts (packages/party_host rules.dart).
import 'dart:io';

import '../../packages/party_host/lib/src/city/rules.dart';
import 'bots.dart';
import 'night_sim.dart';
import 'sim_rules.dart';

/// Nights per equivalence check.
const seedCount = 50;

/// A tile price no player can afford in these checks, so a stop pays only the save bonus and no tile is built.
const unaffordableTileBolts = 100;

void check(String name, bool ok) {
  if (ok) {
    print('PASS $name');
  } else {
    print('FAIL $name');
    exitCode = 1;
  }
}

/// Scores 1 every game (no noise): on a team round the even seats win.
const strong = BotProfile(
  name: 'strong',
  skill: 1,
  noise: 0,
  saveChance: 0,
  roadworksChance: 0,
  gatePolicy: GatePolicy.leader,
  noGateChance: 1,
);

/// Scores 0 every game (no noise): on a team round the odd seats lose to [strong].
const weak = BotProfile(
  name: 'weak',
  skill: 0,
  noise: 0,
  saveChance: 0,
  roadworksChance: 0,
  gatePolicy: GatePolicy.leader,
  noGateChance: 1,
);

/// Scores 0 every game (no noise): every team round is a draw.
const level = BotProfile(
  name: 'level',
  skill: 0,
  noise: 0,
  saveChance: 0,
  roadworksChance: 0,
  gatePolicy: GatePolicy.leader,
  noGateChance: 1,
);

/// Whether two nights ended the same: the tiles and Bolts after every stop, the crews, the gates, the champions and the
/// team rounds.
bool sameNight(NightResult a, NightResult b) =>
    a.tilesAfterGame.toString() == b.tilesAfterGame.toString() &&
    a.bolts.join(',') == b.bolts.join(',') &&
    a.roadworksCrews == b.roadworksCrews &&
    a.roadworksUsers.toString() == b.roadworksUsers.toString() &&
    a.gatedPlayer == b.gatedPlayer &&
    a.gatesReceived.join(',') == b.gatesReceived.join(',') &&
    a.champions.toString() == b.champions.toString() &&
    a.teamRounds == b.teamRounds;

void main() {
  final city = CityRules.standard;
  final rules = SimRules(
    city: cityRulesWith(city, tileCost: unaffordableTileBolts),
  );
  final win = teamWinnerBolts;
  final lose = teamLoserBolts;
  final draw = teamDrawBolts;
  final last = city.lastGameMultiplier;
  final save = city.saveBonus;

  // (a) p = 0 (the default): the same nights as an explicit p = 0 config, and no team round is played.
  final mixedProfiles = [adultBot, childBot, adultBot, childBot];
  final defaultConfig = NightConfig(
    rules: SimRules(city: city),
    profiles: mixedProfiles,
    games: city.nightGames,
  );
  final zeroConfig = NightConfig(
    rules: SimRules(city: city),
    profiles: mixedProfiles,
    games: city.nightGames,
    teamRoundChance: 0,
  );
  var identical = true;
  var zeroTeamRounds = 0;
  for (var seed = 1; seed <= seedCount; seed++) {
    final plain = simulateNight(defaultConfig, seed);
    if (!sameNight(plain, simulateNight(zeroConfig, seed))) identical = false;
    zeroTeamRounds += plain.teamRounds;
  }
  check(
    'p = 0: the default config gives the same NightResult as an explicit p = 0 config for $seedCount seeds',
    identical && defaultConfig.teamRoundChance == 0,
  );
  check('p = 0: no team round is played', zeroTeamRounds == 0);

  // (b) p = 1, 4 players, two games: the even seats win game 1 (a team win) and game 2 (the last game, doubled). The
  // last place (p3) saves at both stops. Bolts after the night: p0 and p2 earn win * (1 + last), p1 and p3 earn
  // lose * (1 + last), and p3 adds two save bonuses.
  final twoGames = simulateNight(
    NightConfig(
      rules: rules,
      profiles: [strong, weak, strong, weak],
      games: 2,
      teamRoundChance: 1,
    ),
    1,
  );
  check(
    'p = 1, 4 players: winners earn teamWinnerBolts and losers teamLoserBolts in each game (last game doubled)',
    twoGames.bolts.join(',') ==
            '${win + win * last},${lose + lose * last},${win + win * last},${lose + lose * last + 2 * save}' &&
        twoGames.teamRounds == 2,
  );

  // (c) the last game: a one-game night pays the team win and loss doubled by lastGameMultiplier.
  final oneGame = simulateNight(
    NightConfig(
      rules: rules,
      profiles: [strong, weak, strong, weak],
      games: 1,
      teamRoundChance: 1,
    ),
    1,
  );
  check(
    'last game: a team win and a team loss are doubled by lastGameMultiplier',
    oneGame.bolts.join(',') ==
            '${win * last},${lose * last},${win * last},${lose * last + save}' &&
        oneGame.teamRounds == 1,
  );

  // (d) a draw: equal sums pay every player teamDrawBolts, doubled in the last game.
  final drawNight = simulateNight(
    NightConfig(
      rules: rules,
      profiles: [level, level, level, level],
      games: 1,
      teamRoundChance: 1,
    ),
    1,
  );
  check(
    'a draw: every player earns teamDrawBolts (doubled in the last game)',
    drawNight.bolts.join(',') ==
            '${draw * last},${draw * last},${draw * last},${draw * last + save}' &&
        drawNight.teamRounds == 1,
  );

  // (e) 3 players: a team round is never played, so p = 1 gives the same nights as p = 0.
  final threeProfiles = [adultBot, childBot, adultBot];
  final threeTeam = NightConfig(
    rules: SimRules(city: city),
    profiles: threeProfiles,
    games: 3,
    teamRoundChance: 1,
  );
  final threeSolo = NightConfig(
    rules: SimRules(city: city),
    profiles: threeProfiles,
    games: 3,
  );
  var noTeamRound = true;
  var sameAsSolo = true;
  for (var seed = 1; seed <= seedCount; seed++) {
    final team = simulateNight(threeTeam, seed);
    if (team.teamRounds != 0) noTeamRound = false;
    if (!sameNight(team, simulateNight(threeSolo, seed))) sameAsSolo = false;
  }
  check('3 players with p = 1: never a team round', noTeamRound);
  check('3 players with p = 1: the same nights as p = 0', sameAsSolo);

  // (g) determinism: the same config and seed give equal results, with team rounds (p = 0.5, 6 players).
  final sixConfig = NightConfig(
    rules: SimRules(city: city),
    profiles: [adultBot, childBot, adultBot, childBot, adultBot, childBot],
    games: 3,
    teamRoundChance: 0.5,
  );
  var repeatable = true;
  var played = 0;
  for (var seed = 1; seed <= seedCount; seed++) {
    final first = simulateNight(sixConfig, seed);
    if (!sameNight(first, simulateNight(sixConfig, seed))) repeatable = false;
    played += first.teamRounds;
  }
  check(
    'p = 0.5, 6 players: the same config and seed give the same NightResult for $seedCount seeds',
    repeatable,
  );
  check(
    'p = 0.5, 6 players: team rounds are played in those nights',
    played > 0,
  );
}
