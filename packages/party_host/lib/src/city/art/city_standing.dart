/// Where each player stands on the City Rush map: tiles to go to the Plaza, Bolts and rank. One helper for the host phone,
/// the joined phones and the tap cards, so every screen ranks the same way the crown does.
library;

import '../../night/champion.dart';
import '../board.dart';
import 'city_scene.dart';

/// One player's standing: [tilesToGo] to the Plaza, the [bolts] held, and the [rank], 1 being closest. Players level on
/// both share a rank, and the next rank skips the tied places (1, 1, 3).
typedef CityStanding = ({String playerId, int rank, int tilesToGo, int bolts});

/// The tiles between [token] and the Plaza at the end of its road. A road is [CityRules.roadLength] tiles long (the layout
/// refuses any other), the Plaza being the last.
int tilesToGo(CitySnapshot snapshot, Token token) => snapshot.rules.roadLength - 1 - token.tilePosition;

/// Every player of [snapshot], best first (players level on both numbers in the snapshot's order): ranked by tiles to go,
/// then Bolts, by [ChampionChain.cityRush], the chain that names the night's champions. A snapshot with no Bolts strip
/// counts every player as holding none.
List<CityStanding> cityStandings(CitySnapshot snapshot) {
  final entries = [
    for (final token in snapshot.tokens)
      ChampionEntry(
        id: token.playerId,
        points: 0,
        plazaDistance: tilesToGo(snapshot, token),
        bolts: snapshot.bolts?.of(token.playerId) ?? 0,
      ),
  ];
  final ranks = ChampionChain.cityRush.ranks(entries);
  final standings = [
    for (final entry in entries)
      (playerId: entry.id, rank: ranks[entry.id]!, tilesToGo: entry.plazaDistance!, bolts: entry.bolts!),
  ];
  // A stable sort: players with the same rank keep the snapshot's order.
  return [
    for (final rank in ({for (final s in standings) s.rank}.toList()..sort()))
      ...standings.where((s) => s.rank == rank),
  ];
}
