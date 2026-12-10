/// The City Rush board's changing state as one frame's picture data (M17 map2a): how many tiles each
/// road has built, which roads are drawn, where each token stands, the gate, the roadworks cone and
/// the Bolts strip. [CityScene.from] turns a [CitySnapshot] into it with no
/// drawing and no clock, so the same snapshot always gives the same scene.
library;

import 'dart:math' as math;
import 'dart:ui' show Color;

import '../board.dart';
import '../rules.dart';
import '../structures.dart' show CityStructure;
import 'city_grid.dart';

/// Looks up the color a player chose for their character, by player id. A null answer (or no lookup at all)
/// means the board falls back to the color of the player's seat.
typedef CityColorOf = Color? Function(String playerId);

/// What the board shows this frame, as plain values the game already holds.
final class CitySnapshot {
  /// Creates a snapshot. [tilesBuilt] counts the built tiles of each road by road id; a road not
  /// in it has none built. [bolts] is null while no Bolts strip is shown.
  const CitySnapshot({
    required this.board,
    required this.rules,
    required this.tilesBuilt,
    required this.tokens,
    required this.bolts,
    required this.hasRoadworks,
    this.structures = const [],
  });

  /// The districts and the gate.
  final Board board;

  /// The rules the night plays by: the road length.
  final CityRules rules;

  /// The built tiles of each road, by road id.
  final Map<String, int> tilesBuilt;

  /// Every player's token, one per player.
  final List<Token> tokens;

  /// The Bolts each player holds, or null when the strip is not shown.
  final Bolts? bolts;

  /// Whether a roadworks cone stands on the board this frame.
  final bool hasRoadworks;

  /// The winner structures to draw, oldest first (cosmetic; empty on a phone's wire snapshot).
  final List<CityStructure> structures;

  /// This board with no Bolts strip, for a screen that tells each player's Bolts in its own lines.
  CitySnapshot withoutBolts() => CitySnapshot(
    board: board,
    rules: rules,
    tilesBuilt: tilesBuilt,
    tokens: tokens,
    bolts: null,
    hasRoadworks: hasRoadworks,
    structures: structures,
  );
}

/// One road's state in a [CityScene].
final class CityRoadScene {
  /// Creates the state of the road named [roadId] at [seat], which has [roadLength] tiles including
  /// the Plaza and [builtTiles] built. [isSeated] is true while a token stands on the road.
  const CityRoadScene({
    required this.roadId,
    required this.seat,
    required this.roadLength,
    required this.builtTiles,
    required this.isComplete,
    required this.isSeated,
  });

  /// The id of the district whose road this is.
  final String roadId;

  /// The road's seat, from 0 to 7: its place among the corners, then their lanes (see [citySeatOf]).
  final int seat;

  /// The number of tiles on the road, the Plaza included.
  final int roadLength;

  /// How many tiles are built, from 0 to [roadLength]. The Plaza is index [roadLength] - 1: it is never
  /// built on, and a token standing there has arrived, so that index is never drawn as built.
  final int builtTiles;

  /// Whether every tile before the Plaza is built.
  final bool isComplete;

  /// Whether a token stands on the road.
  final bool isSeated;
}

/// One token's place in a [CityScene].
final class CityTokenScene {
  /// Creates the placement of [playerId]'s token on the tile [tilePosition] of the road [roadId], whose
  /// seat is [seat].
  const CityTokenScene({
    required this.playerId,
    required this.seat,
    required this.roadId,
    required this.tilePosition,
    required this.absent,
  });

  /// The player who owns the token.
  final String playerId;

  /// The seat of the road the token stands on, from 0 to 7: it picks the player's colour and look.
  final int seat;

  /// The id of the road the token stands on.
  final String roadId;

  /// The index of the tile the token stands on, from 0; the Plaza is the last tile of the road.
  final int tilePosition;

  /// Whether the player is away, so the token is drawn dimmed.
  final bool absent;
}

/// The gate's place in a [CityScene].
final class CityGateScene {
  /// Creates the gate on the tile [tileIndex] of the road [roadId], open or not.
  const CityGateScene({required this.isOpen, required this.roadId, required this.tileIndex});

  /// Whether the gate is open for every player.
  final bool isOpen;

  /// The id of the road the gate stands on.
  final String roadId;

  /// The index of the gate's tile on its road.
  final int tileIndex;
}

/// One player's card in the Bolts strip of a [CityScene]: their Bolts and the seat of their road.
final class CityStripCard {
  /// Creates the card of [playerId], who holds [bolts] and stands on the road at [seat].
  const CityStripCard({required this.playerId, required this.seat, required this.bolts, required this.absent});

  /// The player the card shows.
  final String playerId;

  /// The seat of the road the player's token stands on, from 0 to 7.
  final int seat;

  /// The Bolts the player holds.
  final int bolts;

  /// Whether the player is away.
  final bool absent;
}

/// The moving layer of the board in one frame: what [CityOverlayPainter] paints.
final class CityScene {
  /// Creates a scene from its parts.
  const CityScene({
    required this.roads,
    required this.tokens,
    required this.gate,
    required this.hasRoadworksCone,
    required this.strip,
  });

  /// Builds the scene that [snapshot] shows. Pure: the same input gives the same scene. Throws what
  /// [citySeatOf] throws when a token stands on a road the board does not have.
  static CityScene from(CitySnapshot snapshot) {
    return CityScene(
      roads: _roadsOf(snapshot),
      tokens: [for (final token in snapshot.tokens) _tokenOf(token)],
      gate: _gateOf(snapshot.board),
      hasRoadworksCone: snapshot.hasRoadworks,
      strip: _stripOf(snapshot),
    );
  }

  /// The state of each road drawn this frame, in seat order: the four corners always, then each lane
  /// a token stands on.
  final List<CityRoadScene> roads;

  /// Every token's place, in the order the snapshot gave them.
  final List<CityTokenScene> tokens;

  /// The gate's marker, or null while no gate is placed.
  final CityGateScene? gate;

  /// Whether the roadworks cone stands on the board.
  final bool hasRoadworksCone;

  /// One card per player with a token, most Bolts first, then by player id; empty while the Bolts are not shown.
  final List<CityStripCard> strip;
}

/// The roads drawn this frame. The corners are scenery, so they are always here, even when the board
/// lacks one or nobody stands on it. A lane is drawn only while a token stands on it.
List<CityRoadScene> _roadsOf(CitySnapshot snapshot) {
  final seated = {for (final token in snapshot.tokens) token.roadId};
  final cornerCount = snapshot.rules.corners.length;
  final roads = <CityRoadScene>[];
  for (var seat = 0; seat < cityRoadIds.length; seat++) {
    final roadId = cityRoadIds[seat];
    final isSeated = seated.contains(roadId);
    if (seat < cornerCount || isSeated) roads.add(_roadOf(roadId, seat, isSeated, snapshot));
  }
  return roads;
}

/// The road's built count, kept between none and the road's full length. The Plaza is not built
/// on, so a road is complete once every tile before it is built.
CityRoadScene _roadOf(String roadId, int seat, bool isSeated, CitySnapshot snapshot) {
  final roadLength = snapshot.rules.roadLength;
  final built = math.min(math.max(snapshot.tilesBuilt[roadId] ?? 0, 0), roadLength);
  return CityRoadScene(
    roadId: roadId,
    seat: seat,
    roadLength: roadLength,
    builtTiles: built,
    isComplete: built >= roadLength - 1,
    isSeated: isSeated,
  );
}

CityTokenScene _tokenOf(Token token) => CityTokenScene(
  playerId: token.playerId,
  seat: citySeatOf(token.roadId),
  roadId: token.roadId,
  tilePosition: token.tilePosition,
  absent: token.absent,
);

CityGateScene? _gateOf(Board board) {
  final gate = board.gate;
  if (gate == null) return null;
  return CityGateScene(isOpen: board.gateOpen, roadId: gate.roadId, tileIndex: gate.tileIndex);
}

/// One card per player with a token: their Bolts and the seat of their road. Most Bolts first; a tie
/// goes to the lower player id, so the order does not depend on the seats. Empty when [CitySnapshot.bolts]
/// is null, so no strip is shown.
List<CityStripCard> _stripOf(CitySnapshot snapshot) {
  final bolts = snapshot.bolts;
  if (bolts == null) return const [];
  final cards = <CityStripCard>[];
  for (final token in snapshot.tokens) {
    if (cards.any((card) => card.playerId == token.playerId)) continue;
    cards.add(
      CityStripCard(
        playerId: token.playerId,
        seat: citySeatOf(token.roadId),
        bolts: bolts.of(token.playerId),
        absent: token.absent,
      ),
    );
  }
  cards.sort((a, b) => a.bolts != b.bolts ? b.bolts.compareTo(a.bolts) : a.playerId.compareTo(b.playerId));
  return cards;
}
