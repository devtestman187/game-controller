import 'dart:math';

import '../../packages/party_host/lib/src/city/rules.dart';
import 'bots.dart';
import 'sim_rules.dart';
import 'strategies.dart';

/// The app's stop (StopModel.app; stop_controller.dart `_apply`): every player in seat order draws Build, Save or
/// Roadworks, and the effects follow the app. [strategies] (null: every seat keeps its profile's chooseLastPlace) gives each seat a stop strategy. Roadworks is offered to the last place only, and gives one free tile on
/// the player's own road with no Build that stop. A Build pays for the most tiles its Bolts allow, up to buildCap and
/// the tiles left; a gated next tile is opened for one tile's Bolts instead, with no tile laid. A player who cannot
/// build, or who chooses Save, gets the save bonus. Returns the number of Roadworks crews that worked.
int stopApp({
  required SimRules rules,
  required List<BotProfile> profiles,
  required Random random,
  required List<int> order,
  required List<int> bolts,
  required List<int> tiles,
  required List<bool> gated,
  required List<String> ids,
  required Set<String> roadworksUsers,
  List<Strategy>? strategies,
}) {
  final city = rules.city;
  final variant = rules.roadworksInForce;
  final playerCount = profiles.length;
  final last = order.last;
  var crews = 0;
  for (var player = 0; player < playerCount; player++) {
    final tilesLeft = city.roadLength - tiles[player];
    final roadworksAvailable =
        player == last &&
        variant.on &&
        roadworksOffered(
          place: playerCount,
          lowestPlace: playerCount,
          rules: city,
          nextTileGated: gated[player] && rules.gateBlocksRoadworks,
        ) &&
        bolts[player] >= variant.cost &&
        tilesLeft > 0;
    final canBuild = _canBuildAtStop(
      rules,
      bolts[player],
      tiles[player],
      gated: gated[player],
    );
    final choice = strategies == null
        ? profiles[player].chooseLastPlace(
            random,
            canBuild: canBuild,
            roadworksAvailable: roadworksAvailable,
          )
        : chooseStopStrategy(
            strategies[player],
            profiles[player],
            random,
            canBuild: canBuild,
            roadworksAvailable: roadworksAvailable,
            bolts: bolts[player],
            rules: city,
          );
    switch (choice) {
      case LastPlaceChoice.roadworks:
        // The crew lays the player's own next tile for the variant's price (free under the shipping Roadworks).
        bolts[player] -= variant.cost;
        tiles[player] += 1;
        roadworksUsers.add(ids[player]);
        crews += 1;
      case LastPlaceChoice.save:
        // The study's Save rules (SaveRule): the app's own rule is everyone. A player who saves without the bonus still saved.
        final gets = switch (rules.saveRule) {
          SaveRule.everyone => true,
          SaveRule.lastOnly => player == last,
          SaveRule.unaffordableOnly => bolts[player] < city.tileCost,
        };
        if (gets) bolts[player] += city.saveBonus;
      case LastPlaceChoice.build:
        _buildAtStop(rules, bolts, tiles, gated, player);
    }
  }
  return crews;
}

/// Whether [player] can take a Build at this stop: a gated next tile needs one tile's Bolts to open the gate; otherwise
/// at least one tile must be affordable and left to build.
bool _canBuildAtStop(
  SimRules rules,
  int bolts,
  int tiles, {
  required bool gated,
}) {
  final city = rules.city;
  if (gated) return bolts >= _gateOpenCost(rules);
  final affordable = tilesToBuy(bolts: bolts, rules: city);
  return min(affordable, city.roadLength - tiles) >= 1;
}

/// The Bolts opening a gate costs: one tile's Bolts when [SimRules.gateOpeningCostsBolts], otherwise nothing.
int _gateOpenCost(SimRules rules) => rules.gateOpeningCostsBolts
    ? tileBuildCost(1, tileCost: rules.city.tileCost)
    : 0;

/// Applies a Build for [player]: opens its gate for one tile's Bolts (no tile), or lays the most tiles its Bolts allow
/// up to buildCap and the tiles left.
void _buildAtStop(
  SimRules rules,
  List<int> bolts,
  List<int> tiles,
  List<bool> gated,
  int player,
) {
  final city = rules.city;
  if (gated[player]) {
    gated[player] = false;
    bolts[player] -= _gateOpenCost(rules);
    return;
  }
  final affordable = tilesToBuy(bolts: bolts[player], rules: city);
  final count = min(affordable, city.roadLength - tiles[player]);
  tiles[player] += count;
  bolts[player] -= tileBuildCost(count, tileCost: city.tileCost);
}
