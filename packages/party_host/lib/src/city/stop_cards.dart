import 'package:protocol/protocol.dart';

import '../text/shop_text.dart';

/// The id of the Build card at a stop; a pick names it.
const stopBuildId = 'build';

/// The id of the Save card at a stop; a pick names it.
const stopSaveId = 'save';

/// The id of the Roadworks card at a stop (M17 stop3b); a pick names it. Only phones that list the choices
/// capability are offered it, so an old app never sees it.
const stopRoadworksId = 'roadworks';

/// The cards a player is offered at one stop (M17 stop3a): a Build and a Save.
///
/// With the next tile free, Build costs [tileCost] and may be taken up to [buildCap] times, fewer when the
/// Bolts or the [tilesLeft] run short. With the next tile gated, Build reads "Open gate" and is one pick: it
/// pays the gate with one Build's Bolts and lays no tile. A Build the player cannot pay for, or that has no
/// tile to lay, is greyed out and sent with a [ChoiceCard.maxCount] of 1 (the wire needs at least 1).
///
/// With [roadworks] (M17 stop3b) a third card, free Roadworks, is added: the road crew builds the next tile and it
/// replaces one Build. The caller decides who is offered it. The Save card reads "Save +[saveBonus]", the night's own
/// bonus (2 on the standard rules).
List<ChoiceCard> stopCards({
  required int bolts,
  required int tileCost,
  required int buildCap,
  required int tilesLeft,
  required bool nextTileGated,
  bool roadworks = false,
  int saveBonus = 2,
}) {
  final build = nextTileGated
      ? _openGateBuild(bolts: bolts, tileCost: tileCost)
      : _tileBuild(bolts: bolts, tileCost: tileCost, buildCap: buildCap, tilesLeft: tilesLeft);
  return [
    build,
    ChoiceCard(id: stopSaveId, title: ShopText.saveTitle(saveBonus)),
    if (roadworks) const ChoiceCard(id: stopRoadworksId, title: ShopText.roadworks, detail: ShopText.roadworksDetail),
  ];
}

/// The Build card for a free next tile: as many Builds as the Bolts, the cap and the tiles left allow.
ChoiceCard _tileBuild({required int bolts, required int tileCost, required int buildCap, required int tilesLeft}) {
  final affordable = bolts ~/ tileCost;
  final count = [affordable, buildCap, tilesLeft].reduce((a, b) => a < b ? a : b);
  final canBuild = count >= 1;
  return ChoiceCard(
    id: stopBuildId,
    title: ShopText.build,
    cost: tileCost,
    maxCount: canBuild ? count : 1,
    enabled: canBuild,
  );
}

/// The Build card for a gated next tile: one pick, enabled once a Build's Bolts are held.
ChoiceCard _openGateBuild({required int bolts, required int tileCost}) => ChoiceCard(
  id: stopBuildId,
  title: ShopText.openGate,
  detail: ShopText.openGateDetail,
  cost: tileCost,
  enabled: bolts >= tileCost,
);

/// What one player did at a stop, as the reveal shows it: their [builds], whether they [saved], and whether the
/// host picked for them [byDefault] (they did not choose in time). A reveal that [openedGate] has no builds, and
/// one that saved has none either. A [roadCrew] reveal is one where the road crew built the player's next tile.
final class StopReveal {
  const StopReveal({
    required this.playerId,
    required this.builds,
    required this.saved,
    required this.byDefault,
    this.openedGate = false,
    this.roadCrew = false,
  });

  /// The player this reveal is for.
  final String playerId;

  /// How many tiles the player built at the stop, 0 when they saved or opened a gate.
  final int builds;

  /// Whether the player chose Save.
  final bool saved;

  /// Whether the host chose for the player because they did not pick in time.
  final bool byDefault;

  /// Whether the player paid to open a gate instead of building a tile.
  final bool openedGate;

  /// Whether the road crew built the player's next tile, the Roadworks card's effect.
  final bool roadCrew;

  @override
  bool operator ==(Object other) =>
      other is StopReveal &&
      other.playerId == playerId &&
      other.builds == builds &&
      other.saved == saved &&
      other.byDefault == byDefault &&
      other.openedGate == openedGate &&
      other.roadCrew == roadCrew;

  @override
  int get hashCode => Object.hash(playerId, builds, saved, byDefault, openedGate, roadCrew);
}
