import 'dart:async';
import 'dart:math' as math;

import 'package:connection/connection.dart';
import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:game_assets/asset_manifest.dart';
import 'package:test_game/test_game.dart' show roboNumberFor, roboPlayerId;
import 'package:toy_look/toy_look.dart';

import '../night/city_night_provider.dart';
import '../night/city_stop_provider.dart';
import '../night/night_captions.dart';
import '../night/night_final.dart';
import '../night/night_flow_controller.dart';
import '../night/night_flow_provider.dart';
import '../night/night_pick_provider.dart';
import '../night/night_settings.dart';
import '../night/night_state.dart';
import '../night/night_variant.dart';
import '../night/night_vote.dart';
import '../night/party_night.dart';
import '../providers.dart';
import '../text/arena_text.dart';
import '../text/night_setup_text.dart';
import '../text/night_text.dart';
import 'city_stop_panel.dart';
import 'game_screen.dart';
import 'games_screen.dart';
import 'host_button.dart';
import 'host_frame_screen.dart';
import 'last_round_beat.dart';
import 'leave_round.dart';
import 'lobby_music.dart';
import 'night_footer_buttons.dart';
import 'night_next_footer.dart';
import 'night_pick_open.dart';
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

class _NightScoreboardScreenState extends ConsumerState<NightScoreboardScreen> implements NightRoundHooks {
  /// Whether the final scores' celebration has played: once a screen, not on
  /// every rebuild.
  bool _celebrated = false;

  /// The controller this screen hooked itself to, so leaving clears that one only.
  NightFlowController? _controller;

  @override
  void initState() {
    super.initState();
    // The reveal hands over with the night already over.
    if (ref.read(nightFinalProvider)) _celebrate();
    // While this screen shows, the controller starts the next round through it (plan n1i).
    _controller = ref.read(nightFlowControllerProvider);
    _controller?.hooks = this;
    WidgetsBinding.instance.addPostFrameCallback((_) => _startVote());
  }

  /// With the vote as picker, the phones vote for the next round's game while this scoreboard shows. Not after the last
  /// round, and not with another picker.
  void _startVote() {
    if (!mounted) return;
    final night = ref.read(partyNightProvider);
    final votes = ref.read(nightVoteProvider.notifier);
    // A settled vote of the round before must not stay on a scoreboard that starts none.
    if (night == null || night.isOver || ref.read(nightSettingsProvider).picker != NightPicker.vote) {
      votes.cancel();
      return;
    }
    unawaited(votes.run(night.round + 1));
  }

  @override
  void dispose() {
    if (identical(_controller?.hooks, this)) _controller?.hooks = null;
    super.dispose();
  }

  /// The controller's timer reached the next round: the variant the night chose opens its game, and the controller
  /// starts the round. False, with nothing opened, when no variant is chosen, this screen has gone, or a dialog is on
  /// top of it.
  @override
  bool startRound(int round, bool lastRound) {
    ref.read(nightPickProvider.notifier).pickFor(round);
    final pick = ref.read(nightNextVariantProvider);
    if (pick == null || pick.round != round || !mounted || !(ModalRoute.of(context)?.isCurrent ?? false)) {
      return false;
    }
    return openNightPick(context, ref, pick) != null;
  }

  /// A replay is not in this batch: a skip or a reroll gets its own screen later (plan n1g). A skipped or rerolled game
  /// is meant to give nobody points, which holds only once this method closes the old game's screen before it records
  /// a result; until then no screen calls skip or reroll.
  @override
  void replaceRound(int round, {required bool sameGame}) {}

  /// The night is won: the celebration plays (design section 6, frame 7).
  void _celebrate() {
    if (_celebrated) return;
    _celebrated = true;
    ref.read(soundPlayerProvider).play(SoundKey.celebration.eventName);
  }

  @override
  Widget build(BuildContext context) {
    final night = ref.watch(partyNightProvider);
    final over = night?.isOver ?? false;
    final isFinal = ref.watch(nightFinalProvider);
    final champions = night == null || !isFinal
        ? const <String>{}
        : finalChampions(night, ref.watch(cityNightProvider), ref.watch(gamePlayersProvider));
    final reason = night == null || !isFinal ? null : finalChampionReason(night, ref.watch(cityNightProvider));
    final isStopping = ref.watch(cityStopProvider) != null;
    ref.listen(nightFinalProvider, (_, isFinal) {
      if (isFinal) _celebrate();
    });
    final beat = ref.watch(cityNightProvider) != null && !isStopping ? ref.watch(nightFlowControllerProvider) : null;
    final frame = HostFrameScreen(
      title: NightText.partyNight,
      trailing: night == null ? null : _ScoreChip(night: night, isFinal: isFinal),
      body: LobbyHold(
        child: PopScope(
          // Back asks first: only its Yes clears the night.
          canPop: false,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop) unawaited(_askToEnd(context));
          },
          // A night that is ending draws nothing for the frame before the
          // picker is back.
          child: _stage(night, isStopping: isStopping, champions: champions, isFinal: isFinal, reason: reason),
        ),
      ),
      // A City Rush night over but not final (its last stop still to run) has no footer: Back to games would skip the stop.
      footer: night == null || isStopping || (over && !isFinal)
          ? const []
          : over
          ? [_backToGames()]
          : _nextFooter(night.round + 1),
    );
    final escapable = _escapeBinding(context, frame, beat?.lastRoundBeat);
    return beat == null ? escapable : _withBeat(escapable, beat);
  }

  /// Escape asks to end the night, as Back does, except while the last round's beat is up: the beat covers the frame,
  /// so a stray Escape must not open the dialog under it (SPEC S5). Follows the beat live.
  Widget _escapeBinding(BuildContext context, Widget frame, ValueListenable<int?>? beat) {
    Widget bound({required bool beatUp}) => CallbackShortcuts(
      bindings: beatUp
          ? const <ShortcutActivator, VoidCallback>{}
          : {const SingleActivator(LogicalKeyboardKey.escape): () => Navigator.of(context).maybePop()},
      child: frame,
    );
    if (beat == null) return bound(beatUp: false);
    return ValueListenableBuilder<int?>(
      valueListenable: beat,
      builder: (_, round, _) => bound(beatUp: round != null),
    );
  }

  /// What the frame's body shows: nothing for a night that is ending, the stop panel while a stop runs, else the scores.
  Widget _stage(
    NightState? night, {
    required bool isStopping,
    required Set<String> champions,
    required bool isFinal,
    required String? reason,
  }) {
    if (night == null) return const SizedBox.shrink();
    if (isStopping) return const CityStopPanel();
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

  /// The beat covers the whole frame while the last how-to card waits, so no old button works under it.
  Widget _withBeat(Widget frame, NightFlowController beat) => Stack(
    children: [
      Positioned.fill(child: frame),
      Positioned.fill(
        child: ValueListenableBuilder<int?>(
          valueListenable: beat.lastRoundBeat,
          builder: (_, round, _) => round == null ? const SizedBox.shrink() : LastRoundBeat(rounds: round),
        ),
      ),
    ],
  );

  /// The footer between rounds: the night picks the next game (director, shuffle, playlist or vote): its name, why,
  /// and "Start now"; otherwise the host picks with the two game buttons.
  List<Widget> _nextFooter(int next) {
    final picker = ref.watch(nightSettingsProvider.select((s) => s.picker));
    final isPicked = picker != NightPicker.host && picker != NightPicker.rotating;
    if (!isPicked) return [_nextRound()];
    final pick = ref.watch(nightPickProvider);
    if (picker != NightPicker.vote && pick?.round != next) {
      // The pick for a round stays the same once made, so making it now is what the how-to card would show.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) ref.read(nightPickProvider.notifier).pickFor(next);
      });
    }
    final shown = pick?.round == next ? pick : null;
    final why = shown?.reason;
    return [
      if (shown != null)
        NightNextText(
          text: NightText.nextGame(
            NightSetupText.gameName(shown.variant.game),
            why == null ? null : directorReasonPhrase(why),
          ),
        ),
      NightStartNowButton(onPressed: () => _startPicked(next)),
    ];
  }

  /// "Start now": the controller starts the round, then the picked game opens as the auto-start would open it.
  void _startPicked(int next) {
    ref.read(nightFlowControllerProvider)?.startNow();
    final pick = ref.read(nightPickProvider.notifier).pickFor(next);
    if (pick != null) unawaited(openNightPick(context, ref, pick) ?? Future<void>.value());
  }

  /// The night's way on between rounds (design section 4): the same pair the
  /// start card offers, so the two screens cannot drift apart.
  Widget _nextRound() => NightFooterButtons(
    autofocus: true,
    onShapeRace: () => _startRound(const ShapeRaceScreen()),
    onBumperRound: nightBumperRoundReady ? () => _startRound(const GameScreen()) : null,
  );

  /// The footer's pick starts the round in the controller, then opens its game as it always did.
  void _startRound(Widget screen) {
    ref.read(nightFlowControllerProvider)?.startNow();
    _open(screen);
  }

  /// The final scores' one button: the night is over, so it ends without
  /// asking (the scoreboard is the only way on) and the picker is back.
  Widget _backToGames() => HostButton(
    key: const Key('nightBackToGames'),
    label: NightText.backToGames,
    icon: Icons.arrow_back,
    autofocus: true,
    onPressed: () {
      ref.read(partyNightProvider.notifier).end();
      leaveForGamePicker(context);
    },
  );

  void _open(Widget screen) => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => screen));

  /// "End the party night?" (design section 4): Yes clears the night and goes
  /// back to the games, No — or a tap outside — leaves it running.
  Future<void> _askToEnd(BuildContext context) async {
    final end = await showDialog<bool>(context: context, builder: (_) => const NightLeaveDialog());
    if (end != true || !context.mounted) return;
    ref.read(partyNightProvider.notifier).end();
    leaveForGamePicker(context);
  }
}
