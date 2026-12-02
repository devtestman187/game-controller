/// The config and result types of one City Rush night, split out of night_sim.dart; see that file for the model.
import '../../packages/party_host/lib/src/city/rules.dart';
import 'bots.dart';
import 'sim_rules.dart';
import 'stop_model.dart';
import 'strategies.dart';

/// What one night plays: its rules, one bot profile per player (in player order) and its games.
final class NightConfig {
  /// Creates a night config. [games] is the number of games in the night (the cap is 5); a stop follows each one.
  /// [teamRoundChance] is the chance that each game is a team round (see [_Night.playGame]); 0 plays none. [strategies]
  /// gives each seat its stop strategy; null (the default) keeps every seat on [BotProfile.chooseLastPlace].
  const NightConfig({
    required this.rules,
    required this.profiles,
    required this.games,
    this.stopModel = StopModel.v3,
    this.teamRoundChance = 0.0,
    this.strategies,
  });

  /// The rules the night plays.
  final SimRules rules;

  /// One bot per player, in player order: player `i` plays `profiles[i]`.
  final List<BotProfile> profiles;

  /// The number of games in the night; a stop follows each one.
  final int games;

  /// Which stop follows each game; the old v3 stop unless a night asks for [StopModel.app].
  final StopModel stopModel;

  /// The chance that a game is a team round, drawn once per game on a night of [minTeamPlayers] or more players. The
  /// sim's own assumption: the app does not say how often a team round comes, so 0 (the default) plays none.
  final double teamRoundChance;

  /// The stop strategy of each seat, in player order; null keeps every seat on [BotProfile.chooseLastPlace].
  final List<Strategy>? strategies;

  /// A copy of this config with [rules] replaced.
  NightConfig withRules(SimRules rules) => NightConfig(
    rules: rules,
    profiles: profiles,
    games: games,
    stopModel: stopModel,
    teamRoundChance: teamRoundChance,
    strategies: strategies,
  );
}

/// The outcome of one night. Per-player lists are in player order, the same order as [NightConfig.profiles].
final class NightResult {
  /// Creates a result. Built by [simulateNight]; the fields are described where they are declared.
  const NightResult({
    required this.games,
    required this.tiles,
    required this.bolts,
    required this.tilesAfterGame,
    required this.finalPlaces,
    required this.champions,
    required this.midLeaders,
    required this.midLast,
    required this.firstPlazaGame,
    required this.gatedPlayer,
    required this.gatesReceived,
    required this.roadworksUsers,
    required this.roadworksCrews,
    required this.leaderReachedPlaza,
    required this.arrivalStop,
    required this.championsV3,
    required this.brokeStops,
    this.teamRounds = 0,
  });

  /// The number of games in the night.
  final int games;

  /// Tiles built by each player after the last stop.
  final List<int> tiles;

  /// Bolts held by each player after the last stop.
  final List<int> bolts;

  /// Tiles built by each player after each stop: one list per game, in game order.
  final List<List<int>> tilesAfterGame;

  /// Every player's place in the final ranking; tied players share a place.
  final List<FinalPlace> finalPlaces;

  /// The ids of the champions: the players in place 1 of [finalPlaces].
  final Set<String> champions;

  /// The ids of the players in place 1 of the mid ranking, taken after the stop of the middle game.
  final Set<String> midLeaders;

  /// The id of the player last in the mid ranking.
  final String midLast;

  /// The first game whose stop leaves any player with a complete road, or null when none does.
  final int? firstPlazaGame;

  /// The id of the player the gate went on, or null when no gate was placed (no gate rule, kids night, no pick).
  final String? gatedPlayer;

  /// The number of gates each player's road received.
  final List<int> gatesReceived;

  /// The ids of the players who sent a Roadworks crew.
  final Set<String> roadworksUsers;

  /// The number of Roadworks crews that worked in the night.
  final int roadworksCrews;

  /// Whether any champion has a complete road.
  final bool leaderReachedPlaza;

  /// The stop at which each player's road first became complete (1-based game), or null when it never did. The app
  /// records no arrival order, so this is the sim's own record; the earliest one equals [firstPlazaGame].
  final List<int?> arrivalStop;

  /// The ids of the champions under the V3 tie chain: the place-1 players of [rankPlazaFirst]. The V0 champions
  /// ([champions]) still decide the night.
  final Set<String> championsV3;

  /// The number of stops at which each player held fewer Bolts than one tile costs, counted before that stop's Save or
  /// Build.
  final List<int> brokeStops;

  /// The number of games that were team rounds (always 0 unless [NightConfig.teamRoundChance] is above 0).
  final int teamRounds;
}
