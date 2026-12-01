/// Stand-ins behind the two decisions the City Rush rules will make: how each
/// player places in a round, and who takes the night's champion. The stubs
/// return canned answers so the screens and the night flow can be built before
/// the real rules exist. Only the champion result type comes from the night's champion code.
library;

import '../night/champion.dart' show ChampionResult, ChampionStep;

/// Places every player in one round. The result is each player's placing, the
/// same shape as the points map in a round result: keyed by player id, with 1
/// for the best place.
abstract interface class RoundPlacing {
  /// Returns one placing per id in [playerIds], 1 being the best.
  Map<String, int> placeRound(List<String> playerIds);
}

/// The canned [RoundPlacing]: it places players in the order they are listed,
/// so the first player is 1st. No real scoring happens here.
final class StubRoundPlacing implements RoundPlacing {
  /// Creates the stub placing.
  const StubRoundPlacing();

  /// Throws [ArgumentError] when a player id is listed more than once.
  @override
  Map<String, int> placeRound(List<String> playerIds) {
    if (playerIds.toSet().length != playerIds.length) {
      throw ArgumentError.value(playerIds, 'playerIds', 'a player id must be listed only once');
    }
    return {for (var index = 0; index < playerIds.length; index++) playerIds[index]: index + 1};
  }
}

/// One player's figures for the champion decision: how far their last tile is
/// from the Plaza and how many bolts they hold.
///
/// This is a City type of its own, not the night's `ChampionEntry`. The shape
/// differs in three ways: the id is named [playerId] rather than `id`; the
/// figures are required ints here, where the night's are nullable; and there is
/// no `points` or `lastGamePlace`, because the City Rush champion is decided on
/// distance and bolts only. The City code imports nothing from `night/`, so the
/// board and the stubs can be built and tested without the night's code.
final class CityChampionEntry {
  /// Creates an entry for [playerId]. [plazaDistance] is the tiles left to the
  /// Plaza; [bolts] is the bolts the player holds.
  const CityChampionEntry({required this.playerId, required this.plazaDistance, required this.bolts});

  /// The player this entry is for.
  final String playerId;

  /// The tiles left between the player's token and the Plaza.
  final int plazaDistance;

  /// The bolts the player holds.
  final int bolts;
}

/// Picks the night's champion set from the entries. The set holds the ids of
/// the players who share the win; one player alone is a set of one.
abstract interface class ChampionDecider {
  /// Returns the ids of the champions among [entries]; empty when there are none.
  Set<String> decideChampions(List<CityChampionEntry> entries);

  /// Returns the champions among [entries] and the step that decided them.
  ChampionResult decide(List<CityChampionEntry> entries);
}

/// The canned [ChampionDecider]: every entry shares the win, whatever its
/// figures say. There is no tie-break here; the real steps come later.
final class StubChampionDecider implements ChampionDecider {
  /// Creates the stub decider.
  const StubChampionDecider();

  @override
  Set<String> decideChampions(List<CityChampionEntry> entries) {
    return {for (final entry in entries) entry.playerId};
  }

  @override
  ChampionResult decide(List<CityChampionEntry> entries) =>
      ChampionResult(ids: decideChampions(entries), decidedBy: ChampionStep.shared);
}
