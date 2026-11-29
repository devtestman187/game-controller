/// The JSON codec of a City Rush night: how `CityNight.toJson` writes each token, the gate and
/// the Bolts, and how `CityNight.tryFromJson` reads them back. Every reader returns null for
/// anything that is not the shape its writer makes, so a damaged night is refused, not guessed at.
library;

import 'board.dart';
import 'rules.dart';

/// [token] as JSON: its player, road, tile and whether it is absent.
Map<String, Object?> tokenJson(Token token) => {
  'playerId': token.playerId,
  'roadId': token.roadId,
  'tilePosition': token.tilePosition,
  'absent': token.absent,
};

/// The gate on [board] as JSON, with its open flag, or null while no gate is placed.
Map<String, Object?>? gateJson(Board board) {
  final gate = board.gate;
  if (gate == null) return null;
  return {'roadId': gate.roadId, 'tileIndex': gate.tileIndex, 'kind': gate.kind.name, 'open': board.gateOpen};
}

/// The tokens [json] holds, one for each of [owners] and on one of the [starts], or null when
/// any is missing, of the wrong kind, off its road, on a road another token holds, or off the tiles of [rules].
Map<String, Token>? tokensFromJson(Object? json, List<String> owners, CityRules rules, List<String> starts) {
  if (json is! List<Object?>) return null;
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
Map<String, int>? boltsFromJson(Object? json, List<String> owners) {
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
/// kind, unknown, or off the board of [rules] (its road must be one of [starts]).
({Gate gate, bool open})? gateFromJson(Object? json, CityRules rules, List<String> starts) {
  if (json is! Map<String, Object?>) return null;
  final roadId = json['roadId'];
  final tileIndex = json['tileIndex'];
  final kindName = json['kind'];
  final open = json['open'];
  if (roadId is! String || tileIndex is! int || kindName is! String || open is! bool) return null;
  final kind = gateKindNamed(kindName);
  if (kind == null || !starts.contains(roadId)) return null;
  if (tileIndex < 0 || tileIndex >= rules.roadLength) return null;
  return (gate: Gate(roadId: roadId, tileIndex: tileIndex, kind: kind), open: open);
}

/// The kind of gate named [name], or null when no kind has that name.
GateKind? gateKindNamed(String name) {
  for (final kind in GateKind.values) {
    if (kind.name == name) return kind;
  }
  return null;
}

/// The strings in [json], or null when it is not a list of strings.
List<String>? stringList(Object? json) {
  if (json is! List<Object?>) return null;
  final strings = <String>[];
  for (final item in json) {
    if (item is! String) return null;
    strings.add(item);
  }
  return strings;
}

/// The built tile counts [json] holds: one count, from 0 to [CityRules.roadLength], for each of
/// [owners] and no one else. A save written before tiles were built has no such entry, so a null
/// [json] reads as no tile built for anyone. Null when the entry is not a map of that shape.
Map<String, int>? builtFromJson(Object? json, List<String> owners, CityRules rules) {
  if (json == null) return {for (final playerId in owners) playerId: 0};
  if (json is! Map<String, Object?> || json.length != owners.length) return null;
  final built = <String, int>{};
  for (final playerId in owners) {
    final count = json[playerId];
    if (count is! int || count < 0 || count > rules.roadLength) return null;
    built[playerId] = count;
  }
  return built;
}

/// The last-round places [json] holds, kept only where the id is one of [owners] and the place is a whole number of 1
/// or more; any other entry is left out. Anything that is not a map, such as a save from before places were kept,
/// gives no places, so a save never fails to load over them.
Map<String, int> lastPlacesFromJson(Object? json, List<String> owners) {
  if (json is! Map<String, Object?>) return {};
  final places = <String, int>{};
  for (final entry in json.entries) {
    final place = entry.value;
    if (owners.contains(entry.key) && place is int && place >= 1) places[entry.key] = place;
  }
  return places;
}
