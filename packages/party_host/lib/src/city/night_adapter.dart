/// The real round placing and champion chain, put behind the City interfaces
/// from `stubs.dart` so the City screens and the night flow can swap the stubs
/// out without changing their own code.
///
/// This is the only City file that imports the night's code (`night/`, for the
/// champion chain and the night's settings) and `game_kit` (for the round result).
/// The rest of the City code imports neither, so it stays testable on its own.
library;

import 'package:game_kit/game_kit.dart' show RoundResult;

import '../night/champion.dart';
import '../night/night_settings.dart';
import 'city_night.dart';
import 'rules.dart';
import 'stubs.dart';

/// Places the players of one round from the placing the round recorded: each
/// player's `place` stat, 1 being the best.
final class RoundResultPlacing implements RoundPlacing {
  /// Creates the placing that reads [_result]'s `place` stats.
  const RoundResultPlacing(this._result);

  final RoundResult _result;

  /// Returns one placing per id in [playerIds]. When no listed player has a `place`
  /// stat, the round is ranked by points instead: a player's place is 1 plus the
  /// number of listed players with more points, so ties share the higher place.
  /// Otherwise a player with no `place` stat is placed after the placed players, in
  /// the order listed. Throws [ArgumentError] when a player id is listed more than once.
  @override
  Map<String, int> placeRound(List<String> playerIds) {
    if (playerIds.toSet().length != playerIds.length) {
      throw ArgumentError.value(playerIds, 'playerIds', 'a player id must be listed only once');
    }
    final recorded = {
      for (final id in playerIds)
        if (_result.stats[id]?['place'] case final int place) id: place,
    };
    if (recorded.isEmpty) {
      return {for (final id in playerIds) id: 1 + playerIds.where((other) => _pointsOf(other) > _pointsOf(id)).length};
    }
    var lastPlace = recorded.values.fold(0, (best, place) => place > best ? place : best);
    final places = <String, int>{};
    for (final id in playerIds) {
      final recordedPlace = recorded[id];
      if (recordedPlace != null) {
        places[id] = recordedPlace;
      } else {
        lastPlace++;
        places[id] = lastPlace;
      }
    }
    return places;
  }

  /// The points [id] scored this round, zero when the round has no entry for them.
  int _pointsOf(String id) => _result.points[id] ?? 0;
}

/// Picks the night's champion set with the real champion chain. The default
/// chain is City Rush: closest to the Plaza, then most bolts, then a shared win.
final class NightChampionDecider implements ChampionDecider {
  /// Creates the decider; [chain] defaults to [ChampionChain.cityRush]. Pass only a chain
  /// whose steps never read points: every entry carries 0 points, so a points step ties
  /// every entry and shares the win.
  NightChampionDecider([ChampionChain? chain]) : _chain = chain ?? ChampionChain.cityRush;

  final ChampionChain _chain;

  /// Returns the ids of the champions among [entries]; empty when there are
  /// none. Points are 0 for every entry, since the City Rush steps never read
  /// them.
  @override
  Set<String> decideChampions(List<CityChampionEntry> entries) => decide(entries).ids;

  /// The champions and the chain step that decided them; the same entries as [decideChampions].
  @override
  ChampionResult decide(List<CityChampionEntry> entries) {
    return _chain.decide([
      for (final entry in entries)
        ChampionEntry(id: entry.playerId, points: 0, plazaDistance: entry.plazaDistance, bolts: entry.bolts),
    ]);
  }
}

/// Starts the City Rush night for [playerIds] from the host's [settings]: a Kids night when
/// [NightSettings.isKids], with the real champion chain. Throws [StateError] when the settings
/// are not City Rush, since a Quick night plays no City Rush night. The night plays by [baseRules], the standard rules
/// unless the host's Bolts settings are given.
CityNight cityNightFor(
  NightSettings settings,
  List<String> playerIds, {
  CityRules baseRules = CityRules.standard,
  bool firstGameDay = false,
}) {
  if (!settings.cityRush) {
    throw StateError('only a City Rush night starts a City night; these settings are not City Rush');
  }
  return CityNight.start(
    playerIds: playerIds,
    kids: settings.isKids,
    decider: NightChampionDecider(),
    baseRules: baseRules,
    firstGameDay: firstGameDay,
  );
}
