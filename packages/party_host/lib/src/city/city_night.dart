/// One City Rush night as data: the rules it plays by, its board of one road per start, each player's
/// token and Bolts, and the games played so far. The night's flow (screens, gate game, stops) is not
/// here; this class holds the state and applies `rules.dart` to it, importing only the City files.
library;

import 'package:game_kit/game_kit.dart' show RoundResult;
import 'package:toy_look/toy_look.dart' show LookChoice, ToyPalette, paletteFor;

import '../bolts_setting.dart' show withBoltsValues;
import '../look_settings.dart' show MapTime;
import '../night/champion.dart' show ChampionResult;
import 'board.dart';
import 'city_night_json.dart';
import 'rules.dart';
import 'structures.dart';
import 'stubs.dart';

part 'city_night_restore.dart';

/// One City Rush night. Build one with [CityNight.start]; it keeps its tokens, Bolts and game count.
final class CityNight {
  CityNight._({
    required this.rules,
    required List<String> playerIds,
    required this._tokens,
    required this._decider,
    required this._startPlayers,
    required this._firstGameDay,
  }) : board = boardOf(rules),
       _playerIds = playerIds,
       _bolts = {for (final id in playerIds) id: 0},
       _built = {for (final id in playerIds) id: 0};

  /// Starts a night for [playerIds], in slot order, each on their own start road at tile 0 with no Bolts.
  /// Throws [ArgumentError] when there are no players, more players than starts, or a duplicate id. The night plays
  /// by [baseRules] (the standard rules, or the host's Bolts settings on them), priced for the player count.
  /// [firstGameDay] is the board time of game 0 for the Map setting Mix (see [firstGameIsDay]).
  factory CityNight.start({
    required List<String> playerIds,
    bool kids = false,
    ChampionDecider decider = const StubChampionDecider(),
    CityRules baseRules = CityRules.standard,
    bool firstGameDay = false,
  }) {
    final rules = baseRules.forPlayers(playerIds.length, kids: kids);
    final distinctIds = _distinctIds(playerIds);
    final starts = assignStarts(distinctIds);
    return CityNight._(
      rules: rules,
      playerIds: List.of(distinctIds),
      tokens: {
        for (final entry in starts.entries) entry.key: Token(playerId: entry.key, roadId: entry.value, tilePosition: 0),
      },
      decider: decider,
      startPlayers: playerIds.length,
      firstGameDay: firstGameDay,
    );
  }

  /// The rules this night plays by, priced for its player count.
  final CityRules rules;

  /// The board: one road for each start, with no gate placed.
  final Board board;
  final List<String> _playerIds;
  final Map<String, Token> _tokens;
  final Map<String, int> _bolts;

  /// How many tiles each player has built on their road, from 0 to [CityRules.roadLength].
  final Map<String, int> _built;
  final ChampionDecider _decider;

  /// The player count the rules were priced for at the start; a late join does not change it.
  final int _startPlayers;

  /// Whether game 0 is a day board, fixed at night start; the Mix setting alternates from it (see [boardTimeFor]).
  final bool _firstGameDay;

  /// Whether game [gameIndex] (0 for the first game of the night) is played on a day board, for the Map setting
  /// [mapTime]. Day is always day and Night always night. Mix gives game 0 the time fixed at night start and
  /// alternates from there. This is the only board-time rule.
  bool boardTimeFor(int gameIndex, {required MapTime mapTime}) =>
      boardIsDay(mapTime, gameIndex: gameIndex, firstGameDay: _firstGameDay);

  /// The player count the rules were priced for at the start; the `city` message sends it to rebuild them.
  int get startPlayers => _startPlayers;
  int _gamesPlayed = 0;
  Map<String, int> _lastPlaces = const {};
  final List<CityStructure> _structures = [];

  /// The winner structures so far, oldest first. They are cosmetic: no rule reads them.
  List<CityStructure> get structures => List.unmodifiable(_structures);

  /// Gives each winner of [result] (only a player of the night) one structure on a free ground tile, after
  /// [applyRound] has counted the game; the kind follows [structureKindOf]. A round with no winner adds none, and a
  /// full board adds none. Winners go in sorted order, so the same night and result give the same tiles.
  void placeStructures(RoundResult result) {
    final taken = {for (final structure in _structures) structure.cell};
    for (final id in result.winners.where(_tokens.containsKey).toList()..sort()) {
      final cell = structureCell(roadId: _tokens[id]!.roadId, built: tilesBuilt(id), taken: taken);
      if (cell == null) continue;
      taken.add(cell);
      _structures.add(CityStructure(ownerId: id, kind: structureKindOf(result, id), cell: cell, round: _gamesPlayed));
    }
  }

  /// The game number whose stop is committed (its builds are applied and saved); 0 when none is.
  int _stopDone = 0;

  /// Whether the stop after game [round] is committed, so a restart must not run it again.
  bool stopCommitted(int round) => _stopDone == round;

  /// Records that the stop after game [round] is committed; the caller saves the night.
  void markStopDone(int round) => _stopDone = round;

  /// How many games of the night have been played so far.
  int get gamesPlayed => _gamesPlayed;

  /// Each player's place in the last round applied: the round's places, a team winner 1 and a loser 2, and
  /// everyone 1 in a drawn team round. Empty until a round is applied; kept in the save (see [toJson]).
  Map<String, int> get lastPlaces => Map.unmodifiable(_lastPlaces);

  /// The Bolts [playerId] holds, zero for a player not in the night.
  int bolts(String playerId) => _bolts[playerId] ?? 0;

  /// The token of [playerId], or null when the night has no such player.
  Token? tokenOf(String playerId) => _tokens[playerId];

  /// The ids of the players in the night, in slot order, a late joiner last.
  List<String> get playerIds => List.unmodifiable(_playerIds);

  /// The tiles [playerId] has built on their road, zero for a player not in the night.
  int tilesBuilt(String playerId) => _built[playerId] ?? 0;

  /// The tiles of [playerId]'s road still to build, the Plaza included: road length less [tilesBuilt].
  int tilesLeft(String playerId) => rules.roadLength - tilesBuilt(playerId);

  /// Whether a closed gate stands on the next tile [playerId] would build; while it does, [build] throws.
  bool nextTileGated(String playerId) {
    final gate = board.gate;
    final token = _tokens[playerId];
    if (gate == null || board.gateOpen || token == null) return false;
    return gate.roadId == token.roadId && gate.tileIndex == tilesBuilt(playerId);
  }

  /// Builds [count] tiles for [playerId], spending [count] times the tile cost and moving the token onto the last
  /// built tile; an absent player does not build or pay. Throws [ArgumentError] when [count] is below 1, above the
  /// build cap or more than [tilesLeft]; [StateError] when Bolts are short or the next tile is gated; no change.
  void build(String playerId, int count) {
    final token = _tokens[playerId];
    if (token == null) {
      throw ArgumentError.value(playerId, 'playerId', 'the night has no token for this player');
    }
    if (token.absent) return;
    if (count < 1 || count > rules.buildCap) {
      throw ArgumentError.value(count, 'count', 'a build is 1 to ${rules.buildCap} tiles');
    }
    if (count > tilesLeft(playerId)) {
      throw ArgumentError.value(count, 'count', 'only ${tilesLeft(playerId)} tiles are left to build');
    }
    if (nextTileGated(playerId)) {
      throw StateError('$playerId\'s next tile is gated, so it cannot be built until the gate opens');
    }
    spend(playerId, tileBuildCost(count, tileCost: rules.tileCost));
    final built = tilesBuilt(playerId) + count;
    _built[playerId] = built;
    moveToken(playerId, built - 1);
  }

  /// Whether the Roadworks card is offered to [playerId] at a stop (M17 stop3b): last place of the last round
  /// ([lastPlaces], ties all), present, a tile left to build, and [roadworksOffered]. False when no round is applied.
  bool roadworksFor(String id) {
    final place = _lastPlaces[id];
    if (place == null || isAbsent(id) || tilesLeft(id) < 1) return false;
    final lowestPlace = _lastPlaces.values.reduce((a, b) => a > b ? a : b);
    return roadworksOffered(place: place, lowestPlace: lowestPlace, rules: rules, nextTileGated: nextTileGated(id));
  }

  /// The road crew's free build (M17 stop3b): [build] one tile of [playerId]'s road with no Bolts. An absent player
  /// does not build. Throws [StateError] when the road is complete or the next tile is gated.
  void crewBuild(String playerId) {
    final token = _tokens[playerId];
    if (token == null) {
      throw ArgumentError.value(playerId, 'playerId', 'the night has no token for this player');
    }
    if (token.absent) return;
    if (tilesLeft(playerId) < 1) {
      throw StateError('$playerId\'s road is complete, so the road crew has no tile to lay');
    }
    if (nextTileGated(playerId)) {
      throw StateError('$playerId\'s next tile is gated, so the road crew cannot lay it until the gate opens');
    }
    final built = tilesBuilt(playerId) + 1;
    _built[playerId] = built;
    moveToken(playerId, built - 1);
  }

  /// Adds the save bonus to [playerId]'s Bolts, for a save or an auto-save. Throws [ArgumentError] for a non-player.
  void saveBolts(String playerId) {
    if (!_tokens.containsKey(playerId)) {
      throw ArgumentError.value(playerId, 'playerId', 'the night has no token for this player');
    }
    _bolts[playerId] = bolts(playerId) + rules.saveBonus;
  }

  /// The tiles of the road [playerId]'s token walks. Throws [ArgumentError] for a player not in the night.
  List<Tile> roadOf(String playerId) {
    final token = _tokens[playerId];
    if (token == null) {
      throw ArgumentError.value(playerId, 'playerId', 'the night has no token for this player');
    }
    return _roadOfToken(token);
  }

  /// Plays one game and returns each player's Bolts for it. A [teamDraw] pays everyone [teamDrawBolts] and ignores
  /// [teamWinners]; else [teamWinners] (when given) earns the team Bolts, and [placing] the place Bolts. Throws
  /// [StateError] when the games are played or [placing] omits a player; [ArgumentError] for a non-player winner.
  Map<String, int> applyRound(RoundPlacing placing, {Set<String>? teamWinners, bool teamDraw = false}) {
    if (_gamesPlayed >= rules.nightGames) {
      throw StateError('a night has ${rules.nightGames} games, and all of them are played');
    }
    if (!teamDraw && teamWinners != null && !teamWinners.every(_playerIds.contains)) {
      throw ArgumentError.value(teamWinners, 'teamWinners', 'every winner must be a player of the night');
    }
    final isLastGame = _gamesPlayed + 1 == rules.nightGames;
    final awards = <String, int>{};
    final places = <String, int>{};
    if (teamDraw) {
      for (final id in _playerIds) {
        awards[id] = teamDrawBolts * (isLastGame ? rules.lastGameMultiplier : 1);
        places[id] = 1;
      }
    } else if (teamWinners != null) {
      for (final id in _playerIds) {
        awards[id] = teamPlacementBolts(won: teamWinners.contains(id), isLastGame: isLastGame, rules: rules);
        places[id] = teamWinners.contains(id) ? 1 : 2;
      }
    } else {
      final placed = placing.placeRound(_playerIds);
      for (final id in _playerIds) {
        final place = placed[id] ?? (throw StateError('the placing left out player $id'));
        awards[id] = placementBolts(place, isLastGame: isLastGame, rules: rules);
        places[id] = place;
      }
    }
    _gamesPlayed++;
    for (final entry in awards.entries) {
      _bolts[entry.key] = bolts(entry.key) + entry.value;
    }
    _lastPlaces = places;
    return Map.unmodifiable(awards);
  }

  /// Takes [bolts] from [playerId]. Throws [ArgumentError] for a non-player or negative [bolts], [StateError] if short.
  void spend(String playerId, int bolts) {
    if (!_tokens.containsKey(playerId)) {
      throw ArgumentError.value(playerId, 'playerId', 'the night has no token for this player');
    }
    if (bolts < 0) {
      throw ArgumentError.value(bolts, 'bolts', 'a spend cannot be negative');
    }
    final held = this.bolts(playerId);
    if (held < bolts) {
      throw StateError('$playerId holds $held Bolts, fewer than the $bolts to spend');
    }
    _bolts[playerId] = held - bolts;
  }

  /// Moves [playerId]'s token to [tilePosition] on its own road; a missing or absent token does not move.
  /// Throws [RangeError] when [tilePosition] is not a tile of the road.
  void moveToken(String playerId, int tilePosition) {
    final token = _tokens[playerId];
    if (token == null || token.absent) return;
    final lastIndex = _roadOfToken(token).length - 1;
    if (tilePosition < 0 || tilePosition > lastIndex) {
      throw RangeError.range(tilePosition, 0, lastIndex, 'tilePosition');
    }
    _tokens[playerId] = Token(playerId: playerId, roadId: token.roadId, tilePosition: tilePosition);
  }

  /// Sets [playerId]'s token away ([absent] true) or back; an away token holds still. Throws [ArgumentError] if none.
  void setAbsent(String playerId, bool absent) {
    final token = _tokens[playerId];
    if (token == null) {
      throw ArgumentError.value(playerId, 'playerId', 'the night has no token for this player');
    }
    _tokens[playerId] = Token(
      playerId: playerId,
      roadId: token.roadId,
      tilePosition: token.tilePosition,
      absent: absent,
    );
  }

  /// Whether [playerId] is away. False for a player with no token.
  bool isAbsent(String playerId) => _tokens[playerId]?.absent ?? false;

  /// Adds [playerId] mid-night on the first start road no player owns. The token starts at the slowest present player's tile
  /// ([lateJoinTilePosition]) with the fewest Bolts any present player holds; with nobody present, all players count.
  /// Returns the road's id. Throws [StateError] when the id is already in the night or every road is owned.
  String lateJoin(String playerId) {
    if (_tokens.containsKey(playerId)) {
      throw StateError('$playerId is already in the night');
    }
    final ownedRoads = {for (final token in _tokens.values) token.roadId};
    final freeRoads = _allStarts(rules).where((start) => !ownedRoads.contains(start)).toList();
    if (freeRoads.isEmpty) {
      throw StateError('every start road of the night is owned, so no player can join');
    }
    final present = _tokens.values.where((token) => !token.absent).toList();
    final judged = present.isEmpty ? _tokens.values.toList() : present;
    final slowest = lateJoinTilePosition([for (final token in judged) token.tilePosition]);
    final fewestBuilt = [for (final token in judged) tilesBuilt(token.playerId)].reduce((a, b) => a < b ? a : b);
    _tokens[playerId] = Token(playerId: playerId, roadId: freeRoads.first, tilePosition: slowest);
    _playerIds.add(playerId);
    _bolts[playerId] = [for (final token in judged) bolts(token.playerId)].reduce((a, b) => a < b ? a : b);
    _built[playerId] = fewestBuilt;
    return freeRoads.first;
  }

  /// The players in final order with their place: token tile, whether it reached the Plaza, and Bolts held.
  List<FinalPlace> finalRanking() => rankFinal([
    for (final token in _tokens.values)
      (
        playerId: token.playerId,
        reachedPlaza: _tilesToPlaza(token) == 0,
        distanceTiles: token.tilePosition,
        boltsLeft: bolts(token.playerId),
      ),
  ]);

  /// The champions of the night, as the [ChampionDecider] names them from tiles to the Plaza and Bolts.
  Set<String> champions() => championResult().ids;

  /// The champions of the night and the chain step that decided them, from the [ChampionDecider].
  ChampionResult championResult() => _decider.decide([
    for (final token in _tokens.values)
      CityChampionEntry(playerId: token.playerId, plazaDistance: _tilesToPlaza(token), bolts: bolts(token.playerId)),
  ]);

  /// The night as JSON, for [tryFromJson]: games played, kids flag, start player count, player ids in
  /// slot order, each token, each player's Bolts, built tiles and last-round place, and the gate when one is placed.
  Map<String, Object?> toJson() => {
    'gamesPlayed': _gamesPlayed,
    'kids': rules.kidsPreset,
    'startPlayers': _startPlayers,
    'tileCost': rules.tileCost,
    'placeBolts': List<int>.of(rules.placementBolts),
    'saveBonus': rules.saveBonus,
    'owners': List<String>.of(_playerIds),
    'tokens': [for (final token in _tokens.values) tokenJson(token)],
    'bolts': Map<String, int>.of(_bolts),
    'built': Map<String, int>.of(_built),
    'lastPlaces': Map<String, int>.of(_lastPlaces),
    'stopDone': _stopDone,
    'structures': [for (final structure in _structures) structureJson(structure)],
    'gate': gateJson(board),
    'firstGameDay': _firstGameDay,
  };

  /// The night [json] holds, as [toJson] wrote it, with [decider] naming its champions. Returns null when any
  /// part is missing, of the wrong kind, or does not fit the board: a token off its start road, Bolts for a
  /// non-player, a start count outside 1 to the owners, or a gate off the board. Last-round places that are
  /// missing or bad are left out, and do not refuse the save.
  static CityNight? tryFromJson(Object? json, {ChampionDecider decider = const StubChampionDecider()}) =>
      _restoreNight(json, decider);

  /// The tiles between [token] and the Plaza of its road.
  int _tilesToPlaza(Token token) => _roadOfToken(token).length - 1 - token.tilePosition;

  /// The tiles of the road [token] walks.
  List<Tile> _roadOfToken(Token token) => board.districts.firstWhere((district) => district.id == token.roadId).road;
}

/// Whether game 0 of a night started now is a day board: the Look palette at night start, Sunny is day and Night is
/// night, and Auto resolves by [nightStart] on the device's clock (see [paletteFor]).
bool firstGameIsDay(LookChoice look, DateTime nightStart) => paletteFor(look, nightStart) == ToyPalette.sunny;

/// Whether game [gameIndex] is a day board for the Map setting [mapTime], given the time of game 0 ([firstGameDay]).
/// [CityNight.boardTimeFor] and the lobby (which has no night yet) both use it: it is the one board-time rule.
bool boardIsDay(MapTime mapTime, {required int gameIndex, required bool firstGameDay}) => switch (mapTime) {
  MapTime.day => true,
  MapTime.night => false,
  MapTime.mix => gameIndex.isEven ? firstGameDay : !firstGameDay,
};

/// The player ids, checked: each listed once. Throws [ArgumentError] otherwise.
List<String> _distinctIds(List<String> playerIds) {
  if (playerIds.toSet().length != playerIds.length) {
    throw ArgumentError.value(playerIds, 'playerIds', 'a player id must be listed only once');
  }
  return playerIds;
}

/// Every start road on a night: the corners, then the lane beside each corner, in slot order.
List<String> _allStarts(CityRules rules) => [
  ...rules.corners,
  for (final corner in rules.corners) '$corner${rules.laneSuffix}',
];

/// The district for [start]: [CityRules.roadLength] tiles under [start], the last the Plaza; [laneOf] is its corner.
District _startRoad(String start, CityRules rules, {String? laneOf}) => District(
  id: start,
  laneOf: laneOf,
  road: [for (var index = 1; index < rules.roadLength; index++) Tile('$start/t$index'), Plaza('$start/plaza')],
);

/// The board of a night on [rules]: one road per start, corners first, then each lane, with no gate placed.
Board boardOf(CityRules rules) => Board(
  districts: [
    for (final corner in rules.corners) _startRoad(corner, rules),
    for (final corner in rules.corners) _startRoad('$corner${rules.laneSuffix}', rules, laneOf: corner),
  ],
);
