/// The City Rush night simulator: plays one seeded night of bot players, each on their own road, and reports what
/// happened. The model is docs/briefs/m17/board3c/sim-model-v2.md; every shipping rule value is read from [CityRules]
/// and the rules under test from [SimRules].
///
/// The gate and Roadworks rules are owner rules (Nov 27, see [SimRules]: a gate stops Roadworks, and opening a gate
/// costs a tile's Bolts).
/// The gate goes on before that stop's Builds (owner rule, Nov 27).
import 'dart:math';

import '../../packages/party_host/lib/src/city/rules.dart';
import '../../packages/party_host/lib/src/city/stubs.dart';
import 'bots.dart';
import 'night_types.dart';
import 'plaza_rank.dart';
import 'sim_rules.dart';
import 'stop_app.dart';
import 'stop_model.dart';

export 'night_types.dart';
export 'plaza_rank.dart';

/// Added to a night's seed for the bots' last-place decision stream, so decisions never draw from the performance stream.
const choiceSeedOffset = 1000003;

/// Added to a night's seed for the gate pick stream, so a gate never changes any other decision of the night.
const gateSeedOffset = 2000003;

/// Added to a night's seed for the team round stream, so a team round never changes any other draw of the night.
const teamSeedOffset = 3000003;

/// The fewest players a night needs for a team round: the sides are even and odd seats, two players each at least.
const minTeamPlayers = 4;

/// Plays one night of [config] from [seed] and returns what happened. The same config and seed always give the same
/// result; the performances use one random stream, the last-place decisions another and the gate pick a third, so
/// decisions do not change the games and the gate does not change the other decisions' draws.
NightResult simulateNight(NightConfig config, int seed) {
  final night = _Night(config, seed);
  final rules = config.rules;
  // The shipping gate game on a shipping-length night; a shorter test night keeps the middle game.
  final gateGame = config.games == rules.city.nightGames
      ? rules.city.gateGame
      : (config.games + 1) ~/ 2;
  final midGame = max(1, config.games ~/ 2);
  final tilesAfterGame = <List<int>>[];
  var midLeaders = <String>{};
  var midLast = '';
  int? firstPlazaGame;
  final arrivalStop = List<int?>.filled(config.profiles.length, null);
  final brokeStops = List.filled(config.profiles.length, 0);
  for (var game = 1; game <= config.games; game++) {
    final order = night.playGame(game);
    if (game == gateGame && rules.gateOn) night.placeGate(order.first);
    final boltsAtStop = List.of(night.bolts);
    for (var player = 0; player < boltsAtStop.length; player++) {
      if (boltsAtStop[player] < rules.city.tileCost) brokeStops[player]++;
    }
    night.stop(order);
    if (game == midGame) {
      final mid = night.ranking();
      midLeaders = {
        for (final entry in mid)
          if (entry.place == 1) entry.playerId,
      };
      midLast = mid.last.playerId;
    }
    tilesAfterGame.add(List.of(night.tiles));
    if (firstPlazaGame == null && night.tiles.contains(rules.city.roadLength))
      firstPlazaGame = game;
    for (var player = 0; player < arrivalStop.length; player++) {
      if (arrivalStop[player] == null &&
          night.tiles[player] == rules.city.roadLength)
        arrivalStop[player] = game;
    }
  }
  final finalPlaces = night.ranking();
  final champions = {
    for (final entry in finalPlaces)
      if (entry.place == 1) entry.playerId,
  };
  final v3Places = rankPlazaFirst([
    for (var player = 0; player < arrivalStop.length; player++)
      (
        playerId: night.ids[player],
        arrivalStop: arrivalStop[player],
        distanceTiles: night.tiles[player],
        boltsLeft: night.bolts[player],
      ),
  ]);
  final championsV3 = {
    for (final entry in v3Places)
      if (entry.place == 1) entry.playerId,
  };
  final gated = night.gatesReceived.indexWhere((count) => count > 0);
  return NightResult(
    games: config.games,
    tiles: List.of(night.tiles),
    bolts: List.of(night.bolts),
    tilesAfterGame: tilesAfterGame,
    finalPlaces: finalPlaces,
    champions: champions,
    midLeaders: midLeaders,
    midLast: midLast,
    firstPlazaGame: firstPlazaGame,
    gatedPlayer: gated < 0 ? null : night.ids[gated],
    gatesReceived: List.of(night.gatesReceived),
    roadworksUsers: night.roadworksUsers,
    roadworksCrews: night.roadworksCrews,
    leaderReachedPlaza: champions.any(
      (id) => night.tiles[night.ids.indexOf(id)] == rules.city.roadLength,
    ),
    teamRounds: night.teamRounds,
    arrivalStop: arrivalStop,
    championsV3: championsV3,
    brokeStops: brokeStops,
  );
}

/// The state of one night while it plays. Every per-player list is indexed like [NightConfig.profiles].
final class _Night {
  /// Starts a night with every player at no tiles, no Bolts and no gate.
  _Night(this.config, int seed)
    : perfRandom = Random(seed),
      choiceRandom = Random(seed + choiceSeedOffset),
      gateRandom = Random(seed + gateSeedOffset),
      teamRandom = Random(seed + teamSeedOffset),
      ids = [
        for (var index = 0; index < config.profiles.length; index++) 'p$index',
      ],
      tiles = List.filled(config.profiles.length, 0),
      bolts = List.filled(config.profiles.length, 0),
      gated = List.filled(config.profiles.length, false),
      gatesReceived = List.filled(config.profiles.length, 0),
      lastPlaces = List.filled(config.profiles.length, 0);

  final NightConfig config;

  /// The stream for game performances only.
  final Random perfRandom;

  /// The stream for the last-place decisions.
  final Random choiceRandom;

  /// The stream for the gate pick.
  final Random gateRandom;

  /// The stream for the team round draws; read only when [NightConfig.teamRoundChance] is above 0.
  final Random teamRandom;

  /// Each player's place in the last game played: a solo round ranks the scores 1..n, a team round gives the winning
  /// side 1 and the losing side 2 (every player places 1 on a drawn team round).
  List<int> lastPlaces;

  /// The number of team rounds played so far.
  var teamRounds = 0;

  /// One id per player, in player order.
  final List<String> ids;

  final List<int> tiles;
  final List<int> bolts;

  /// Whether a gate stands on each player's next unbuilt tile.
  final List<bool> gated;
  final List<int> gatesReceived;
  final Set<String> roadworksUsers = {};
  var roadworksCrews = 0;

  SimRules get rules => config.rules;

  CityRules get city => rules.city;

  int get playerCount => ids.length;

  /// Plays one game's performances and places, and pays its Bolts. Returns the player indices, best first; ties go to
  /// the lower index. A team round (drawn by [_drawsTeamRound]) pays through [_payTeamRound]; any other game is a solo
  /// round.
  List<int> playGame(int game) {
    final scores = [
      for (final profile in config.profiles) profile.performance(perfRandom),
    ];
    final order = List.generate(playerCount, (index) => index)
      ..sort((a, b) {
        final byScore = scores[b].compareTo(scores[a]);
        return byScore != 0 ? byScore : a.compareTo(b);
      });
    for (var rank = 0; rank < playerCount; rank++) {
      lastPlaces[order[rank]] = rank + 1;
    }
    final isLastGame = game == config.games;
    if (_drawsTeamRound()) {
      teamRounds++;
      _payTeamRound(scores, isLastGame: isLastGame);
      return order;
    }
    final placing = const StubRoundPlacing().placeRound([
      for (final player in order) ids[player],
    ]);
    placing.forEach((id, place) {
      bolts[ids.indexOf(id)] += placementBolts(
        place,
        isLastGame: isLastGame,
        rules: city,
      );
    });
    return order;
  }

  /// Whether the game being played is a team round: one draw from [teamRandom] per game, and none at all when the
  /// chance is 0 or the night has fewer than [minTeamPlayers] players.
  bool _drawsTeamRound() {
    final chance = config.teamRoundChance;
    if (chance <= 0 || playerCount < minTeamPlayers) return false;
    return teamRandom.nextDouble() < chance;
  }

  /// Pays a team round. Even seats form one side and odd seats the other; the side with the higher sum of scores wins,
  /// and equal sums draw. A win or a loss pays [teamPlacementBolts]; a draw pays every player [teamDrawBolts], both
  /// doubled in the last game by the app's rule (city_night.dart applyRound).
  void _payTeamRound(List<double> scores, {required bool isLastGame}) {
    final evenSum = _sideSum(scores, 0);
    final oddSum = _sideSum(scores, 1);
    final isDraw = evenSum == oddSum;
    final winningSide = evenSum > oddSum ? 0 : 1;
    for (var player = 0; player < playerCount; player++) {
      final isWinner = player % 2 == winningSide;
      bolts[player] += isDraw
          ? teamDrawBolts * (isLastGame ? city.lastGameMultiplier : 1)
          : teamPlacementBolts(
              won: isWinner,
              isLastGame: isLastGame,
              rules: city,
            );
      lastPlaces[player] = isDraw || isWinner ? 1 : 2;
    }
  }

  /// The sum of the scores of the seats on [side] (0 for even seats, 1 for odd seats).
  double _sideSum(List<double> scores, int side) {
    var sum = 0.0;
    for (var player = 0; player < playerCount; player++) {
      if (player % 2 == side) sum += scores[player];
    }
    return sum;
  }

  /// The winner of the gate game picks one rival (or nobody); the gate goes on that rival's next unbuilt tile. Only a
  /// rival with an unbuilt tile and no gate can be picked, ranked best first by [rankFinal].
  void placeGate(int winner) {
    final candidates = [
      for (var rival = 0; rival < playerCount; rival++)
        if (rival != winner && tiles[rival] < city.roadLength && !gated[rival])
          rival,
    ];
    final ranked = rankFinal([
      for (final rival in candidates)
        (
          playerId: ids[rival],
          reachedPlaza: tiles[rival] == city.roadLength,
          distanceTiles: tiles[rival],
          boltsLeft: bolts[rival],
        ),
    ]);
    final rivals = [for (final entry in ranked) ids.indexOf(entry.playerId)];
    final target = config.profiles[winner].chooseGateTarget(
      gateRandom,
      rivals: rivals,
    );
    if (target == null) return;
    gated[target] = true;
    gatesReceived[target] += 1;
  }

  /// Runs the stop after a game. Only the last place chooses: Build, Save or Roadworks. Then everyone builds, best place
  /// first. The app stop offers Roadworks to every seat on the lowest place ([lastPlaces]), so a whole losing team of a
  /// team round can send a crew; the old StopModel.v3 stop still offers it to the last seat in [order] only.
  void stop(List<int> order) {
    if (config.stopModel == StopModel.app) {
      roadworksCrews += stopApp(
        StopState(
          order: order,
          bolts: bolts,
          tiles: tiles,
          gated: gated,
          ids: ids,
          places: lastPlaces,
        ),
        rules: rules,
        profiles: config.profiles,
        random: choiceRandom,
        roadworksUsers: roadworksUsers,
        strategies: config.strategies,
      );
      return;
    }
    final last = order.last;
    final variant = rules.roadworksInForce;
    final roadworksAvailable =
        variant.on &&
        roadworksOffered(
          place: playerCount,
          lowestPlace: playerCount,
          rules: city,
          nextTileGated: gated[last] && rules.gateBlocksRoadworks,
        ) &&
        bolts[last] >= variant.cost &&
        tiles[last] < city.roadLength;
    final choice = config.profiles[last].chooseLastPlace(
      choiceRandom,
      canBuild: buildActions(last, replaced: 0) > 0,
      roadworksAvailable: roadworksAvailable,
    );
    if (choice == LastPlaceChoice.save) bolts[last] += city.saveBonus;
    var replaced = 0;
    if (choice == LastPlaceChoice.roadworks) {
      bolts[last] -= variant.cost;
      tiles[last] += 1; // the crew lays the user's own next tile, no tile cost
      roadworksUsers.add(ids[last]);
      roadworksCrews += 1;
      if (variant.replacesBuild) replaced = 1;
    }
    for (final player in order) {
      if (choice == LastPlaceChoice.save && player == last) continue;
      build(player, replaced: player == last ? replaced : 0);
    }
  }

  /// The Build actions [player] may take: what its Bolts pay for up to the cap (one fewer when a Roadworks crew
  /// [replaced] a Build, not below 0), limited by the tiles left plus one for opening a gate.
  int buildActions(int player, {required int replaced}) {
    final affordable = tilesToBuy(bolts: bolts[player], rules: city) - replaced;
    final room = city.roadLength - tiles[player] + (gated[player] ? 1 : 0);
    return min(max(affordable, 0), room);
  }

  /// Builds for [player]. When a gate stands on its next tile, the first action only opens it (a tile's Bolts when
  /// [SimRules.gateOpeningCostsBolts], no tile); each other action lays one tile.
  void build(int player, {required int replaced}) {
    final actions = buildActions(player, replaced: replaced);
    if (actions <= 0) return;
    var tilesLaid = actions;
    if (gated[player]) {
      gated[player] = false;
      if (rules.gateOpeningCostsBolts)
        bolts[player] -= tileBuildCost(1, tileCost: city.tileCost);
      tilesLaid -= 1;
    }
    tiles[player] += tilesLaid;
    bolts[player] -= tileBuildCost(tilesLaid, tileCost: city.tileCost);
  }

  /// The ranking of every player now: the Plaza first, then the tiles built, then the Bolts held (see [rankFinal]).
  List<FinalPlace> ranking() => rankFinal([
    for (var player = 0; player < playerCount; player++)
      (
        playerId: ids[player],
        reachedPlaza: tiles[player] == city.roadLength,
        distanceTiles: tiles[player],
        boltsLeft: bolts[player],
      ),
  ]);
}
