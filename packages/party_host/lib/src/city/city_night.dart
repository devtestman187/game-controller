/// One City Rush night as data: the rules it plays by, its board of one road per start,
/// each player's token and Bolts, and the games played so far. The night's flow (the
/// screens, the gate game, the stops) is not here; this class holds the state and applies
/// the rules in `rules.dart` to it. It imports only the City files, so it stays testable alone.
library;

import 'board.dart';
import 'rules.dart';
import 'stubs.dart';

/// One City Rush night. Build one with [CityNight.start]; the night then keeps its tokens,
/// Bolts and game count as the games are played.
final class CityNight {
  CityNight._({
    required this.rules,
    required this.board,
    required List<String> playerIds,
    required this._tokens,
    required this._decider,
  }) : _playerIds = playerIds,
       _bolts = {for (final id in playerIds) id: 0};

  /// Starts a night for [playerIds], in slot order. Every player starts on their own start
  /// road at tile 0 with no Bolts. Throws [ArgumentError] when there are no players, more
  /// players than starts, or a player id listed twice.
  factory CityNight.start({
    required List<String> playerIds,
    bool kids = false,
    ChampionDecider decider = const StubChampionDecider(),
  }) {
    final rules = forNight(players: playerIds.length, kids: kids);
    final distinctIds = _distinctIds(playerIds);
    final starts = assignStarts(distinctIds);
    return CityNight._(
      rules: rules,
      board: _boardOf(rules),
      playerIds: List.of(distinctIds),
      tokens: {
        for (final entry in starts.entries) entry.key: Token(playerId: entry.key, roadId: entry.value, tilePosition: 0),
      },
      decider: decider,
    );
  }

  /// The rules this night plays by, priced for its player count.
  final CityRules rules;

  /// The board: one road for each start, with no gate placed.
  final Board board;

  final List<String> _playerIds;

  final Map<String, Token> _tokens;

  final Map<String, int> _bolts;

  final ChampionDecider _decider;

  int _gamesPlayed = 0;

  /// How many games of the night have been played so far.
  int get gamesPlayed => _gamesPlayed;

  /// The Bolts [playerId] holds, zero for a player not in the night.
  int bolts(String playerId) => _bolts[playerId] ?? 0;

  /// The token of [playerId], or null when the night has no such player.
  Token? tokenOf(String playerId) => _tokens[playerId];

  /// The tiles of the road [playerId]'s token walks. Throws [ArgumentError] when the night
  /// has no token for [playerId].
  List<Tile> roadOf(String playerId) {
    final token = _tokens[playerId];
    if (token == null) {
      throw ArgumentError.value(playerId, 'playerId', 'the night has no token for this player');
    }
    return _roadOfToken(token);
  }

  /// Plays one game: each player earns the Bolts for their place, or, when [teamWinners] is
  /// given, the team Bolts (winners in [teamWinners], losers the rest). Returns each player's
  /// Bolts earned this game. Throws [StateError] once the night's [CityRules.nightGames] games
  /// are played, when [placing] leaves out a player, and when [teamWinners] names someone who is
  /// not in the night (an [ArgumentError]). A throw leaves the game count and the Bolts as they were.
  Map<String, int> applyRound(RoundPlacing placing, {Set<String>? teamWinners}) {
    if (_gamesPlayed >= rules.nightGames) {
      throw StateError('a night has ${rules.nightGames} games, and all of them are played');
    }
    if (teamWinners != null && !teamWinners.every(_playerIds.contains)) {
      throw ArgumentError.value(teamWinners, 'teamWinners', 'every winner must be a player of the night');
    }
    final isLastGame = _gamesPlayed + 1 == rules.nightGames;
    final awards = <String, int>{};
    if (teamWinners == null) {
      final places = placing.placeRound(_playerIds);
      for (final id in _playerIds) {
        final place = places[id];
        if (place == null) {
          throw StateError('the placing left out player $id');
        }
        awards[id] = placementBolts(place, isLastGame: isLastGame, rules: rules);
      }
    } else {
      for (final id in _playerIds) {
        awards[id] = teamPlacementBolts(won: teamWinners.contains(id), isLastGame: isLastGame, rules: rules);
      }
    }
    _gamesPlayed++;
    for (final entry in awards.entries) {
      _bolts[entry.key] = bolts(entry.key) + entry.value;
    }
    return Map.unmodifiable(awards);
  }

  /// Takes [bolts] from [playerId]. Throws [ArgumentError] when [bolts] is negative and
  /// [StateError] when the player holds fewer than [bolts].
  void spend(String playerId, int bolts) {
    if (bolts < 0) {
      throw ArgumentError.value(bolts, 'bolts', 'a spend cannot be negative');
    }
    final held = this.bolts(playerId);
    if (held < bolts) {
      throw StateError('$playerId holds $held Bolts, fewer than the $bolts to spend');
    }
    _bolts[playerId] = held - bolts;
  }

  /// Moves [playerId]'s token to [tilePosition] on its own road. A player with no token, or
  /// whose token is absent, does not move. Throws [RangeError] when [tilePosition] is not a
  /// tile of the road.
  void moveToken(String playerId, int tilePosition) {
    final token = _tokens[playerId];
    if (token == null || token.absent) {
      return;
    }
    final lastIndex = _roadOfToken(token).length - 1;
    if (tilePosition < 0 || tilePosition > lastIndex) {
      throw RangeError.range(tilePosition, 0, lastIndex, 'tilePosition');
    }
    _tokens[playerId] = Token(playerId: playerId, roadId: token.roadId, tilePosition: tilePosition);
  }

  /// Sets [playerId]'s token away ([absent] true) or back. An absent token holds still: [moveToken]
  /// does not move it. Throws [ArgumentError] when the night has no token for [playerId].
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

  /// Adds [playerId] mid-night on the first start road no player owns, with no Bolts. The token
  /// starts at the slowest present player's tile ([lateJoinTilePosition]), or at the slowest of all
  /// tokens when nobody is present. Returns the road's id. Throws [StateError] when the id is
  /// already in the night or every start road is owned.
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
    _tokens[playerId] = Token(playerId: playerId, roadId: freeRoads.first, tilePosition: slowest);
    _playerIds.add(playerId);
    _bolts[playerId] = 0;
    return freeRoads.first;
  }

  /// The players in final order, each with their place, at the final stop. Each player's
  /// figures are their token's tile, whether it reached the Plaza, and the Bolts they hold.
  List<FinalPlace> finalRanking() => rankFinal([
    for (final token in _tokens.values)
      (
        playerId: token.playerId,
        reachedPlaza: _tilesToPlaza(token) == 0,
        distanceTiles: token.tilePosition,
        boltsLeft: bolts(token.playerId),
      ),
  ]);

  /// The champions of the night, as the [ChampionDecider] names them from each player's
  /// tiles to the Plaza and Bolts held.
  Set<String> champions() => _decider.decideChampions([
    for (final token in _tokens.values)
      CityChampionEntry(playerId: token.playerId, plazaDistance: _tilesToPlaza(token), bolts: bolts(token.playerId)),
  ]);

  /// The night as JSON, for [tryFromJson] to read back: the games played, the kids flag, the
  /// player ids in slot order, each token, each player's Bolts, and the gate when one is placed.
  Map<String, Object?> toJson() => {
    'gamesPlayed': _gamesPlayed,
    'kids': rules.kidsPreset,
    'owners': List<String>.of(_playerIds),
    'tokens': [for (final token in _tokens.values) _tokenJson(token)],
    'bolts': Map<String, int>.of(_bolts),
    'gate': _gateJson(board),
  };

  /// The night [json] holds, as [toJson] wrote it, with [decider] naming its champions. Returns null
  /// when any part of it is missing, of the wrong kind, or does not fit the board: a token off its
  /// start road, Bolts for someone who is not a player, or a gate off the board.
  static CityNight? tryFromJson(Object? json, {ChampionDecider decider = const StubChampionDecider()}) {
    if (json is! Map<String, Object?>) return null;
    final gamesPlayed = json['gamesPlayed'];
    final kids = json['kids'];
    final owners = _stringList(json['owners']);
    if (gamesPlayed is! int || kids is! bool || owners == null || !json.containsKey('gate')) return null;
    if (owners.isEmpty || owners.length > CityRules.standard.corners.length * 2) return null;
    if (owners.toSet().length != owners.length) return null;
    final rules = forNight(players: owners.length, kids: kids);
    final tokens = _tokensFromJson(json['tokens'], owners, rules);
    final bolts = _boltsFromJson(json['bolts'], owners);
    final gateJson = json['gate'];
    final gate = gateJson == null ? null : _gateFromJson(gateJson, rules);
    if (gamesPlayed < 0 || gamesPlayed > rules.nightGames || tokens == null || bolts == null) return null;
    if (gateJson != null && gate == null) return null;
    final night = CityNight._(
      rules: rules,
      board: _boardOf(rules),
      playerIds: owners,
      tokens: tokens,
      decider: decider,
    );
    night._gamesPlayed = gamesPlayed;
    night._bolts.addAll(bolts);
    if (gate != null) {
      night.board.placeGate(gate.gate);
      if (gate.open) night.board.openGate();
    }
    return night;
  }

  /// The tiles between [token] and the Plaza of its road.
  int _tilesToPlaza(Token token) => _roadOfToken(token).length - 1 - token.tilePosition;

  /// The tiles of the road [token] walks.
  List<Tile> _roadOfToken(Token token) => board.districts.firstWhere((district) => district.id == token.roadId).road;
}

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

/// The district for the start road [start]: [CityRules.roadLength] tiles, the last one the Plaza.
/// Tile ids are prefixed by [start], so no two roads share one. A lane passes its corner as [laneOf].
District _startRoad(String start, CityRules rules, {String? laneOf}) => District(
  id: start,
  laneOf: laneOf,
  road: [for (var index = 1; index < rules.roadLength; index++) Tile('$start/t$index'), Plaza('$start/plaza')],
);

/// The board of a night on [rules]: one road for each start, with no gate placed. The corner
/// roads come first, then each lane beside its corner, in slot order.
Board _boardOf(CityRules rules) => Board(
  districts: [
    for (final corner in rules.corners) _startRoad(corner, rules),
    for (final corner in rules.corners) _startRoad('$corner${rules.laneSuffix}', rules, laneOf: corner),
  ],
);

/// [token] as JSON: its player, road, tile and whether it is absent.
Map<String, Object?> _tokenJson(Token token) => {
  'playerId': token.playerId,
  'roadId': token.roadId,
  'tilePosition': token.tilePosition,
  'absent': token.absent,
};

/// The gate on [board] as JSON, with its open flag, or null while no gate is placed.
Map<String, Object?>? _gateJson(Board board) {
  final gate = board.gate;
  if (gate == null) return null;
  return {'roadId': gate.roadId, 'tileIndex': gate.tileIndex, 'kind': gate.kind.name, 'open': board.gateOpen};
}

/// The tokens [json] holds, one for each of [owners] and on a start road of [rules], or null when
/// any is missing, of the wrong kind, off its road, on a road another token holds, or off the tiles.
Map<String, Token>? _tokensFromJson(Object? json, List<String> owners, CityRules rules) {
  if (json is! List<Object?>) return null;
  final starts = _allStarts(rules);
  final tokens = <String, Token>{};
  final roads = <String>{};
  for (final item in json) {
    if (item is! Map<String, Object?>) return null;
    final playerId = item['playerId'];
    final roadId = item['roadId'];
    final tilePosition = item['tilePosition'];
    final absent = item['absent'];
    if (playerId is! String || roadId is! String || tilePosition is! int || absent is! bool) return null;
    if (!owners.contains(playerId) || tokens.containsKey(playerId)) return null;
    if (!starts.contains(roadId) || !roads.add(roadId)) return null;
    if (tilePosition < 0 || tilePosition >= rules.roadLength) return null;
    tokens[playerId] = Token(playerId: playerId, roadId: roadId, tilePosition: tilePosition, absent: absent);
  }
  return tokens.length == owners.length ? tokens : null;
}

/// The Bolts [json] holds: one count, of zero or more, for each of [owners] and no one else. Null
/// when it is not a map of that shape.
Map<String, int>? _boltsFromJson(Object? json, List<String> owners) {
  if (json is! Map<String, Object?> || json.length != owners.length) return null;
  final bolts = <String, int>{};
  for (final playerId in owners) {
    final held = json[playerId];
    if (held is! int || held < 0) return null;
    bolts[playerId] = held;
  }
  return bolts;
}

/// The gate [json] holds, with its open flag, or null when any part of it is missing, of the wrong
/// kind, unknown, or off the board of [rules].
({Gate gate, bool open})? _gateFromJson(Object? json, CityRules rules) {
  if (json is! Map<String, Object?>) return null;
  final roadId = json['roadId'];
  final tileIndex = json['tileIndex'];
  final kindName = json['kind'];
  final open = json['open'];
  if (roadId is! String || tileIndex is! int || kindName is! String || open is! bool) return null;
  final kind = _gateKindNamed(kindName);
  if (kind == null || !_allStarts(rules).contains(roadId)) return null;
  if (tileIndex < 0 || tileIndex >= rules.roadLength) return null;
  return (gate: Gate(roadId: roadId, tileIndex: tileIndex, kind: kind), open: open);
}

/// The kind of gate named [name], or null when no kind has that name.
GateKind? _gateKindNamed(String name) {
  for (final kind in GateKind.values) {
    if (kind.name == name) return kind;
  }
  return null;
}

/// The strings in [json], or null when it is not a list of strings.
List<String>? _stringList(Object? json) {
  if (json is! List<Object?>) return null;
  final strings = <String>[];
  for (final item in json) {
    if (item is! String) return null;
    strings.add(item);
  }
  return strings;
}
