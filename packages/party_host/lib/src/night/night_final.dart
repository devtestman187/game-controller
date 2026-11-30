import 'package:connection/connection.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../city/city_night.dart';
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

/// The champions of [night]: on a City Rush night ([city] not null) the player closest to the Plaza, then Bolts, then
/// shared; on a Quick night the most points among [players].
Set<String> finalChampions(NightState night, CityNight? city, List<GamePlayer> players) =>
    city != null ? city.champions() : night.championsAmong(players);
