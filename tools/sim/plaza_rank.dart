/// The V3 tie chain that ranks the players to reach the Plaza first, split out of night_sim.dart.
import '../../packages/party_host/lib/src/city/rules.dart';

/// One player's standing for [rankPlazaFirst]: the stop at which the road first became complete (null when it never
/// did), the tiles built and the Bolts held.
typedef PlazaStanding = ({
  String playerId,
  int? arrivalStop,
  int distanceTiles,
  int boltsLeft,
});

/// The V3 tie chain, computed on the same nights as [rankFinal]: a player who completed the road at an earlier stop
/// ranks above one who completed it later, then the greater distance, then the more Bolts; a player who never completed
/// it ranks below every arrival. Tied players share a place (standard competition ranking, so 1, 1, 3).
List<FinalPlace> rankPlazaFirst(List<PlazaStanding> players) {
  final order = List.generate(players.length, (index) => index)
    ..sort((i, j) {
      final byRank = _comparePlazaFirst(players[i], players[j]);
      return byRank != 0 ? byRank : i.compareTo(j);
    });
  final ranked = <FinalPlace>[];
  for (var position = 0; position < order.length; position++) {
    final player = players[order[position]];
    final tiedWithAbove =
        position > 0 &&
        _comparePlazaFirst(players[order[position - 1]], player) == 0;
    ranked.add((
      playerId: player.playerId,
      place: tiedWithAbove ? ranked.last.place : position + 1,
    ));
  }
  return ranked;
}

/// Negative when [a] ranks above [b] under the V3 tie chain, positive when below, zero when tied on all three steps.
int _comparePlazaFirst(PlazaStanding a, PlazaStanding b) {
  final arrivalA = a.arrivalStop;
  final arrivalB = b.arrivalStop;
  if (arrivalA != arrivalB) {
    if (arrivalA == null) return 1;
    if (arrivalB == null) return -1;
    return arrivalA.compareTo(arrivalB);
  }
  if (a.distanceTiles != b.distanceTiles) {
    return b.distanceTiles.compareTo(a.distanceTiles);
  }
  return b.boltsLeft.compareTo(a.boltsLeft);
}
