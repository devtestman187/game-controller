import 'rally_ranking.dart';
import 'rally_rules.dart';

/// Light catch-up: places ceil(N/2)+1 to N, the back half, from the shown
/// [places] (the same ranking the players see).
List<String> rallyBackHalf(List<RallyPlace> places) {
  final first = (places.length + 1) ~/ 2;
  return [for (final p in places.skip(first)) p.id];
}

/// The drift charge factor of a car: the catch-up factor in the back half.
double rallyChargeFactor(bool backHalf) => backHalf ? RallyRules.catchUpChargeFactor : 1;
