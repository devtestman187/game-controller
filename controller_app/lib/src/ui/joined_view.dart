import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:game_kit/game_kit.dart';
import 'package:party_host/party_host.dart' as party;
import 'package:rally_game/rally_game.dart' show RallyHudLook;

import '../gyro.dart';
import '../layout_corner.dart';
import '../providers.dart';
import '../split_halves.dart';
import '../sticks.dart';
import 'lobby_players.dart';
import 'pad_widgets.dart';
import 'pill_obstruction.dart';

/// Where the game [JoinedView] draws must keep clear, in a screen of [box]: the
/// left hand's controls as [mode] draws them, in the screen's px, passed to the
/// game through [FrameView.padRects] (m12-opponent-mirror rule 3, code-health
/// N4).
///
/// The pad's layout is this app's ([padLayout], [stickLayout]) and a game
/// can't import it, so the app says where the controls are. D-pad mode passes
/// the D-pad's four arms — its square's corners are empty, and the game uses
/// them as it does today; stick mode passes the left stick's disc (its zone
/// while a floating stick may be anywhere) and the D-pad's arms; gyro mode
/// draws the tilt view anywhere in its area, so the whole area counts.
List<Rect> leftPadRects(
  Size box, {
  required PadMode mode,
  required double mm,
  StickSettings sticks = const StickSettings(),
  bool split = false,
}) {
  // The pad is laid out in the whole screen, which is the box the game draws in.
  if (box.width <= 0 || box.height <= 0) return const [];
  // [split]: the host phone's race in landscape puts the halves at the two edges, so both are pads.
  final pads = split && mode == PadMode.halves ? halvesSplitPads(box, mm: mm) : null;
  if (pads != null) return [pads.left, pads.right];
  List<Rect> arms(Rect dpad) => [for (final (_, arm) in dpadArms(dpad.width)) arm.shift(dpad.topLeft)];
  switch (mode) {
    case PadMode.dpad:
      return arms(padLayoutClear(box, mm: mm).dpad);
    case PadMode.sticks:
      final layout = stickLayoutClear(box, mm: mm, buttonSize: sticks.buttonSize);
      return [sticks.floating ? layout.leftZone : layout.leftStick, ...arms(layout.dpad)];
    case PadMode.gyro:
    case PadMode.halves:
      return [padLayoutClear(box, mm: mm).leftArea];
  }
}

/// The right hand's controls, in a screen of [box], as [mode] draws them, in the
/// screen's px, passed to the game through [FrameView.hudRects] (B-044). The
/// clock area keeps clear of them, while the board and the mirror do not: they
/// keep to [leftPadRects]. They are the face buttons in every mode, and in
/// stick mode the right stick (its zone while a floating stick may be
/// anywhere), and the floating corner's group (Pause and the dots, topbar1),
/// which the game's HUD keeps out of too. Start is not one of them: it is the
/// corner's Pause, which is in the corner rect. When the game hides every face
/// button ([faceHidden]) the square draws nothing and takes no touches, so it is
/// left out and the game may use the room.
List<Rect> rightPadRects(
  Size box, {
  required PadMode mode,
  required double mm,
  StickSettings sticks = const StickSettings(),
  bool faceHidden = false,
  bool split = false,
}) {
  if (box.width <= 0 || box.height <= 0) return const [];
  final corner = cornerRect(box);
  // A split pad (see [leftPadRects]) draws no face square: the right half is where its square would be.
  if (split && mode == PadMode.halves && halvesSplitPads(box, mm: mm) != null) return [corner];
  switch (mode) {
    case PadMode.dpad:
    case PadMode.gyro:
    case PadMode.halves:
      return [if (!faceHidden) padLayoutClear(box, mm: mm).faceButtons, corner];
    case PadMode.sticks:
      final layout = stickLayoutClear(box, mm: mm, buttonSize: sticks.buttonSize);
      return [if (!faceHidden) layout.faceButtons, sticks.floating ? layout.rightZone : layout.rightStick, corner];
  }
}

/// The game the host shows this phone (m12 §5), drawn behind this phone's own
/// controls: the frames the client receives, and each frame's sounds played
/// by the party sound player. The waiting card sits over it while the host is
/// away or the link is down (m12-joined-view §0.3); the last frame it drew
/// stays under the card until the link is back or the player leaves.
///
/// Shown only while the host shows a view, so a phone joined to a host that
/// sends it no game keeps its controller screen; with no game on screen it
/// draws the lobby's players instead ([LobbyPlayers], M16 identity).
class JoinedView extends ConsumerStatefulWidget {
  const JoinedView({super.key});

  @override
  ConsumerState<JoinedView> createState() => _JoinedViewState();
}

class _JoinedViewState extends ConsumerState<JoinedView> {
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    // The results card's photo keeps the last frame drawn, with the start of
    // the view that drew it: read it once here, so it hears that start when
    // it arrives before any frame has drawn (M14 r5 5). It lives on in the
    // scope from then, whether or not a card is up.
    ref.read(viewDrawnProvider);
    // iOS stops the app's sound while it is hidden, when the phone locks or
    // another app takes it, and the engine doesn't come back by itself: start
    // it again when the app is shown, as the host route does (s5c). Only a
    // game shown here plays through that engine.
    _lifecycle = AppLifecycleListener(onShow: _onShown);
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  void _onShown() {
    if (ref.read(viewActiveProvider)) unawaited(ref.read(party.soundPlayerProvider).restart());
  }

  @override
  Widget build(BuildContext context) {
    final client = ref.watch(clientProvider);
    final stats = client.viewerStats;
    // A client without the view capability is sent no frames and measures
    // nothing (m12 §4), so there is nothing to draw or measure.
    if (stats == null) return const SizedBox.shrink();
    final mode = ref.watch(gyroProvider.select((g) => g.mode));
    final sticks = ref.watch(stickSettingsProvider);
    final mm = ref.watch(pxPerMmProvider);
    final faceHidden = allFaceButtonsHidden(ref.watch(gameLayoutProvider).hidden);
    // The halves pad at the two screen edges on a phone, as on the host phone's own race.
    final split = ref.watch(splitHalvesProvider);
    // A dropped link ended the view ([viewActiveProvider]), but its last frame
    // stays under the card until the link is back or the player leaves: the
    // card then covers the game they played last (m12-joined-view §0.3).
    final drawn = ref.watch(viewActiveProvider) || ref.watch(hostWaitProvider) != null;
    // The lobby (M16 identity): with no game on screen, and no result card
    // over it, the phone says who the host has in the lobby, on the sky the
    // game would draw on. A host one build older sends no list, and this is
    // the empty box it always was.
    final lobby = !drawn && ref.watch(viewResultProvider) == null;
    // The whole safe area, which is the box the game draws in: the pad's
    // controls are measured in the same box, so the game keeps clear of where
    // they are (m12-opponent-mirror rule 3).
    return LayoutBuilder(
      builder: (context, window) => Stack(
        fit: StackFit.expand,
        children: [
          if (lobby) const LobbyPlayers(),
          // The view stays mounted while none is on, so it hears the start
          // that turns one on: it draws nothing itself until then. Keeping it
          // off the screen and its ticker quiet is all this does.
          Visibility(
            visible: drawn,
            maintainState: true,
            // The Rally phone HUD hides while the results card is up: the card turns the halves split off, which moves the
            // pads and squeezes the HUD's free area (race bar S3a). Its see-through amount is the setting's (S3b).
            child: RallyHudLook(
              opacity: ref.watch(controlsSettingsProvider.select((s) => s.raceBarOpacity)),
              hidden: ref.watch(viewResultProvider) != null,
              child: FrameView(
                // A result end is held back, so the last frame stays under the
                // results card (M14 design section 9).
                views: ref.watch(gameViewEventsProvider),
                registry: ref.watch(gameRegistryProvider),
                stats: stats,
                // The client's clock is the one frame arrivals are taken on (D3).
                nowMs: () => client.nowMs,
                playerId: ref.watch(identityProvider).controllerId,
                // A tablet has the room for both sides of a phones match (m12-
                // phone-layout §0.6); a phone draws its own.
                wholeMatch: ref.watch(isTabletProvider),
                padRects: leftPadRects(window.biggest, mode: mode, mm: mm, sticks: sticks, split: split),
                // The right hand's controls: the clock area keeps clear of them (B-044).
                // The status pill at the top center is one of them while it shows.
                hudRects: withPill(
                  rightPadRects(
                    window.biggest,
                    mode: mode,
                    mm: mm,
                    sticks: sticks,
                    faceHidden: faceHidden,
                    split: split,
                  ),
                  window.biggest,
                  ref.watch(pillObstructionProvider),
                ),
                // The screen's own density: the game keeps the other side's
                // mirror's marks at a physical size by it (rule 7).
                pxPerMm: mm,
                // The last frame drawn, so the results card can show the
                // picture the round left (M14 r5 5).
                onDrawn: (snapshot) => ref.read(viewDrawnProvider.notifier).drawn(snapshot),
                onSounds: (names) => _play(ref, names),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// A frame's sounds, through the player the host screens use (m12 §0.2):
  /// the phone app has no other sound player.
  void _play(WidgetRef ref, List<String> names) {
    final player = ref.read(party.soundPlayerProvider);
    for (final name in names) {
      player.play(name);
    }
  }
}
