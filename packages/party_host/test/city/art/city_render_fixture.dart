import 'package:party_host/src/city/art/city_scene.dart';
import 'package:party_host/src/city/board.dart';
import 'package:party_host/src/city/rules.dart';

import 'city_art_support.dart';

/// The player count of the gate shots.
const gatePlayers = 4;

/// How many different tiles the players' tokens spread over, so the roads show different built lengths.
const _tileSpread = 4;

/// The Bolts each player holds in the renders.
const _boltsHeld = 3;

/// One gate shot: the road and tile the gate stands on. Upper is a tile with gx + gy <= 12, lower one
/// with gx + gy > 12, and edge an outer tile 0 of a corner road, close to the stage's bottom edge.
typedef GateShot = ({String name, String roadId, int tileIndex});

/// The gate shots the render test draws.
const gateShots = <GateShot>[
  (name: 'upper', roadId: 'cog-hill', tileIndex: 2),
  (name: 'lower', roadId: 'pepper-park', tileIndex: 2),
  (name: 'edge', roadId: 'pepper-park', tileIndex: 0),
];

/// The centre-line gate shot: the gate on tile 3 of Cog Hill (4,4), a token on its tile 1 (3,3) and one on
/// tile 0 of its lane (4,2). Each token stands on the last built tile of its road (built - 1).
const centreGateRoadId = 'cog-hill';
const centreGateTile = 3;
const centreGateTokenTile = 1;
const centreGateLaneId = 'cog-hill-lane';

/// A board of [players] districts, tokens spread over different tiles, with every road built to its token.
CitySnapshot snapshotFor(int players) {
  final board = boardFor(players);
  final tokens = [
    for (var i = 0; i < players; i++)
      Token(playerId: 'p$i', roadId: board.districts[i].id, tilePosition: 1 + i % _tileSpread),
  ];
  return fixtureSnapshot(board, tokens);
}

/// The 4-player board with the gate on [shot]: one token on the gate's tile and one on the tile before it.
CitySnapshot gateSnapshot(GateShot shot) {
  final board = boardFor(gatePlayers)
    ..placeGate(Gate(roadId: shot.roadId, tileIndex: shot.tileIndex, kind: GateKind.brokenBridge));
  final others = [
    for (final district in board.districts)
      if (district.id != shot.roadId) district.id,
  ];
  final tokens = [
    Token(playerId: 'p0', roadId: shot.roadId, tilePosition: shot.tileIndex),
    for (var i = 0; i < others.length; i++) Token(playerId: 'p${i + 1}', roadId: others[i], tilePosition: 1),
    if (shot.tileIndex > 0) Token(playerId: 'p$gatePlayers', roadId: shot.roadId, tilePosition: shot.tileIndex - 1),
  ];
  return fixtureSnapshot(board, tokens);
}

/// The 4-player board with the gate on the centre line (4,4) and tokens on (3,3) and on the lane tile (4,2).
CitySnapshot centreGateSnapshot() {
  final board = boardFor(gatePlayers)
    ..placeGate(const Gate(roadId: centreGateRoadId, tileIndex: centreGateTile, kind: GateKind.brokenBridge));
  final tokens = [
    const Token(playerId: 'p0', roadId: centreGateRoadId, tilePosition: centreGateTokenTile),
    const Token(playerId: 'p1', roadId: centreGateLaneId, tilePosition: 0),
  ];
  return fixtureSnapshot(board, tokens);
}

/// The snapshot of [tokens] on [board]. Each road's built count is one past its highest token, so the token
/// stands on the last built tile, as CityNight.build leaves it (the token on built - 1).
CitySnapshot fixtureSnapshot(Board board, List<Token> tokens) => CitySnapshot(
  board: board,
  rules: CityRules.standard,
  tilesBuilt: _builtCountsOf(tokens),
  tokens: tokens,
  bolts: Bolts({for (final token in tokens) token.playerId: _boltsHeld}),
  hasRoadworks: false,
);

/// Each road's built count: one more than the highest tile a token on that road stands on.
Map<String, int> _builtCountsOf(List<Token> tokens) {
  final built = <String, int>{};
  for (final token in tokens) {
    final tilesOnRoad = token.tilePosition + 1;
    if (tilesOnRoad > (built[token.roadId] ?? 0)) built[token.roadId] = tilesOnRoad;
  }
  return built;
}
