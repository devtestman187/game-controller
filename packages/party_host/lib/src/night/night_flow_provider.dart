import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers.dart';
import 'city_night_provider.dart';
import 'city_stop_provider.dart';
import 'late_join.dart';
import 'night_director.dart';
import 'night_flow.dart';
import 'night_flow_controller.dart';
import 'night_pick_provider.dart';
import 'night_vote.dart';
import 'party_night.dart';

/// How long each night card stays; a test overrides it.
final nightPacingProvider = Provider<NightPacing>((ref) => const NightPacing());

/// The scheduler the night's timers use; null is real time, a test overrides it with a fake clock.
final nightScheduleProvider = Provider<NightSchedule?>((ref) => null);

/// Counts the events the night's flow accepts, so code that follows the night with no screen (the Godot map home) hears
/// each step: the flow controller has no change signal of its own. Read the stage from the controller itself.
final nightFlowEventProvider = NotifierProvider<NightFlowEventNotifier, int>(NightFlowEventNotifier.new);

/// Holds the count behind [nightFlowEventProvider].
class NightFlowEventNotifier extends Notifier<int> {
  @override
  int build() => 0;

  /// Tells the listeners that the flow moved.
  void moved() => state++;
}

/// The controller of the night running now, or null when none runs. It stays the same while the night changes and is
/// built again only when a night starts or ends early or is cleared; a night loaded after rounds were played
/// resumes at their scoreboard, and a Quick night loaded after its last round has no controller, a City Rush one
/// resumes at the last scoreboard.
/// It never begins by itself: the screen that shows the night calls begin.
final nightFlowControllerProvider = Provider<NightFlowController?>((ref) {
  // The last round's end is not a change here: its ceremony and end still run on this controller.
  final length = ref.watch(
    partyNightProvider.select((night) => night == null || night.isEndedEarly ? null : night.length),
  );
  if (length == null) return null;
  final played = ref.read(partyNightProvider)?.round ?? 0;
  // A City Rush night loaded after its last round resumes at that scoreboard: its last stop still runs.
  if (played >= length.rounds && ref.read(cityNightProvider) == null) return null;
  final pacing = ref.watch(nightPacingProvider);
  final schedule = ref.watch(nightScheduleProvider);
  // The director's rule for a round's game comes from the pick the night made for it; a host pick has none.
  DirectorReason? reasonFor(int round) => ref.read(nightPickProvider.notifier).pickFor(round)?.reason;
  // A phone that joined late enters at a how-to card, before that round's seats are read (late_join.dart).
  late final NightFlowController controller;
  final admit = admitAtHowTo(ref, () => controller);
  // The vote and the pick for the next round start as the scoreboard begins, not when a screen draws a frame: with
  // another surface in front a stopped screen draws none.
  void onEvent(NightEvent event) {
    admit(event);
    if (event is NightScoreboard) {
      final next = event.round + 1;
      ref.read(nightVoteProvider.notifier).openForNext(nextRound: next, lastRound: event.lastRound);
      if (!event.lastRound) ref.read(nightPickProvider.notifier).prepareNext(next);
    }
    // Last, so a listener sees the vote this event opened.
    ref.read(nightFlowEventProvider.notifier).moved();
  }

  controller = played > 0
      ? NightFlowController.resumed(
          rounds: length.rounds,
          playedRounds: played,
          pacing: pacing,
          schedule: schedule,
          onEvent: onEvent,
        )
      : NightFlowController(rounds: length.rounds, pacing: pacing, schedule: schedule, onEvent: onEvent);
  controller.reasonFor = reasonFor;
  // Only a City Rush night has a stop: a Quick night keeps its synchronous move from the scoreboard to the next card.
  Future<void> stop(int round, bool lastRound) =>
      ref.read(cityStopProvider.notifier).run(round, controller, lastRound: lastRound);
  ref.listen(cityNightProvider, (_, night) => controller.stopHook = night == null ? null : stop, fireImmediately: true);
  ref.onDispose(controller.dispose);
  // The roster is read, not watched: a phone joining or leaving must not build the night again.
  controller.rosterChanged(ref.read(gamePlayersProvider));
  ref.listen(gamePlayersProvider, (_, players) => controller.rosterChanged(players));
  return controller;
});
