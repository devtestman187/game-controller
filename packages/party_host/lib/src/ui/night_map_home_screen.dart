import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../city/art/city_grid.dart';
import '../look_providers.dart' show toyTvProvider;
import '../night/city_stop_provider.dart';
import '../night/night_final.dart';
import '../night/night_flow_controller.dart';
import '../night/night_flow_provider.dart';
import '../night/night_settings.dart';
import '../night/night_state.dart';
import '../night/party_night.dart';
import '../text/night_text.dart';
import 'city_stop_panel.dart';
import 'host_frame_screen.dart';
import 'host_home_rail.dart';
import 'host_map_home.dart';
import 'lobby_music.dart';
import 'map_home_stage.dart';
import 'map_home_way_on.dart';
import 'night_between_games.dart';

/// A City Rush night's screen between games and at its stops (map-home B4): the map fills the frame, with the players'
/// lines on it, instead of the points scoreboard. While a stop runs, [CityStopPanel] drives it and draws the same stage
/// with the stop's timer; between games the stage shows the standing and, once the stop has ended, the way on (B5); after
/// the last stop the final map crowns the champions.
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
  void initState() {
    super.initState();
    HardwareKeyboard.instance.addHandler(_onKey);
  }

  @override
  void dispose() {
    HardwareKeyboard.instance.removeHandler(_onKey);
    super.dispose();
  }

  /// Escape asks to end the night, as Back does (SPEC S5), whatever holds the focus: the map home has no control of its
  /// own at a stop, and the Start game button that had the focus leaves with the how-to card. Not while the last round's
  /// beat covers the frame, and not while another route (the end-night dialog, a game) is on top.
  bool _onKey(KeyEvent event) {
    if (event is! KeyDownEvent || event.logicalKey != LogicalKeyboardKey.escape || !mounted) return false;
    if (!(ModalRoute.of(context)?.isCurrent ?? false)) return false;
    if (_beatShows(ref.read(nightFlowControllerProvider))) return false;
    unawaited(Navigator.of(context).maybePop());
    return true;
  }

  /// Whether the last round's beat covers the frame: only where the night picks the game. Where the host picks, the two
  /// game buttons are the way on at the last how-to card, and the card never starts by itself, so a beat that absorbs
  /// taps would leave the host with no way to play the last game.
  bool _beatShows(NightFlowController? flow) {
    final picker = ref.read(nightSettingsProvider).picker;
    return flow?.lastRoundBeat.value != null && picker != NightPicker.host && picker != NightPicker.rotating;
  }

  @override
  Widget build(BuildContext context) {
    final night = ref.watch(partyNightProvider);
    final isFinal = ref.watch(nightFinalProvider);
    final isStopping = ref.watch(cityStopProvider) != null;
    ref.listen(nightFinalProvider, (_, isFinal) {
      if (isFinal) celebrate();
    });
    final beat = isStopping ? null : ref.watch(nightFlowControllerProvider);
    // The host phone has the map screen of the stop between games too (P3); a TV look keeps the stage.
    final isPhone = !ref.watch(toyTvProvider);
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
                : isPhone
                ? HostMapHome(wayOn: _railWayOn(night, isFinal, beat))
                : MapHomeStage(hasVote: !isFinal, wayOn: _wayOn(night, isFinal, beat)),
          ),
        ),
      ),
    );
    return beat == null || !nightPicksNext ? frame : withBeat(frame, beat);
  }

  /// The way on in the host phone's rail (P3, P3b), or null for none: the same cases as [_wayOn], waiting for the same
  /// how-to card.
  Widget? _railWayOn(NightState night, bool isFinal, NightFlowController? flow) {
    if (night.isOver) return isFinal ? HostHomeBack(onTap: leaveToGames) : null;
    final next = night.round + 1;
    if (!nightPicksNext) {
      return MapHomeAtHowTo(
        flow: flow,
        builder: (_) => HostHomeGames(round: next, onShapeRace: startShapeRace, onBumperRound: startBumper),
      );
    }
    final line = nextGameLine(next);
    return MapHomeAtHowTo(
      flow: flow,
      builder: (_) =>
          HostHomeNext(round: next, nextText: line, wait: mapHomeWaitOf(flow), onStart: () => startPicked(next)),
    );
  }

  /// The way on between games, or null for none. The night over but not final (its last stop still to run) has no way on:
  /// Back to games would skip it. Before the stop has ended there is none either: the next game's button, its wait bar
  /// and the host's two game buttons all wait for the how-to card.
  Widget Function(CityStage, double)? _wayOn(NightState night, bool isFinal, NightFlowController? flow) {
    if (night.isOver) {
      return isFinal ? (stage, _) => MapHomeWayOnSlot(stage: stage, child: backToGames()) : null;
    }
    final next = night.round + 1;
    if (!nightPicksNext) {
      return (stage, _) => MapHomeAtHowTo(
        flow: flow,
        builder: (_) => MapHomeWayOnSlot(stage: stage, child: gameButtons()),
      );
    }
    final line = nextGameLine(next);
    return (stage, pixelRatio) => MapHomeAtHowTo(
      flow: flow,
      builder: (_) => MapHomeWayOn(
        stage: stage,
        pixelRatio: pixelRatio,
        wait: mapHomeWaitOf(flow),
        round: next,
        nextText: line,
        onStart: () => startPicked(next),
      ),
    );
  }
}
