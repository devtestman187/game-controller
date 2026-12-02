/// The stop strategies of the night simulator's seats, and the seat mixes that assign them.
///
/// The strategy definitions are an assumption of the study: the app does not say how a player chooses at a stop, so
/// each strategy here is the sim's own guess, and each mix names which seats play which one.
import 'dart:math';

import '../../packages/party_host/lib/src/city/rules.dart';
import 'bots.dart';

/// How a seat takes its last-place choice at a stop when it is not Roadworks.
enum Strategy {
  /// Build as much as paid for; save only when nothing is affordable.
  buildAtOnce,

  /// Save until holding a full Build (buildCap tiles at tileCost), then build as much as paid for.
  saveFirst,

  /// The old bot's rule: save with the profile's saveChance, else build.
  mixed,
}

/// The seat mixes, by name: every seat builds at once, every seat saves first, every seat is mixed, even seats build at
/// once and odd seats save first, and the seats cycle through the three strategies.
const strategyMixNames = ['allBuild', 'allSave', 'allMixed', 'seat2', 'seat3'];

/// The strategies a seat-cycling mix ('seat3') plays in turn, by seat % 3.
const _seat3Cycle = [Strategy.buildAtOnce, Strategy.saveFirst, Strategy.mixed];

/// The strategy of each of [players] seats in the mix [mix] (one of [strategyMixNames]), in seat order.
List<Strategy> strategiesFor(String mix, int players) => switch (mix) {
  'allBuild' => List.filled(players, Strategy.buildAtOnce),
  'allSave' => List.filled(players, Strategy.saveFirst),
  'allMixed' => List.filled(players, Strategy.mixed),
  'seat2' => [
    for (var seat = 0; seat < players; seat++)
      seat.isEven ? Strategy.buildAtOnce : Strategy.saveFirst,
  ],
  'seat3' => [
    for (var seat = 0; seat < players; seat++)
      _seat3Cycle[seat % _seat3Cycle.length],
  ],
  _ => throw ArgumentError.value(mix, 'mix', 'is not a strategy mix name'),
};

/// Whether [mix] gives different seats different strategies ('seat2' or 'seat3'), not one strategy for every seat.
bool isSeatMix(String mix) => mix == 'seat2' || mix == 'seat3';

/// The last-place choice at a stop under [strategy] for a seat with [profile].
///
/// Roadworks comes first, as in [BotProfile.chooseLastPlace]: when it is offered and the profile's roll passes, the seat
/// takes it and no other draw is made. Otherwise a seat that cannot build saves; a seat that can build decides by
/// [strategy], drawing only for [Strategy.mixed].
LastPlaceChoice chooseStopStrategy(
  Strategy strategy,
  BotProfile profile,
  Random r, {
  required bool canBuild,
  required bool roadworksAvailable,
  required int bolts,
  required CityRules rules,
}) {
  if (roadworksAvailable && r.nextDouble() < profile.roadworksChance) {
    return LastPlaceChoice.roadworks;
  }
  if (!canBuild) return LastPlaceChoice.save;
  final saves = switch (strategy) {
    Strategy.buildAtOnce => false,
    Strategy.saveFirst => bolts < rules.buildCap * rules.tileCost,
    Strategy.mixed => r.nextDouble() < profile.saveChance,
  };
  return saves ? LastPlaceChoice.save : LastPlaceChoice.build;
}
