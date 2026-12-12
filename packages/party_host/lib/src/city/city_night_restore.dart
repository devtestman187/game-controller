part of 'city_night.dart';

/// The night [json] holds, as [CityNight.toJson] wrote it, with [decider] naming its champions: the
/// reading behind [CityNight.tryFromJson], split out of city_night.dart to keep that file under its size limit.
CityNight? _restoreNight(Object? json, ChampionDecider decider) {
  if (json is! Map<String, Object?>) return null;
  final gamesPlayed = json['gamesPlayed'];
  final kids = json['kids'];
  final startPlayers = json['startPlayers'];
  final owners = stringList(json['owners']);
  if (gamesPlayed is! int || kids is! bool || startPlayers is! int || owners == null) return null;
  if (!json.containsKey('gate')) return null;
  if (owners.isEmpty || owners.length > CityRules.standard.corners.length * 2) return null;
  if (owners.toSet().length != owners.length) return null;
  if (startPlayers < 1 || startPlayers > owners.length) return null;
  // The night's own Bolts values, when the save has them; an older save keeps the standard ones. The settings are
  // never read here: they may have changed since the night started.
  final savedCost = json['tileCost'];
  final savedPlaces = json['placeBolts'];
  final savedBonus = json['saveBonus'];
  final rules = withBoltsValues(
    forNight(players: startPlayers, kids: kids),
    tileCost: savedCost is int ? savedCost : null,
    placeBolts: savedPlaces is List<Object?> && savedPlaces.every((e) => e is int)
        ? List<int>.of(savedPlaces.cast<int>())
        : null,
    saveBonus: savedBonus is int ? savedBonus : null,
  );
  final starts = _allStarts(rules);
  final tokens = tokensFromJson(json['tokens'], owners, rules, starts);
  final bolts = boltsFromJson(json['bolts'], owners);
  final built = builtFromJson(json['built'], owners, rules);
  final gateEntry = json['gate'];
  final gate = gateEntry == null ? null : gateFromJson(gateEntry, rules, starts);
  if (gamesPlayed < 0 || gamesPlayed > rules.nightGames || tokens == null || bolts == null || built == null) {
    return null;
  }
  if (gateEntry != null && gate == null) return null;
  // A save without the first game's board time, or with one that is not a bool, reads Night.
  final firstGameDay = json['firstGameDay'] == true;
  final night = CityNight._(
    rules: rules,
    playerIds: owners,
    tokens: tokens,
    decider: decider,
    startPlayers: startPlayers,
    firstGameDay: firstGameDay,
  );
  night._gamesPlayed = gamesPlayed;
  night._bolts.addAll(bolts);
  night._built.addAll(built);
  night._lastPlaces = lastPlacesFromJson(json['lastPlaces'], owners);
  night._structures.addAll(structuresFromJson(json['structures'], owners));
  final stopDone = json['stopDone'];
  if (stopDone is int && stopDone >= 0 && stopDone <= rules.nightGames) night._stopDone = stopDone;
  // A gate saved on the Plaza is dropped alone: a gate is never on the Plaza, and that does not reject the save.
  if (gate != null && gate.gate.tileIndex != rules.roadLength - 1) {
    night.board.placeGate(gate.gate);
    if (gate.open) night.board.openGate();
  }
  return night;
}
