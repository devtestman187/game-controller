import 'dart:math';

import '../../packages/party_host/lib/src/city/rules.dart';
import 'bots.dart';
import 'sim_rules.dart';
import 'strategies.dart';

/// The app's stop (StopModel.app; stop_controller.dart `_apply`): every player in seat order draws Build, Save or
/// Roadworks, and the effects follow the app. [strategies] (null: every seat keeps its profile's chooseLastPlace) gives
/// each seat a stop strategy. Roadworks is offered to every seat on the lowest place (the highest number in
/// [StopState.places], as city_night.dart does), and gives one free tile on the player's own road with no Build that
/// stop. A Build pays for the most tiles its Bolts allow, up to buildCap and the tiles left; a gated next tile is opened
/// for one tile's Bolts instead, with no tile laid. A player who cannot build, or who chooses Save, gets the save bonus.
/// Returns the number of Roadworks crews that worked.
int stopApp(
  StopState state, {
  required SimRules rules,
  required List<BotProfile> profiles,
  required Random random,
  required Set<String> roadworksUsers,
  List<Strategy>? strategies,
}) {
  final city = rules.city;
  final variant = rules.roadworksInForce;
  final playerCount = profiles.length;
  final order = state.order;
  final bolts = state.bolts;
  final tiles = state.tiles;
  final gated = state.gated;
  final ids = state.ids;
  final last = order.last;
  final places = state.places;
  final lowestPlace = places.reduce(max);
  var crews = 0;
  for (var player = 0; player < playerCount; player++) {
    final tilesLeft = city.roadLength - tiles[player];
    final roadworksAvailable =
        variant.on &&
        roadworksOffered(
          place: places[player],
          lowestPlace: lowestPlace,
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

/// One app stop's inputs, one entry per seat: the seats in [order] (best place first, so its last entry is last place),
/// each seat's Bolts, tiles, gate, id and [places]. The stop changes [bolts], [tiles] and [gated] in place.
final class StopState {
  const StopState({
    required this.order,
    required this.bolts,
    required this.tiles,
    required this.gated,
    required this.ids,
    required this.places,
  });

  /// The seats, best place first.
  final List<int> order;

  /// Each seat's Bolts, changed by the stop.
  final List<int> bolts;

  /// Each seat's tiles built on its road, changed by the stop.
  final List<int> tiles;

  /// Whether a gate stands on each seat's next unbuilt tile, cleared by a gate opening.
  final List<bool> gated;

  /// One id per seat, in seat order.
  final List<String> ids;

  /// Each seat's place this round, 1 best; equal places share one (a team round's winners, or a draw).
  final List<int> places;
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
