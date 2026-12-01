import 'package:connection/connection.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../city/city_night.dart';
import '../text/night_text.dart';
import 'champion.dart';
import 'city_night_provider.dart';
import 'night_state.dart';
import 'party_night.dart';

/// Whether the night's final scores show now: the night is over, and a City Rush night has also committed the stop
/// after its last game (or ended early), so the crown and the celebration wait for that stop.
///
/// [NightState.isOver] still means "all rounds played" for recording and routing; only the scoreboard's "final"
/// reads this.
final nightFinalProvider = Provider<bool>((ref) {
  final night = ref.watch(partyNightProvider);
  final city = ref.watch(cityNightProvider);
  if (night == null || !night.isOver) return false;
  return city == null || night.isEndedEarly || city.stopCommitted(night.rounds);
});

/// The champions of a final night and the line under their names.
typedef FinalOutcome = ({Set<String> champions, String? reason});

/// The champions of [night] and why they won, from one run of the City Rush champion chain: on a City Rush night
/// ([city] not null) the player closest to the Plaza, then Bolts, then shared; on a Quick night the most points among
/// [players], with no reason. The reason is also null before the night is over.
FinalOutcome finalOutcome(NightState night, CityNight? city, List<GamePlayer> players) {
  if (city == null) return (champions: night.championsAmong(players), reason: null);
  final result = city.championResult();
  return (champions: result.ids, reason: night.isOver ? _reasonOf(result.decidedBy) : null);
}

/// The champions of [night]: on a City Rush night ([city] not null) the player closest to the Plaza, then Bolts, then
/// shared; on a Quick night the most points among [players].
Set<String> finalChampions(NightState night, CityNight? city, List<GamePlayer> players) =>
    finalOutcome(night, city, players).champions;

/// Why the City Rush champions won, for the line under their names; null on a Quick night ([city] null). It reads the
/// champion chain's own result, so it can never disagree with [finalChampions]. Null too before the night is over.
String? finalChampionReason(NightState night, CityNight? city) => finalOutcome(night, city, const []).reason;

String? _reasonOf(ChampionStep step) => switch (step) {
  ChampionStep.plazaDistance => NightText.crownPlaza,
  ChampionStep.bolts => NightText.crownPlazaBolts,
  ChampionStep.shared => NightText.crownPlazaShared,
  ChampionStep.points || ChampionStep.lastGamePlace => null,
};
