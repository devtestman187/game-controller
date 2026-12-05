/// The tune6 study's two stats, pure functions over finished nights: how far the bottom half of a night is from the
/// Plaza at the end, and how often a night has a comeback. They read [NightResult]s only and draw no random numbers.
///
/// A standing is the road tiles left to the Plaza (fewer is better). The bottom half is the players strictly behind the
/// ceil(n/2)-th player; players tied with that player are top half, so the seat order never decides a half. The same rule
/// holds after game 2 and at the end.
import 'night_sim.dart';

/// The indices of the bottom-half players for [tilesLeft] (road tiles left per player, in seat order): those with
/// strictly more tiles left than the ceil(n/2)-th best player. Empty for no players or when all are tied.
Set<int> bottomHalf(List<int> tilesLeft) {
  if (tilesLeft.isEmpty) return {};
  final sorted = List.of(tilesLeft)..sort();
  final cut = sorted[(tilesLeft.length + 1) ~/ 2 - 1];
  return {
    for (var player = 0; player < tilesLeft.length; player++)
      if (tilesLeft[player] > cut) player,
  };
}

/// The road tiles left to the Plaza of each player after the stop of the middle game (the sim's full standing at game 2:
/// game `max(1, games ~/ 2)`, game 2 of 5), in seat order.
List<int> midTilesLeft(NightResult night, int roadLength) {
  final midGame = night.games ~/ 2 < 1 ? 1 : night.games ~/ 2;
  return [
    for (final tiles in night.tilesAfterGame[midGame - 1]) roadLength - tiles,
  ];
}

/// The road tiles left to the Plaza of each player at the end of [night], in seat order.
List<int> endTilesLeft(NightResult night, int roadLength) => [
  for (final tiles in night.tiles) roadLength - tiles,
];

/// The mean road tiles left at the end over the bottom-half players of every night in [nights] (every such player counts
/// once, so a night with more of them weighs more). 0 when there is no such player.
double bottomHalfEndDistance(
  Iterable<NightResult> nights, {
  required int roadLength,
}) {
  var sum = 0;
  var count = 0;
  for (final night in nights) {
    final left = endTilesLeft(night, roadLength);
    for (final player in bottomHalf(left)) {
      sum += left[player];
      count++;
    }
  }
  return count == 0 ? 0 : sum / count;
}

/// The share of [nights] with at least one comeback: a player in the bottom half after game 2 who ends in the top half.
/// A night with two comebacks counts once. 0 for no nights.
double comebackRate(Iterable<NightResult> nights, {required int roadLength}) {
  var total = 0;
  var withComeback = 0;
  for (final night in nights) {
    total++;
    final endBottom = bottomHalf(endTilesLeft(night, roadLength));
    final midBottom = bottomHalf(midTilesLeft(night, roadLength));
    if (midBottom.any((player) => !endBottom.contains(player))) withComeback++;
  }
  return total == 0 ? 0 : withComeback / total;
}
