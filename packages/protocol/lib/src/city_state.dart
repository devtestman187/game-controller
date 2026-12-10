part of 'messages.dart';

/// The gate on the city's board as the `city` message carries it (opening1b): the road and tile it stands on, its
/// kind (the name of the host's gate kind, drawn by the phone if it knows it) and whether it is open.
final class CityGateState {
  /// Groups a gate: the [roadId] it stands on, its [tileIndex] on that road, its [kind] name and whether it is [open].
  const CityGateState({required this.roadId, required this.tileIndex, required this.kind, required this.open});

  /// The road the gate stands on.
  final String roadId;

  /// The tile it stands on, from 0.
  final int tileIndex;

  /// The gate kind's name.
  final String kind;

  /// Whether the gate is open.
  final bool open;

  /// The gate as the wire carries it.
  Map<String, Object?> toJson() => {'roadId': roadId, 'tileIndex': tileIndex, 'kind': kind, 'open': open};

  static CityGateState? _read(Object? json, int roadLength) {
    if (json is! Map<Object?, Object?>) return null;
    final roadId = json['roadId'];
    final kind = json['kind'];
    final open = json['open'];
    final tileIndex = _intIn(json['tileIndex'], 0, roadLength);
    if (roadId is! String || roadId.isEmpty || kind is! String || kind.isEmpty || open is! bool || tileIndex == null) {
      return null;
    }
    return CityGateState(roadId: roadId, tileIndex: tileIndex, kind: kind, open: open);
  }
}

/// A player's token on the city's board as the `city` message carries it.
final class CityTokenState {
  /// Groups a token: its [playerId], the [roadId] it stands on, its [tilePosition] and whether it is [absent].
  const CityTokenState({
    required this.playerId,
    required this.roadId,
    required this.tilePosition,
    required this.absent,
  });

  /// The player the token belongs to.
  final String playerId;

  /// The road it stands on.
  final String roadId;

  /// The tile it stands on, from 0.
  final int tilePosition;

  /// Whether the player is away (the token is drawn faded).
  final bool absent;

  /// The token as the wire carries it.
  Map<String, Object?> toJson() => {
    'playerId': playerId,
    'roadId': roadId,
    'tilePosition': tilePosition,
    'absent': absent,
  };

  static CityTokenState? _read(Object? json, int roadLength) {
    if (json is! Map<Object?, Object?>) return null;
    final playerId = json['playerId'];
    final roadId = json['roadId'];
    final absent = json['absent'];
    final tilePosition = _intIn(json['tilePosition'], 0, roadLength);
    if (playerId is! String || playerId.isEmpty || roadId is! String || roadId.isEmpty) return null;
    if (absent is! bool || tilePosition == null) return null;
    return CityTokenState(playerId: playerId, roadId: roadId, tilePosition: tilePosition, absent: absent);
  }
}

/// Host → controller (opening1b, needs [Capability.city]): the state of the city map, so a joined phone can draw it
/// behind its shop. The board is not sent: it is the same every time from the rules, which [startPlayers] and [kids]
/// rebuild, so only what varies is here (the gate, the tiles built, the tokens, the Bolts, the roadworks cone).
///
/// The host sends it before the `choices` it belongs to: at each stop's start, again at the build round's start (the
/// gate is placed after the stop starts), after a phone returns and with the opening. A malformed message decodes to
/// null (ignored), never to an error. About 1.2 to 1.6 KB for 8 players.
final class CityStateMessage extends Message {
  /// Groups the city's state; see the field docs for the ranges.
  const CityStateMessage({
    required this.startPlayers,
    required this.kids,
    required this.roadLength,
    required this.tilesBuilt,
    required this.tokens,
    required this.bolts,
    required this.roadworks,
    this.gate,
    this.tileCost,
    this.placeBolts,
    this.saveBonus,
  });

  static const String wireType = 'city';

  /// The most Bolts a seat shows.
  static const int maxBolts = ChoiceShop.maxBolts;

  /// How many players the night started with, 1 to [OpeningMessage.maxPlayers]: the rules are built from it.
  final int startPlayers;

  /// Whether the night is the kids' one (it changes the rules).
  final bool kids;

  /// The tiles on a road, a cross-check of the rules the phone rebuilds, [ChoiceShop.minRoadLength] to
  /// [ChoiceShop.maxRoadLength].
  final int roadLength;

  /// The gate, or null while none is placed.
  final CityGateState? gate;

  /// The tiles built on each road, by road id.
  final Map<String, int> tilesBuilt;

  /// Every player's token, at most [OpeningMessage.maxPlayers].
  final List<CityTokenState> tokens;

  /// Every player's Bolts, by player id.
  final Map<String, int> bolts;

  /// Whether the roadworks cone stands on the board.
  final bool roadworks;

  /// What a built tile costs in Bolts: the host's Bolts values this night started with; null on an older host means
  /// the standard rules.
  final int? tileCost;

  /// The Bolts each finishing place earns, first place first: the host's Bolts values this night started with; null
  /// on an older host means the standard rules.
  final List<int>? placeBolts;

  /// The Bolts a save adds: the host's Bolts values this night started with; null on an older host means the standard
  /// rules.
  final int? saveBonus;

  @override
  String get type => wireType;

  @override
  Map<String, Object?> toPayload() => {
    'startPlayers': startPlayers,
    'kids': kids,
    'roadLength': roadLength,
    'gate': ?gate?.toJson(),
    'tilesBuilt': tilesBuilt,
    'tokens': [for (final t in tokens) t.toJson()],
    'bolts': bolts,
    'roadworks': roadworks,
    'tileCost': ?tileCost,
    'placeBolts': ?placeBolts,
    'saveBonus': ?saveBonus,
  };

  /// The message [p] holds, or null when it is not a usable one. Never throws.
  static CityStateMessage? fromPayload(Map<String, Object?> p) {
    try {
      return _read(p);
    } on Object {
      return null;
    }
  }

  static CityStateMessage? _read(Map<String, Object?> p) {
    final startPlayers = _intIn(p['startPlayers'], 1, OpeningMessage.maxPlayers);
    final roadLength = _intIn(p['roadLength'], ChoiceShop.minRoadLength, ChoiceShop.maxRoadLength);
    final kids = p['kids'];
    final roadworks = p['roadworks'];
    if (startPlayers == null || roadLength == null || kids is! bool || roadworks is! bool) return null;
    final gateJson = p['gate'];
    final gate = gateJson == null ? null : CityGateState._read(gateJson, roadLength);
    final tilesBuilt = _countsOf(p['tilesBuilt'], roadLength);
    final bolts = _countsOf(p['bolts'], maxBolts);
    final tokens = _tokensOf(p['tokens'], roadLength);
    if ((gateJson != null && gate == null) || tilesBuilt == null || bolts == null || tokens == null) return null;
    return CityStateMessage(
      startPlayers: startPlayers,
      kids: kids,
      roadLength: roadLength,
      gate: gate,
      tilesBuilt: tilesBuilt,
      tokens: tokens,
      bolts: bolts,
      roadworks: roadworks,
      tileCost: _plainInt(p['tileCost']),
      placeBolts: _plainInts(p['placeBolts']),
      saveBonus: _plainInt(p['saveBonus']),
    );
  }

  /// [json] when it is an int (no range check, the host clamps), else null.
  static int? _plainInt(Object? json) => json is int ? json : null;

  /// The list [json] holds when every item is an int, else null.
  static List<int>? _plainInts(Object? json) {
    if (json is! List<Object?>) return null;
    final ints = <int>[];
    for (final item in json) {
      if (item is! int) return null;
      ints.add(item);
    }
    return ints;
  }

  /// The map of counts [json] holds (each 0 to [max]), or null when it is not one.
  static Map<String, int>? _countsOf(Object? json, int max) {
    if (json is! Map<Object?, Object?>) return null;
    final counts = <String, int>{};
    for (final MapEntry(:key, :value) in json.entries) {
      final count = _intIn(value, 0, max);
      if (key is! String || count == null) return null;
      counts[key] = count;
    }
    return counts;
  }

  static List<CityTokenState>? _tokensOf(Object? json, int roadLength) {
    if (json is! List<Object?> || json.length > OpeningMessage.maxPlayers) return null;
    final tokens = <CityTokenState>[];
    for (final item in json) {
      final token = CityTokenState._read(item, roadLength);
      if (token == null) return null;
      tokens.add(token);
    }
    return tokens;
  }
}
