import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:toy_look/toy_look.dart';

import '../abandon_signal.dart';
import '../city/art/city_token_glide.dart';
import '../city/city_night.dart';
import '../city/city_snapshot.dart';
import '../night/city_night_provider.dart';
import '../night/night_awards.dart';
import '../night/night_flow_provider.dart';
import '../night/night_settings.dart';
import '../night/night_state.dart';
import '../night/night_vote.dart';
import '../night/opening_broadcaster.dart';
import '../night/opening_plan.dart';
import '../night/party_night.dart';
import '../night/variant.dart';
import '../opening_seen_setting.dart';
import '../providers.dart';
import 'night_vote_screen.dart';
import 'opening_screen.dart' show OpeningResult;
import 'opening_stage.dart';
import 'route_handoff.dart';

/// The way into a night shared by the start card and the map lobby: the vote for round 1 if the picker is the vote, the
/// night's start, the opening (City Rush only), and round 1's route with the way back to the screen. A mixin on the
/// screen's state, which names the night's length and awards.
mixin NightStartFlow<T extends ConsumerStatefulWidget> on ConsumerState<T> {
  /// The length the night starts with.
  NightLength get startLength;

  /// The three awards the night plays for.
  List<NightAward> get startAwards;

  /// The tiles the players' tokens stand on before the opening, by player id, when the screen shows them on the map (the
  /// lobby's Plaza spots); the opening glides them to their start roads. Empty for a screen with no map.
  Map<String, CityTokenSpot> get startGlideFrom => const {};

  /// Whether a start is running: set at its entry and cleared when it ends, however it ends.
  bool isStarting = false;

  /// Starts the night and runs [openFirst], which opens its round 1 and returns that route's future, or null when
  /// nothing opens. A host who comes back to this card with no round recorded has left the night unplayed, so it is
  /// dropped and the chips pick again (B-032), unless the host's long absence abandoned the first game (the abandon
  /// signal fired while it ran): then the night stays on this card; a night with a recorded round
  /// keeps its length as it always did (M14 r5 12). A route that replaces itself (the join screen's Start) hands its
  /// successor on, which [followRoute] waits for, so only the last route's pop counts as leaving. With the vote as
  /// picker the phones vote for round 1 first, and a Back there starts no night.
  ///
  /// A City Rush night shows its opening between the night's start and the flow's, so the flow stays at its setup and
  /// no round is on while it plays. [gameOne] names game 1 for the opening, or null when it is not known yet.
  ///
  /// A second press while the first start runs does nothing ([isStarting]); every way out releases it.
  Future<void> startNight(Future<Object?>? Function() openFirst, {VariantGame? Function()? gameOne}) async {
    if (isStarting) return;
    isStarting = true;
    try {
      if (ref.read(nightSettingsProvider).picker == NightPicker.vote) {
        // The vote opens now, with no frame; a vote left from an earlier night is dropped first.
        ref.read(nightVoteProvider.notifier).openFirst();
        final voted = await Navigator.of(context)
            .push<bool>(MaterialPageRoute(builder: (_) => const NightVoteScreen()));
        if (voted != true || !mounted) return;
      }
      final night = ref.read(partyNightProvider.notifier);
      night.start(length: startLength, awards: startAwards);
      ref.read(logProvider).sink('host')(
        'Start the night: roster ${ref.read(gamePlayersProvider).length}, '
        'city created ${ref.read(cityNightProvider) == null ? 'no' : 'yes'}',
      );
      final city = ref.read(cityNightProvider);
      if (city != null) {
        await _showOpening(city, gameOne?.call());
        // A route that went with no pop (a system removal) is a Skip; with this card gone too, nothing continues.
        if (!mounted) {
          night.dropIfUnplayed();
          return;
        }
      }
      ref.read(nightFlowControllerProvider)?.startNow();
      final route = openFirst();
      var abandoned = false;
      void onAbandon() => abandoned = true;
      final signal = ref.read(hostAbandonProvider);
      Object? result;
      try {
        if (route != null) {
          signal.addListener(onAbandon);
          result = await followRoute(route);
        }
      } finally {
        signal.removeListener(onAbandon);
      }
      if (result == null && !abandoned) night.dropIfUnplayed();
    } finally {
      isStarting = false;
    }
  }

  /// Plays the opening for [city] (frozen at the night's start) and waits for it. Only a run to its end marks the
  /// long version seen; a Skip, Back or a null pop does not.
  Future<void> _showOpening(CityNight city, VariantGame? gameOne) async {
    // Read before the first await: the start runs under the root's ToyBoardTime, the coming game's time (game 0).
    final daylight = ToyBoardTime.of(context) == ToyTime.day;
    final seen = ref.read(openingLongSeenProvider.notifier);
    final plan = OpeningPlan.from(
      night: city,
      kids: ref.read(nightSettingsProvider).isKids,
      long: ref.read(openingIsLongProvider),
      gameOne: gameOne,
    );
    final snapshot = citySnapshot(city);
    final phones = OpeningBroadcaster.forHost(
      ref.read(gameHostProvider),
      ref.read(gamePlayersProvider),
      city,
      daylight: daylight,
    )?..start();
    try {
      final result = await Navigator.of(context).push<OpeningResult>(
        MaterialPageRoute(
          builder: (_) => OpeningStage(
            plan: plan,
            snapshot: snapshot,
            glideFrom: startGlideFrom,
            nexts: phones?.nexts ?? const Stream<String>.empty(),
            skips: phones?.skips ?? const Stream<String>.empty(),
          ),
        ),
      );
      if (result == OpeningResult.ranToEnd) seen.set(true);
    } finally {
      phones?.end(); // finish, Skip or an abort: the joined phones are told it is over
    }
  }
}
