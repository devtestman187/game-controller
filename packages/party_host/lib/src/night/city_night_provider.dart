import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:game_kit/game_kit.dart' show RoundResult;

import '../bolts_setting.dart';
import '../city/city_night.dart';
import '../city/city_night_save.dart';
import '../city/night_adapter.dart';
import '../look_providers.dart' show lookClockProvider, lookSettingsProvider;
import '../look_settings.dart' show LookSettings;
import '../prefs.dart';
import 'night_settings.dart';

/// The City Rush night running on this host, or null when none runs (a Quick night, or no night).
///
/// The party night drives it: its start starts this night for a City Rush setting, each round it records
/// is played here too, and its end clears it. The night is saved after each change, and a host that restarts
/// resumes it. Nothing here reads the party night, so the two providers cannot depend on each other in a loop.
final cityNightProvider = NotifierProvider<CityNightNotifier, CityNight?>(CityNightNotifier.new);

/// Whether the coming game (index gamesPlayed) is a day board, as the lobby and the opening show it. With a night it is
/// [CityNight.boardTimeFor]; before the night exists (the lobby) it is the first-game rule the night will start with.
bool comingGameIsDay(WidgetRef ref) =>
    comingGameIsDayFor(ref.watch(lookSettingsProvider), ref.watch(cityNightProvider), ref.read(lookClockProvider)());

/// [comingGameIsDay] read once, for code that runs outside a build (a start flow, a broadcast): the same rule, no watch.
bool comingGameIsDayNow(WidgetRef ref) =>
    comingGameIsDayFor(ref.read(lookSettingsProvider), ref.read(cityNightProvider), ref.read(lookClockProvider)());

/// The one rule behind [comingGameIsDay] and [comingGameIsDayNow]; also for code with no widget ref (the Godot driver),
/// which passes what it read.
bool comingGameIsDayFor(LookSettings settings, CityNight? night, DateTime now) {
  if (night != null) return night.boardTimeFor(night.gamesPlayed, mapTime: settings.mapTime);
  return boardIsDay(settings.mapTime, gameIndex: 0, firstGameDay: firstGameIsDay(settings.choice, now));
}

/// Holds the City Rush night and saves each change to the host's prefs.
class CityNightNotifier extends Notifier<CityNight?> {
  @override
  CityNight? build() => _saveOnHost().load(decider: NightChampionDecider());

  /// Starts a City Rush night for [playerIds] under [settings], and saves it. Throws [StateError] when
  /// [settings] are not City Rush (see cityNightFor).
  void start(NightSettings settings, List<String> playerIds) {
    final look = ref.read(lookSettingsProvider).choice;
    final night = cityNightFor(
      settings,
      playerIds,
      baseRules: ref.read(boltsRulesProvider),
      firstGameDay: firstGameIsDay(look, ref.read(lookClockProvider)()),
    );
    state = night;
    unawaited(_saveOnHost().save(night));
  }

  /// Plays a round in the night and saves it. A team round (`result.isTeam`) pays its winners the team Bolts
  /// and the rest the loser Bolts, or everyone the draw Bolts when the round is drawn. A round with no game
  /// left, or with no night running, changes nothing.
  void recordRound(RoundResult result) {
    final night = state;
    if (night == null || night.gamesPlayed >= night.rules.nightGames) return;
    final isTeamRound = result.isTeam;
    // A winner who joined after the night started has no place in it, so only the night's own players count.
    final teamWinners = {
      for (final id in result.winners)
        if (night.playerIds.contains(id)) id,
    };
    night.applyRound(
      RoundResultPlacing(result),
      teamWinners: isTeamRound ? teamWinners : null,
      teamDraw: isTeamRound && result.draw,
    );
    night.placeStructures(result);
    unawaited(_saveOnHost().save(night));
    ref.notifyListeners();
  }

  /// Saves the night after a change made to it in place (a stop's builds) and tells whoever watches it. Does nothing
  /// when no night runs.
  void commit() {
    final night = state;
    if (night == null) return;
    unawaited(_saveOnHost().save(night));
    ref.notifyListeners();
  }

  /// Lets [playerId] into the running night on the first free road (see CityNight.lateJoin), saves it and tells whoever
  /// watches it. False, with nothing changed, when no night runs, the id is in already, or no road is free.
  bool lateJoin(String playerId) {
    final night = state;
    if (night == null) return false;
    try {
      night.lateJoin(playerId);
    } on StateError {
      return false;
    }
    commit();
    return true;
  }

  /// Records that the stop after game [round] is committed, then saves the night: a restart does not run it again.
  void commitStop(int round) {
    state?.markStopDone(round);
    commit();
  }

  /// Ends the City Rush night, clearing the saved one: the party night's end does this.
  void clear() {
    state = null;
    unawaited(_saveOnHost().clear());
  }

  CityNightSave _saveOnHost() => CityNightSave(ref.read(prefsProvider));
}
