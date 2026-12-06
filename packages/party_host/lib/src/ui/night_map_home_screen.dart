import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../night/city_stop_provider.dart';
import '../night/night_final.dart';
import '../night/night_flow_provider.dart';
import '../night/party_night.dart';
import '../text/night_text.dart';
import 'city_stop_panel.dart';
import 'host_frame_screen.dart';
import 'lobby_music.dart';
import 'map_home_stage.dart';
import 'night_between_games.dart';
import 'night_vote_strip.dart';

/// A City Rush night's screen between games and at its stops (map-home B4): the map fills the frame, with the players'
/// lines on it, instead of the points scoreboard. While a stop runs, [CityStopPanel] drives it and draws the same stage
/// with the stop's timer; between games the stage shows the standing and the way on; after the last stop the final map
/// crowns the champions.
///
/// The scoreboard screen hands a City Rush night to this one as a child widget (never a pushed route). The vote, the
/// auto-start, the celebration, Back and Escape and the last round's beat come from [NightBetweenGames].
class NightMapHomeScreen extends ConsumerStatefulWidget {
  /// Creates the screen.
  const NightMapHomeScreen({super.key});

  @override
  ConsumerState<NightMapHomeScreen> createState() => _NightMapHomeScreenState();
}

class _NightMapHomeScreenState extends ConsumerState<NightMapHomeScreen> with NightBetweenGames<NightMapHomeScreen> {
  @override
  Widget build(BuildContext context) {
    final night = ref.watch(partyNightProvider);
    final isFinal = ref.watch(nightFinalProvider);
    final isStopping = ref.watch(cityStopProvider) != null;
    ref.listen(nightFinalProvider, (_, isFinal) {
      if (isFinal) celebrate();
    });
    final beat = isStopping ? null : ref.watch(nightFlowControllerProvider);
    final over = night?.isOver ?? false;
    final frame = HostFrameScreen(
      title: NightText.partyNight,
      isFullBleed: true,
      body: LobbyHold(
        child: PopScope(
          // Back asks first: only its Yes clears the night.
          canPop: false,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop) unawaited(askToEnd(context));
          },
          child: KeyedSubtree(
            key: const Key('nightMapHome'),
            child: night == null
                ? const SizedBox.shrink()
                : isStopping
                ? const CityStopPanel()
                : MapHomeStage(
                    // The night over but not final (its last stop still to run) has no way on: Back to games would skip it.
                    footer: over && !isFinal ? const [] : (over ? [backToGames()] : nextFooter(night.round + 1)),
                    vote: const NightVoteStrip(),
                  ),
          ),
        ),
      ),
    );
    final escapable = escapeBinding(context, frame, beat?.lastRoundBeat);
    return beat == null ? escapable : withBeat(escapable, beat);
  }
}
