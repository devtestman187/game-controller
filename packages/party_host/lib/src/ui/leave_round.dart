import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../abandon_signal.dart';
import '../night/party_night.dart';
import '../text/night_text.dart';
import 'games_screen.dart';
import 'night_scoreboard_screen.dart';
import 'round_phase.dart';

/// Whether [route] is the game picker, or the first route the app has: the
/// night's screens clear back to it (M14 c1), so a night never piles a phone's
/// back stack with a round's routes.
bool isGamePickerRoute(Route<Object?> route) => route.settings.name == gamesRouteName || route.isFirst;

/// Goes back to the game picker (or the main screen, if the game was opened
/// from somewhere else).
void leaveForGamePicker(BuildContext context) => Navigator.of(context).popUntil(isGamePickerRoute);

/// Ends the round the host can't show any more (m12 §2.10): the session
/// records it and ends its view `abandoned`, then this goes back to the game
/// picker. Quit in the pause menu goes back the same way, but a quit round
/// ends its view `quit`: the players chose to stop.
///
/// Does nothing and returns false when no round is on (the results, a scoreboard
/// or the picker): there is no round to end, and the host comes back where it was.
bool abandonRound(BuildContext context) {
  final container = ProviderScope.containerOf(context, listen: false);
  if (!container.read(roundPhaseProvider).isOn) return false;
  container.read(hostAbandonProvider).fire();
  final night = container.read(partyNightProvider);
  if (night == null) {
    leaveForGamePicker(context);
    return true;
  }
  final navigator = Navigator.of(context);
  if (night.round > 0) {
    navigator.pushAndRemoveUntil(
      MaterialPageRoute<void>(builder: (_) => const NightScoreboardScreen()),
      isGamePickerRoute,
    );
  } else {
    navigator.popUntil((r) => r.settings.name == nightStartRouteName || isGamePickerRoute(r));
  }
  ScaffoldMessenger.maybeOf(context)?.showSnackBar(const SnackBar(content: Text(NightText.awayTooLong)));
  return true;
}
