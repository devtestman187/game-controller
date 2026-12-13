import 'package:puzzle_game/puzzle_game.dart' show Level;

import 'night_settings.dart';

/// The maps Arena Race plays on (M17 plan 1.6).
const _arenaRaceMapIds = <String>['playroom', 'block-castle', 'toy-factory'];

/// The maps the Arena Bumper Round plays on (M17 plan 1.6).
const _bumperRoundMapIds = <String>['pinball', 'block-castle', 'toy-factory', 'spinning-tops'];

/// The map id of Wind-Up Rally's one track: the same id as rally_game's `RallyTrack.loopA`, kept as a plain string
/// because party_host cannot import rally_game outside tests.
const windUpRallyMapId = 'loop_a';

/// The owner rated Wind-Up Rally Easy on Dec 13, so Kids nights get it (the arena map library has no rating for it).
const windUpRallyTier = Level.easy;

/// The games a night can play, by the names the pool setting and the protocol use. Wind-Up Rally plays only on a host
/// that offers it (`playableGames` in night_pick.dart).
enum VariantGame { shapeRace, arenaRace, bumperRound, windUpRally }

/// One way a night's round can play: a game at a difficulty tier, and for the map games the map it is played on (M17
/// plan 1.6). Shape Race has no map, so [mapId] is null for it and set for every other game.
final class Variant {
  const Variant({required this.game, required this.tier, this.mapId})
    : assert((game == VariantGame.shapeRace) == (mapId == null), 'Shape Race has no map; the other games need one');

  /// The game this variant plays.
  final VariantGame game;

  /// The difficulty tier this variant plays at.
  final Level tier;

  /// The map this variant plays on; null for Shape Race.
  final String? mapId;

  /// The stable id the pool setting and the saved night use: `shapeRace:easy` or `bumperRound:pinball`.
  String get id => '${game.name}:${mapId ?? tier.name}';

  /// The director's kind variant. No co-op or catch-up variant exists yet, so the easiest tier stands in for it.
  bool get isKind => tier == Level.easy;

  @override
  bool operator ==(Object other) =>
      other is Variant && other.game == game && other.tier == tier && other.mapId == mapId;

  @override
  int get hashCode => Object.hash(game, tier, mapId);

  @override
  String toString() => id;
}

/// The eleven variants a night can launch with: Shape Race on three tiers, Arena Race on three maps, the Arena Bumper
/// Round on four maps, and Wind-Up Rally on its one track. [tierOfMap] gives the tier each arena map variant plays at;
/// the rally always plays at [windUpRallyTier].
List<Variant> launchVariants(Level Function(String mapId) tierOfMap) {
  return [
    for (final tier in Level.values) Variant(game: VariantGame.shapeRace, tier: tier),
    for (final mapId in _arenaRaceMapIds) Variant(game: VariantGame.arenaRace, tier: tierOfMap(mapId), mapId: mapId),
    for (final mapId in _bumperRoundMapIds)
      Variant(game: VariantGame.bumperRound, tier: tierOfMap(mapId), mapId: mapId),
    const Variant(game: VariantGame.windUpRally, tier: windUpRallyTier, mapId: windUpRallyMapId),
  ];
}

/// The variants a night may play: those the [settings] pool allows (an empty pool allows every game, and a pool
/// names a variant id or a game name) and whose tier lies between the night's difficulty bounds. The order is kept.
List<Variant> variantPool(Iterable<Variant> all, NightSettings settings) {
  bool inPool(Variant variant) =>
      settings.pool.isEmpty || settings.pool.contains(variant.id) || settings.pool.contains(variant.game.name);
  bool inDifficulty(Variant variant) =>
      variant.tier.index >= settings.difficultyMin.index && variant.tier.index <= settings.difficultyMax.index;
  return [
    for (final variant in all)
      if (inPool(variant) && inDifficulty(variant)) variant,
  ];
}
