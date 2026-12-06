import 'dart:async';
import 'dart:math' as math;

import 'package:connection/connection.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:test_game/test_game.dart' show roboNumberFor, roboPlayerId;
import 'package:toy_look/toy_look.dart';

import '../night/city_night_provider.dart';
import '../night/night_final.dart';
import '../night/night_state.dart';
import '../night/party_night.dart';
import '../providers.dart';
import '../text/arena_text.dart';
import '../text/night_text.dart';
import 'host_frame_screen.dart';
import 'lobby_music.dart';
import 'map_screen_provider.dart';
import 'night_between_games.dart';
import 'night_map_home_screen.dart';
import 'night_vote_strip.dart';
import 'night_widgets.dart';
import 'round_segment.dart';
import 'score_row.dart';

part 'night_scoreboard_widgets.dart';

/// The scoreboard between a night's rounds, and its final scores (design
/// section 4, mock-up frames 4, 5 and 7): the players in total order with the
/// round's points beside their totals, the banner before the last round and the
/// buttons that pick the next one; after the last round the winner wears a
/// crown, the celebration plays over confetti, and the night's only button goes
/// back to the games.
///
/// The screen is a [HostFrameScreen] (DESIGN section 1, rule 5): the title, the
/// round chip and the double-points banner in the 64 px header, one
/// [ScoreRow] per player in the body, and the way on in the 84 px footer —
/// [NightFooterButtons] between rounds, "Back to games" on the final scores.
///
/// While a City Rush stop runs, it replaces the body and the footer, so no round can start from here.
///
/// It is opened by the results' Next, which records the round first. Back here
/// asks "End the party night?" before anything is thrown away (design section
/// 4), so a stray B on a phone cannot end a night by mistake.
class NightScoreboardScreen extends ConsumerStatefulWidget {
  const NightScoreboardScreen({super.key});

  @override
  ConsumerState<NightScoreboardScreen> createState() => _NightScoreboardScreenState();
}

class _NightScoreboardScreenState extends ConsumerState<NightScoreboardScreen>
    with NightBetweenGames<NightScoreboardScreen> {
  // A City Rush night's screen is the map home inside this one, which hooks the flow, votes and celebrates.
  @override
  bool get ownsNight => ref.read(cityNightProvider) == null;

  @override
  Widget build(BuildContext context) {
    ref.listen(nightFinalProvider, (_, isFinal) {
      if (isFinal) celebrate();
    });
    if (ref.watch(cityNightProvider) != null) return const NightMapHomeScreen();
    final night = ref.watch(partyNightProvider);
    final over = night?.isOver ?? false;
    final isFinal = ref.watch(nightFinalProvider);
    final outcome = night == null || !isFinal ? null : finalOutcome(night, null, ref.watch(gamePlayersProvider));
    final champions = outcome?.champions ?? const <String>{};
    final reason = outcome?.reason;
    final frame = HostFrameScreen(
      title: NightText.partyNight,
      trailing: night == null ? null : _ScoreChip(night: night, isFinal: isFinal),
      isFullBleed: ref.watch(mapScreenProvider),
      body: LobbyHold(
        child: PopScope(
          // Back asks first: only its Yes clears the night.
          canPop: false,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop) unawaited(askToEnd(context));
          },
          child: _stage(night, champions: champions, isFinal: isFinal, reason: reason),
        ),
      ),
      footer: night == null || (over && !isFinal)
          ? const []
          : over
          ? [backToGames()]
          : nextFooter(night.round + 1),
    );
    return escapeBinding(context, frame, null);
  }

  /// What the frame's body shows: nothing for a night that is ending, else the scores.
  Widget _stage(NightState? night, {required Set<String> champions, required bool isFinal, required String? reason}) {
    if (night == null) return const SizedBox.shrink();
    return Column(
      children: [
        Expanded(
          child: _Scoreboard(
            night: night,
            players: ref.watch(gamePlayersProvider),
            champions: champions,
            isFinal: isFinal,
            championReason: reason,
          ),
        ),
        const NightVoteStrip(),
      ],
    );
  }
}
