import 'dart:math' as math;

import 'package:party_host/src/city/art/city_scene.dart';
import 'package:party_host/src/city/board.dart';
import 'package:party_host/src/city/rules.dart';

import 'city_art_support.dart';

/// The player count of the gate shots: all eight districts, so every lane has a token near the gate.
const gatePlayers = 8;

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

/// The gate-on-tile-0 shots, as real play leaves them: the closed gate on the start tile of a corner road and of a
/// lane, the road's token standing on tile 0 and nothing built ([gateStateFor]).
const gateTile0Shots = <GateShot>[
  (name: 'tile0', roadId: 'cog-hill', tileIndex: 0),
  (name: 'tile0-lane', roadId: 'lantern-ridge-lane', tileIndex: 0),
];

/// The centre-line gate shot: the gate on tile 3 of Cog Hill (4,4), the road's token on tile 2 (4,3), the tile
/// before it, and the token of the lane beside it on its tile 0 (4,2).
const centreGateRoadId = 'cog-hill';
const centreGateTile = 3;
const centreGateLaneId = 'cog-hill-lane';
const centreGateLaneTile = 0;

/// Where the token of the road that holds a gate stands in real play: CityNight builds the road up to the gate
/// ([tileIndex] tiles) and leaves the token on the last built tile, one before the gate. A gate on tile 0 has
/// nothing built, so the token is still on the start tile, tile 0, as the game leaves it.
int gateRoadTokenTile(int tileIndex) => math.max(0, tileIndex - 1);

/// A board of [players] districts, tokens spread over different tiles, with every road built to its token.
CitySnapshot snapshotFor(int players) {
  final board = boardFor(players);
  final tokens = [
    for (var i = 0; i < players; i++)
      Token(playerId: 'p$i', roadId: board.districts[i].id, tilePosition: 1 + i % _tileSpread),
  ];
  return fixtureSnapshot(board, tokens);
}

/// The 8-player board with the gate on [shot] as real play leaves it: one token per road, the gate road's token
/// one tile before the gate, and the gate tile itself unbuilt.
CitySnapshot gateSnapshot(GateShot shot) => gateStateFor(shot.roadId, shot.tileIndex);

/// The 8-player board with the gate on tile [tileIndex] of [roadId], in a state real play can reach: every road
/// holds one token. The gate road's token stands on [gateRoadTokenTile] and its road is built to the gate,
/// [tileIndex] tiles, so the gate tile is not built (CityNight.build throws while the next tile is gated). Any
/// other road's token stands on its tile in [tokenTiles], else on [othersTile], else on a tile from 1 to 4 by seat.
CitySnapshot gateStateFor(String roadId, int tileIndex, {int? othersTile, Map<String, int> tokenTiles = const {}}) {
  final board = boardFor(gatePlayers)
    ..placeGate(Gate(roadId: roadId, tileIndex: tileIndex, kind: GateKind.brokenBridge));
  final tokens = [
    for (var i = 0; i < board.districts.length; i++)
      Token(
        playerId: 'p$i',
        roadId: board.districts[i].id,
        tilePosition: board.districts[i].id == roadId
            ? gateRoadTokenTile(tileIndex)
            : tokenTiles[board.districts[i].id] ?? othersTile ?? 1 + i % _tileSpread,
      ),
  ];
  return fixtureSnapshot(board, tokens, built: {roadId: tileIndex});
}

/// The 8-player board with the gate on the centre line (4,4), the road's token on (4,3) and the lane's token on
/// the lane tile (4,2).
CitySnapshot centreGateSnapshot() =>
    gateStateFor(centreGateRoadId, centreGateTile, tokenTiles: {centreGateLaneId: centreGateLaneTile});

/// The snapshot of [tokens] on [board]. Each road's built count is one past its highest token, so the token
/// stands on the last built tile, as CityNight.build leaves it (the token on built - 1); [built] sets the count
/// of the roads it names instead.
CitySnapshot fixtureSnapshot(Board board, List<Token> tokens, {Map<String, int> built = const {}}) => CitySnapshot(
  board: board,
  rules: CityRules.standard,
  tilesBuilt: {..._builtCountsOf(tokens), ...built},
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
