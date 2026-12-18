import 'dart:async';

import 'package:connection/connection.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:party_host/party_host.dart' as party;

import '../controls_settings.dart';
import '../gyro.dart';
import '../home/launch_route.dart';
import '../home/launch_title.dart';
import '../host/hosting.dart';
import '../layout.dart';
import '../layout_corner.dart';
import '../phone_metrics.dart';
import '../providers.dart';
import 'abandoned_notice.dart';
import 'controls_layer.dart';
import 'floating_corner.dart';
import 'joined_view.dart';
import 'link_banner.dart';
import 'opening_overlay.dart';
import 'rating_prompt.dart';
import 'result_card.dart';
import 'round_strip.dart';
import 'taken_notice.dart';
import 'waiting_card.dart';

part 'controller_parts.dart';

/// The controller itself: D-pad (or, in gyro mode, the tilt view) on the
/// left, Start/Select in the middle, face buttons on the right, and two
/// floating buttons in the top right corner (Pause over a game, and the three
/// dots, which open the one menu: connection, mode, Settings, Diagnostics).
///
/// With a [background] it is the game behind the controls instead (m12 §2.7):
/// the app is hosting, and the same pad plays that game. Without one the
/// background is the game a host shows this phone ([JoinedView]).
class ControllerScreen extends ConsumerStatefulWidget {
  const ControllerScreen({super.key, this.background, this.controls = true});

  /// Drawn behind the controls: the game, when this phone is hosting.
  final Widget? background;

  /// False for "Show on this device" (C34): the game alone, no pad.
  final bool controls;

  @override
  ConsumerState<ControllerScreen> createState() => _ControllerScreenState();
}

class _ControllerScreenState extends ConsumerState<ControllerScreen> with WidgetsBindingObserver {
  /// A background means this app is hosting (m12 §2.7).
  bool get _hosting => widget.background != null;

  /// The round's phase, while this phone hosts (m12-host-touch): the pad is
  /// not built while it is [party.RoundPhase.none].
  party.RoundPhaseSignal? _phase;
  VoidCallback? _phaseChanged;

  /// The launch's title beat, while one runs (null for a host, and when the minimum is zero).
  LaunchBeat? _beat;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final hosting = _hosting;
    // A launch of a phone that does not host puts the title over the pad until the route is chosen (startseq).
    final minimum = ref.read(launchTitleMinimum);
    if (!hosting && minimum > Duration.zero) _beat = LaunchBeat(minimum);
    if (hosting) {
      // A plain notifier in a provider, so it is read here and dropped in
      // dispose, as the host away signal is (m12 §2.10).
      final phase = ref.read(party.roundPhaseProvider);
      _phase = phase;
      _phaseChanged = _notePhase;
      phase.addListener(_notePhase);
    }
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      // The mode used last (saved).
      unawaited(ref.read(gyroProvider.notifier).restoreMode());
      // The battery and CPU readout is the controller's; a host has its own.
      if (!hosting) ref.read(sessionMonitorProvider).start();
      // Back to the last TV if it is found live, otherwise Home. A hosting
      // phone has no TV to find: its own player is already connecting.
      if (!hosting) await routeLaunch(context, ref, beat: _beat);
    });
  }

  @override
  void dispose() {
    _beat?.dispose();
    WidgetsBinding.instance.removeObserver(this);
    final changed = _phaseChanged;
    if (changed != null) _phase?.removeListener(changed);
    super.dispose();
  }

  /// The round started, stopped or started again (m12-host-touch rules 1, 2):
  /// the pad is built only while a round runs, so a finger held on it never
  /// sends its release. The pad lets go of every button instead; gyro mode
  /// follows the pad by itself ([padOnScreenProvider], m12 fix-f2). A frame
  /// later: the results can end the round while they build, and a pad's state
  /// changed then would rebuild it there.
  void _notePhase() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (_phase?.value == party.RoundPhase.none) ref.read(padProvider.notifier).releaseAll();
    });
  }

  /// Whether the app is in a stretch away from the front, and whether that stretch began behind the Godot map home. The
  /// app reports hidden then, but this phone still hosts and no pad is up: nothing is paused, and nothing resumed.
  bool _awayStretch = false;
  bool _awayBehindGodot = false;

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      final behindGodot = _awayBehindGodot;
      _awayStretch = false;
      _awayBehindGodot = false;
      if (behindGodot) return;
    } else {
      if (!_awayStretch) {
        _awayStretch = true;
        _awayBehindGodot = ref.read(party.hostGodotInFrontProvider)();
      }
      if (_awayBehindGodot) return;
    }
    // Both screens hear this: the host route's and the controller's still
    // below it, which must not search for a TV either (m12 §2.7).
    final hosting = _hosting || (ref.read(hostingProvider)?.live ?? false);
    if (state == AppLifecycleState.resumed) {
      // A fresh search after returning to the app. This also picks up TVs
      // once the user allows local network access in the iOS prompt.
      if (!hosting) unawaited(ref.read(discoveryProvider).restart());
      // After the phone slept or the app was in the background, the TV has
      // usually dropped the connection: reconnect now, not after the
      // heartbeat times out. In host mode this resumes the own player.
      ref.read(clientProvider).resume();
      unawaited(ref.read(gyroProvider.notifier).resume());
      ref.read(hapticsPlayerProvider).paused = false;
    } else {
      // Leaving the app (or a system sheet on top) must not leave input held.
      ref.read(gyroProvider.notifier).pause();
      ref.read(hapticsPlayerProvider).paused = true;
      ref.read(padProvider.notifier).releaseAll();
    }
  }

  /// The TV's side while this phone is not hosting (m12 §5): a fresh search
  /// after a long reconnect, the TV's new address, and its rating prompt.
  void _followTheTv(BuildContext context) {
    // A first connection that ends unconnected goes back to Home (Q7).
    returnHomeOnFailedConnect(context, ref);
    // While reconnecting for a while, look for the TV again now and then: it
    // may have restarted on another port, or the network may have changed.
    ref.listen(clientStateProvider, (_, next) {
      if (next.status == ClientStatus.reconnecting && next.attempt > 0 && next.attempt % 4 == 0) {
        unawaited(ref.read(discoveryProvider).restart());
      }
    });
    // If the TV shows up at a new address (new DHCP lease), reconnect there.
    ref.listen(discoveryStateProvider, (_, next) {
      final client = ref.read(clientProvider);
      for (final host in next.hosts) {
        client.updateAddress(host.address);
      }
    });
    // "How did the controls feel?" after a game, when the TV asks. Not while
    // hosting: it would be a dialog over this phone's own game (m12 §2.7),
    // and the own player's prompt reaches this screen below the host route
    // through the same client (s5c).
    ref.listen(ratingPromptProvider, (prev, next) {
      final hosting = _hosting || (ref.read(hostingProvider)?.live ?? false);
      if (next != null && prev == null && !hosting) unawaited(showRatingPrompt(context));
    });
  }

  /// The game's side of the screen (P5): the controls it allows and hides,
  /// the mode to go back to after it, and its rating ask.
  void _followTheGame(BuildContext context) {
    // The game's controls (P5): its allowed modes, and nothing left held on
    // a button it hides. After the game, back to the player's own mode.
    ref.listen(gameLayoutProvider, (prev, next) {
      final gyro = ref.read(gyroProvider.notifier);
      if (next.modes.isEmpty && (prev?.modes.isNotEmpty ?? false)) {
        unawaited(gyro.backToSavedMode());
      } else {
        unawaited(gyro.applyGameModes(next));
      }
      if (ref.read(padProvider).buttons.any(next.hidden.contains)) ref.read(padProvider.notifier).releaseAll();
    });
  }

  @override
  Widget build(BuildContext context) {
    // Host mode: the app's host, for this screen and the one still below the
    // host route (m12 §2.7).
    final hosting = _hosting || (ref.watch(hostingProvider)?.live ?? false);
    // Play haptic events from the TV in every mode (listening keeps it alive
    // without rebuilding the screen on each event).
    ref.listen(tvHapticsProvider, (_, _) {});
    ref.listen(outagesProvider, (_, _) {});
    // A host has nothing to find, so no search and nothing to rate.
    if (!hosting) _followTheTv(context);
    final mode = ref.watch(gyroProvider.select((g) => g.mode));
    // The result card covers the pad (M14 design section 9): the pad is not
    // drawn or touched while it shows.
    final resultShown = ref.watch(viewResultProvider) != null || ref.watch(choicesProvider.select((c) => c != null));
    // Re-laid out when the button size or fixed/floating changes, so the
    // metrics' touch areas follow.
    ref.watch(stickSettingsProvider);
    // The metrics record while a TV is connected (M9), and over a game only
    // when this phone's pad plays it (C34).
    if (widget.controls) ref.watch(phoneMetricsProvider);
    _followTheGame(context);

    // Only the pad and the joined view stand on a still sky (design section 6,
    // M13 9 review): a drifting background under a thumb only costs the phone
    // its battery, while the Connect screen, the host's picker, join screens
    // and stats are menus and drift as the TV's do.
    final onMap = ref.watch(party.mapScreenProvider);
    final screen = SafeArea(
      child: LayoutBuilder(builder: (context, window) => _body(window, mode, resultShown, onMap)),
    );
    final beat = _beat;
    // The title covers the whole screen, the safe area too, as the native splash does.
    return Scaffold(
      body: beat == null
          ? screen
          : Stack(
              fit: StackFit.expand,
              children: [
                screen,
                LaunchTitleLayer(beat: beat),
              ],
            ),
    );
  }

  /// The pad, not drawn or touched while the result card covers it (B-043).
  Widget _pad(PadMode mode, Size body, bool resultShown) => Offstage(
    offstage: resultShown,
    child: _Controls(mode: mode, body: body, hosting: _hosting, controls: widget.controls),
  );

  /// The screen's contents in the pad's window: the game behind the controls,
  /// with the waiting cards over them and the floating corner on top.
  Widget _body(BoxConstraints window, PadMode mode, bool resultShown, bool onMap) {
    // Too small for the controls (a phone in split screen, a small window on a
    // tablet): only the message (v2 C32). The floor is the window's, as it was
    // with the bar: 302 tall, or 250 on a map screen, which never had a bar.
    if (window.maxWidth < minWindowWidth || window.maxHeight < (onMap ? minBodyHeight : minWindowHeightPx)) {
      // The corner stays over the message, so the menu can still be reached.
      return const Stack(
        children: [
          Positioned.fill(child: TooSmallView()),
          Positioned.fill(child: FloatingCorner(tooSmall: true)),
        ],
      );
    }
    return Stack(
      children: [
        // The game fills the whole safe area (m12 §5, phone layout §0.7).
        Positioned.fill(child: widget.background ?? const party.ToyStillSky(child: JoinedView())),
        Positioned.fill(child: _pad(mode, window.biggest, resultShown)),
        // The round's number and clock (M16 item 1): at the left edge, ending 8 px before the status pill, clear of the
        // game's own HUD below it, and holding its touches. While the link is down the link banner takes its slot.
        const Positioned.fill(child: LinkBannerSlot()),
        // The host was away too long (m12 §0.5): said over the controls for a
        // moment, which stay usable under it.
        const Positioned.fill(child: AbandonedNotice()),
        // The host is away or the link dropped (m12-joined-view §0.3): the
        // card sits over the game and the controls.
        const Positioned.fill(child: _WaitingOverlay()),
        // The host gave this phone another colour than it picked (M14 design
        // section 9, mock-up 18): said on a band under the round strip's line,
        // which takes no touch of its own.
        const Positioned.fill(
          child: IgnorePointer(
            child: Align(
              alignment: Alignment.topCenter,
              child: Padding(
                padding: EdgeInsets.only(top: cornerTopPx + roundStripHeightPx + party.ToySizes.space8),
                child: TakenNotice(),
              ),
            ),
          ),
        ),
        // This phone's own result of the round it just drew (M14 design
        // section 9): the card over the last frame, and over the pad with it.
        const Positioned.fill(child: _ResultOverlay()),
        // The host's opening and choice round (opening1b, M17 phone1b), over the pad: the opening and the plain list
        // keep out of the corner; the map shop covers it and has its own rail.
        const Positioned.fill(child: JoinedOverlays()),
        // Pause and the three dots, over everything but a result card and a map screen (topbar1).
        const Positioned.fill(child: FloatingCorner()),
      ],
    );
  }
}
