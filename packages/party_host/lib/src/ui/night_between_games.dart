import 'dart:async';

import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:game_assets/asset_manifest.dart';

import '../night/night_captions.dart';
import '../night/night_final.dart';
import '../night/night_flow_controller.dart';
import '../night/night_flow_provider.dart';
import '../night/night_pick_provider.dart';
import '../night/night_settings.dart';
import '../night/night_variant.dart';
import '../night/night_vote.dart';
import '../night/party_night.dart';
import '../night/variant.dart';
import '../providers.dart';
import '../text/night_setup_text.dart';
import '../text/night_text.dart';
import 'controller_menus.dart' show HostOnly;
import 'games_screen.dart';
import 'host_button.dart';
import 'last_round_beat.dart';
import 'leave_round.dart';
import 'night_end_ask.dart';
import 'night_footer_buttons.dart';
import 'night_game_settings_screen.dart';
import 'night_next_footer.dart';
import 'night_pick_open.dart';
import 'variant_round.dart';

/// Whether a night with [picker] picks the next game itself (director, shuffle, playlist or vote) rather than the host:
/// the map home's Start game button exists only then. The Godot map home asks the same.
bool nightPicksNextFor(NightPicker picker) => picker != NightPicker.host && picker != NightPicker.rotating;

/// What a screen shown between a night's games does the same way, whatever it draws (map-home B2): it hooks itself to
/// the night's flow so the controller starts the next round through it, opens the vote of the next game, plays the
/// celebration once when the night is won, asks before the night ends (Back and Escape), and covers its frame with
/// the last round's beat. The scoreboard screen uses it; the map home screen of Part B uses it too.
mixin NightBetweenGames<T extends ConsumerStatefulWidget> on ConsumerState<T> implements NightRoundHooks {
  /// Whether the final scores' celebration has played: once a screen, not on every rebuild.
  bool _celebrated = false;

  /// The controller this screen hooked itself to, so leaving clears that one only.
  NightFlowController? _controller;

  /// Whether this screen runs the night's between-games behavior. The scoreboard screen hands a City Rush night to the
  /// map home screen inside it, which is the one that hooks the flow, votes and celebrates; it answers false then.
  bool get ownsNight => true;

  @override
  void initState() {
    super.initState();
    if (!ownsNight) return;
    // The reveal hands over with the night already over.
    if (ref.read(nightFinalProvider)) celebrate();
    // While this screen shows, the controller starts the next round through it (plan n1i).
    _controller = ref.read(nightFlowControllerProvider);
    _controller?.hooks = this;
    WidgetsBinding.instance.addPostFrameCallback((_) => _startVote());
  }

  @override
  void dispose() {
    if (identical(_controller?.hooks, this)) _controller?.hooks = null;
    super.dispose();
  }

  /// A catch-up only. The night's flow opens the vote of the next game as its scoreboard begins, with no frame (see
  /// nightFlowControllerProvider); this runs the same idempotent step for a scoreboard reached some other way (a
  /// resumed night, a return from the games), where no scoreboard event came.
  void _startVote() {
    if (!mounted) return;
    final night = ref.read(partyNightProvider);
    final votes = ref.read(nightVoteProvider.notifier);
    if (night == null) {
      votes.cancel();
      return;
    }
    votes.openForNext(nextRound: night.round + 1, lastRound: night.isOver);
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

  /// "Start now": the controller starts the round, then the picked game opens as the auto-start would open it.
  void startPicked(int next) {
    ref.read(nightFlowControllerProvider)?.startNow();
    final pick = ref.read(nightPickProvider.notifier).pickFor(next);
    if (pick != null) unawaited(openNightPick(context, ref, pick) ?? Future<void>.value());
  }

  /// The way on to round [next]: the night picks the next game (director, shuffle, playlist or vote):
  /// its name, why, and "Start now"; otherwise the host picks with the two game buttons.
  List<Widget> nextFooter(int next) {
    if (!nightPicksNext) return [settingsButton(), gameButtons()];
    final line = nextGameLine(next);
    return [
      if (line != null) NightNextText(text: line),
      settingsButton(),
      NightStartNowButton(onPressed: () => startPicked(next)),
    ];
  }

  /// The "Settings" button: opens the game settings between two games. It is the host's: a player's pad cannot reach it
  /// ([HostOnly]), the remote, the keyboard and a touch can.
  Widget settingsButton() => HostOnly(
    child: SizedBox(
      width: nightFooterButtonWidthFor(context, NightText.settings),
      child: HostButton(
        key: const Key('nightSettings'),
        label: NightText.settings,
        icon: Icons.settings,
        onPressed: openGameSettings,
      ),
    ),
  );

  /// Opens the game settings screen over this one. When Settings closes, a how-to wait that ran out while it was up
  /// starts its round now, as the timer would have (the round start refuses a route that is not the top one).
  void openGameSettings() {
    unawaited(_showGameSettings());
  }

  Future<void> _showGameSettings() async {
    await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const NightGameSettingsScreen()));
    if (!mounted) return;
    ref.read(nightFlowControllerProvider)?.retryHowTo();
  }

  /// Whether the night picks the next game (director, shuffle, playlist or vote) rather than the host.
  bool get nightPicksNext {
    return nightPicksNextFor(ref.watch(nightSettingsProvider.select((s) => s.picker)));
  }

  /// "Next: game, why" for round [next] once the night has picked its game, else null (a vote not settled yet).
  String? nextGameLine(int next) {
    final pick = ref.watch(nightPickProvider);
    if (pick?.round != next) {
      // The flow makes this pick as the scoreboard begins; this is the catch-up for a scoreboard reached another way.
      // The pick for a round stays the same once made, so making it now is what the how-to card would show.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) ref.read(nightPickProvider.notifier).prepareNext(next);
      });
    }
    final shown = pick?.round == next ? pick : null;
    if (shown == null) return null;
    final why = shown.reason;
    return NightText.nextGame(
      NightSetupText.gameName(shown.variant.game),
      why == null ? null : directorReasonPhrase(why),
    );
  }

  /// The two game buttons of a night where the host picks (Shape Race and the Bumper Round).
  Widget gameButtons() => NightFooterButtons(autofocus: true, onShapeRace: startShapeRace, onBumperRound: startBumper);

  /// The host's pick of Shape Race: starts the round and opens the game.
  void startShapeRace() => _startRound(const ShapeRaceScreen());

  /// The host's pick of the Bumper Round, or null while the Arena cannot host one.
  VoidCallback? get startBumper => nightBumperRoundReady
      ? () => _startRound(openVariantRound(VariantGame.bumperRound, settings: ref.read(nightSettingsProvider)))
      : null;

  /// The footer's pick starts the round in the controller, then opens its game as it always did.
  void _startRound(Widget screen) {
    ref.read(nightFlowControllerProvider)?.startNow();
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => screen));
  }

  /// The final scores' one button: the night is over, so it ends without asking (the scoreboard is the only way on) and
  /// the picker is back.
  Widget backToGames() => HostButton(
    key: const Key('nightBackToGames'),
    label: NightText.backToGames,
    icon: Icons.arrow_back,
    autofocus: true,
    onPressed: leaveToGames,
  );

  /// Ends the finished night and goes back to the games.
  void leaveToGames() {
    ref.read(partyNightProvider.notifier).end();
    leaveForGamePicker(context);
  }

  /// The night is won: the celebration plays (design section 6, frame 7).
  void celebrate() {
    if (_celebrated || !ownsNight) return;
    _celebrated = true;
    ref.read(soundPlayerProvider).play(SoundKey.celebration.eventName);
  }

  /// "End the party night?" (design section 4): Yes clears the night and goes
  /// back to the games, No — or a tap outside — leaves it running.
  /// A how-to wait that ran out under the dialog starts its round once the dialog closes with the night running on.
  Future<void> askToEnd(BuildContext context) async {
    await askToEndNight(context, ref);
    if (!mounted || ref.read(partyNightProvider) == null) return;
    ref.read(nightFlowControllerProvider)?.retryHowTo();
  }

  /// Escape asks to end the night, as Back does, except while the last round's beat is up: the beat covers the frame,
  /// so a stray Escape must not open the dialog under it (SPEC S5). Follows the beat live.
  Widget escapeBinding(BuildContext context, Widget frame, ValueListenable<int?>? beat) {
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

  /// The beat covers the whole frame while the last how-to card waits, so no old button works under it.
  Widget withBeat(Widget frame, NightFlowController beat) => Stack(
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
}
