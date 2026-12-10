/// A joined phone's picture of the city (opening1b): the `city` message turned back into the snapshot the board draws.
/// The board is not sent; it is the same every time from the rules, so it is rebuilt here the way the night builds it.
library;

import 'package:protocol/protocol.dart';

import '../../bolts_setting.dart';
import '../board.dart';
import '../city_night.dart' show boardOf;
import '../rules.dart';
import 'city_scene.dart';

/// The snapshot [message] describes, or null when it cannot be one: the rules rebuilt from its player count and kids
/// flag must have the road length it names. Tokens off the board are left out and a gate that does not fit the board
/// (or of a kind this build does not know) is left off, so a surprise costs a picture part, never an error. The Bolts
/// strip is shown, as the message always carries every seat's Bolts.
CitySnapshot? citySnapshotOfMessage(CityStateMessage message) {
  final CityRules standardRules;
  try {
    standardRules = forNight(players: message.startPlayers, kids: message.kids);
  } on ArgumentError {
    return null;
  }
  if (standardRules.roadLength != message.roadLength) return null;
  final rules = withBoltsValues(
    standardRules,
    tileCost: message.tileCost,
    placeBolts: message.placeBolts,
    saveBonus: message.saveBonus,
  );
  final board = boardOf(rules);
  final roads = {for (final district in board.districts) district.id};
  final gate = message.gate;
  final kind = GateKind.values.where((k) => k.name == gate?.kind).firstOrNull;
  if (gate != null && kind != null && roads.contains(gate.roadId)) {
    try {
      board.placeGate(Gate(roadId: gate.roadId, tileIndex: gate.tileIndex, kind: kind));
      if (gate.open) board.openGate();
    } on ArgumentError {
      // A gate that does not stand on a tile of its road is left off.
    }
  }
  return CitySnapshot(
    board: board,
    rules: rules,
    tilesBuilt: {
      for (final MapEntry(:key, :value) in message.tilesBuilt.entries)
        if (roads.contains(key)) key: value,
    },
    tokens: [
      for (final t in message.tokens)
        if (roads.contains(t.roadId) && t.tilePosition < rules.roadLength)
          Token(playerId: t.playerId, roadId: t.roadId, tilePosition: t.tilePosition, absent: t.absent),
    ],
    bolts: Bolts(message.bolts),
    hasRoadworks: message.roadworks,
  );
}
