/// The snapshot of a City Rush night for the board to draw.
library;

import 'art/city_scene.dart';
import 'board.dart';
import 'city_night.dart';

/// The snapshot the board draws for [night]: each road's built tile count keyed by its road id, one
/// token per player, and the Bolts each holds unless [showBolts] is false (the chips are then not
/// shown). [hasRoadworks] says whether a roadworks cone stands this frame.
CitySnapshot citySnapshot(CityNight night, {bool showBolts = true, bool hasRoadworks = false}) {
  final tokens = [for (final playerId in night.playerIds) ?night.tokenOf(playerId)];
  return CitySnapshot(
    board: night.board,
    rules: night.rules,
    tilesBuilt: {for (final token in tokens) token.roadId: night.tilesBuilt(token.playerId)},
    tokens: tokens,
    bolts: showBolts ? Bolts({for (final playerId in night.playerIds) playerId: night.bolts(playerId)}) : null,
    hasRoadworks: hasRoadworks,
    structures: night.structures,
  );
}
