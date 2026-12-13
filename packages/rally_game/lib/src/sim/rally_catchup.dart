import 'rally_car.dart';
import 'rally_rules.dart';
import 'rally_track.dart';

/// Player ids from first place to last by race distance. Equal distances
/// keep slot order.
List<String> rallyPlaceOrder(Iterable<RallyCar> cars, RallyTrack track) {
  final list = cars.toList();
  final distance = {for (final c in list) c.id: c.raceDistance(track)};
  final order = [for (var i = 0; i < list.length; i++) i]
    ..sort((a, b) {
      final byDistance = distance[list[b].id]!.compareTo(distance[list[a].id]!);
      return byDistance != 0 ? byDistance : a.compareTo(b);
    });
  return [for (final i in order) list[i].id];
}

/// Light catch-up: places ceil(N/2)+1 to N, the back half, from [order].
List<String> rallyBackHalf(List<String> order) {
  final first = (order.length + 1) ~/ 2;
  return order.sublist(first.clamp(0, order.length));
}

/// The drift charge factor of a car: the catch-up factor in the back half.
double rallyChargeFactor(bool backHalf) => backHalf ? RallyRules.catchUpChargeFactor : 1;
