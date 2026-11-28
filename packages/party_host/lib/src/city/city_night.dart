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
      board: Board(districts: [for (final start in _allStarts(rules)) _startRoad(start, rules)]),
      playerIds: List.unmodifiable(distinctIds),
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
  /// are played, and when [placing] leaves out a player.
  Map<String, int> applyRound(RoundPlacing placing, {Set<String>? teamWinners}) {
    if (_gamesPlayed >= rules.nightGames) {
      throw StateError('a night has ${rules.nightGames} games, and all of them are played');
    }
    _gamesPlayed++;
    final isLastGame = _gamesPlayed == rules.nightGames;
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
/// Tile ids are prefixed by [start], so no two roads share one.
District _startRoad(String start, CityRules rules) => District(
  id: start,
  road: [for (var index = 1; index < rules.roadLength; index++) Tile('$start/t$index'), Plaza('$start/plaza')],
);
