import 'dart:math' as math;

import 'package:connection/connection.dart';

import '../night/night_captions.dart';
import '../night/night_final.dart';
import '../night/night_pick.dart';
import '../night/night_state.dart';
import '../text/map_home_text.dart';
import '../text/night_setup_text.dart';
import '../text/night_text.dart';

// The words and numbers the City Rush map home shows between games, as pure functions. The 2D screens
// (map_home_stage.dart, map_home_way_on.dart, night_between_games.dart) and the Godot feed (godot/godot_home_driver.dart)
// both call these, so the two can never say different things.

/// The header's first line: the final map says "Final scores", else the games played so far ("After game 3 of 5").
String mapHomeTitle({required bool isFinal, required int game, required int games}) =>
    isFinal ? NightText.finalScores : MapHomeText.afterGame(game, games);

/// The header's second line with no stop running, and whether it is the last-game banner (the bolt and "x2" follow its
/// words). [outcome] is the final outcome on the final map, else null; [stopLine] is the line a running stop gives
/// (its lock count, its shop hint or "Building the roads"), else null; [isVoting] is whether the vote strip stands in
/// the banner's slot.
({String line, bool lastGame}) mapHomeHeaderLine({
  required FinalOutcome? outcome,
  String? stopLine,
  required bool isVoting,
  required bool isNextRoundTheLast,
}) {
  if (outcome != null) return (line: outcome.reason ?? MapHomeText.closestLeads, lastGame: false);
  if (stopLine != null) return (line: stopLine, lastGame: false);
  if (isVoting && isNextRoundTheLast) return (line: NightText.lastGameBanner, lastGame: true);
  return (line: MapHomeText.closestLeads, lastGame: false);
}

/// The players who won the round just played, from the points it paid, as the chip's banner says it; null when it paid
/// nobody, and null with no stop open ([stopOpen] false): the stage builds the banner only while a stop's choices are
/// open.
String? mapHomeResults(NightState party, List<GamePlayer> roster, {required bool stopOpen}) {
  if (!stopOpen) return null;
  final rows = party.rows(roster).where((r) => r.roundPoints > 0).toList();
  if (rows.isEmpty) return null;
  final best = rows.fold(0, (most, r) => math.max(most, r.roundPoints));
  return MapHomeText.roundWon([
    for (final r in rows)
      if (r.roundPoints == best) NightText.playerName(r.nickname, r.number),
  ]);
}

/// The seconds the next-game card says are left, for a wait bar of [wait] that has filled by [filled] (0 to 1): counted
/// down to the next whole second, to the millisecond so a float's last digit cannot tip it over.
int mapHomeSecondsLeft(Duration wait, double filled) {
  final leftMs = (wait.inMilliseconds * (1 - filled)).round();
  return (leftMs + 999) ~/ 1000;
}

/// "Next: game, why" for the night's own [pick] of the next round, or null when no pick for that round is there (a vote
/// not settled yet). The words only: making the pick is the caller's.
String? nextGameWords(NightPick? pick) {
  if (pick == null) return null;
  final why = pick.reason;
  return NightText.nextGame(NightSetupText.gameName(pick.variant.game), why == null ? null : directorReasonPhrase(why));
}
