/// The mid-night gate game's pure helpers: who wins the pick, whether it is due, the rivals and cards it offers,
/// and the gate it places. No state here; the night, the board and the rules are the City files.
library;

import 'package:protocol/protocol.dart';

import 'board.dart';
import 'city_night.dart';
import 'rules.dart';

/// How long the gate winner has to pick a rival on the local panel. No pick in time means nobody is gated.
const gatePickDuration = Duration(seconds: 10);

/// The prefix of a gate card's id; the rest of the id is the rival's player id.
const gateCardPrefix = 'gate:';

/// The one player on place 1 in the last round applied, or null when nobody is on place 1 or two or more
/// players share it (a team win with two winners, or a drawn team round).
String? gateWinnerOf(CityNight night) {
  final winners = [
    for (final entry in night.lastPlaces.entries)
      if (entry.value == 1) entry.key,
  ];
  return winners.length == 1 ? winners.single : null;
}

/// Whether the gate pick is due in [round]: only in the gate game, while no gate is placed on the night, and
/// never on a kids night. Delegates to [gateOffered], so the rule is stated once.
bool gatePickDue(CityNight night, int round) =>
    gateOffered(game: round, gatesPlaced: night.board.gate == null ? 0 : 1, rules: night.rules);

/// The rivals [winnerId] may gate: furthest ahead first, ties in slot order, at most [ChoicesMessage.maxCards].
/// A choice round has no room for more, so with seven rivals the six furthest ahead are shown and a tie at the
/// cut keeps the lower seat. Candidates come from [gateTargets]; the sort is explicit on seat because Dart's sort
/// is not stable.
List<String> gateRivals(CityNight night, String winnerId) {
  final targets = gateTargets(
    winnerId: winnerId,
    roads: [for (final id in night.playerIds) (playerId: id, tilesBuilt: night.tilesBuilt(id))],
    rules: night.rules,
  );
  final furthestFirst = [...targets]
    ..sort((a, b) {
      final byTiles = night.tilesBuilt(b).compareTo(night.tilesBuilt(a));
      return byTiles != 0 ? byTiles : night.playerIds.indexOf(a).compareTo(night.playerIds.indexOf(b));
    });
  return furthestFirst.take(ChoicesMessage.maxCards).toList();
}

/// One card per rival from [gateRivals], id `gate:` plus the rival's player id. Its title is [nameOf] of the
/// id, the id itself when [nameOf] is not given.
List<ChoiceCard> gateCards(CityNight night, String winnerId, {String Function(String id)? nameOf}) {
  final name = nameOf ?? (String id) => id;
  return [for (final id in gateRivals(night, winnerId)) ChoiceCard(id: '$gateCardPrefix$id', title: name(id))];
}

/// The gate for [targetId]: a broken bridge on the target's road, on the target's next unbuilt tile. Throws
/// [ArgumentError] when the night has no token for [targetId]. The board checks the rest when it places it.
Gate gateOn(CityNight night, String targetId) {
  final token = night.tokenOf(targetId);
  if (token == null) {
    throw ArgumentError.value(targetId, 'targetId', 'the night has no token for this player');
  }
  return Gate(roadId: token.roadId, tileIndex: night.tilesBuilt(targetId), kind: GateKind.brokenBridge);
}

/// The player id a gate card names, or null when [cardId] is no gate card, is null, or names no player.
String? gateTargetOfCard(String? cardId) {
  if (cardId == null || !cardId.startsWith(gateCardPrefix)) return null;
  final target = cardId.substring(gateCardPrefix.length);
  return target.isEmpty ? null : target;
}
