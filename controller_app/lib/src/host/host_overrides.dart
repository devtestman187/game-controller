import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:godot_host/godot_host.dart';
import 'package:party_host/party_host.dart' as party;

import '../gyro.dart';
import '../layout_corner.dart';
import '../providers.dart';
import '../split_halves.dart';
import '../sticks.dart';
import '../ui/corner_insets.dart';
import '../ui/joined_view.dart';
import '../ui/pad_widgets.dart' show allFaceButtonsHidden;
import '../ui/party_menu.dart';
import '../ui/pill_obstruction.dart';
import 'host_monitor.dart';
import 'hosting.dart';
import 'hosting_frame_rate.dart';
import 'phone_godot.dart';
import 'phone_host_setup.dart';

/// The `party_host` providers this app supplies, in the app's root scope
/// (m12 §3). The host route, the pause menu's dialog and the games all read
/// this one container, so they can never disagree about the host — and the
/// dialog, which lives above every route, still sees them.
List<Override> phoneHostOverrides({required party.HostDirectories directories}) => [
  // The host's name and kind come from this phone's identity, which is built
  // from the prefs and the display: made on first read, not here.
  party.hostIdentityProvider.overrideWith((ref) => phoneHostIdentity(ref.watch(identityProvider))),
  party.hostDirectoriesProvider.overrideWithValue(directories),
  // The one running service: the app starts it when the player hosts, and the
  // host screens, the pause menu and the own player all use that same one.
  party.hostServiceProvider.overrideWith((ref) => ref.watch(phoneServiceProvider)),
  // The host's away state, so a game pauses while this phone is hidden and a
  // round hidden too long is abandoned (m12 §2.10). Before the first host
  // there is no round to pause.
  party.hostAwayProvider.overrideWith((ref) => ref.watch(hostingProvider)?.away ?? const party.NeverAway()),
  // With the Godot map home in front the app reports hidden but this phone still hosts: the presence, the stats, the
  // controller screen and the music treat that as shown (godot-phone). A build without Godot has nothing in front.
  godotInFrontOverride,
  // The Godot surface opens Godot with the touch UI on (--touch-ui=1); the TV's default passes --touch-ui=0.
  godotSurfaceProvider.overrideWith((ref) => ref.watch(phoneGodotSurfaceProvider)),
  // What Godot's buttons run on this phone: its own Start, its own vote, its own checks.
  godotTapsProvider.overrideWith((ref) => ref.watch(phoneGodotTapsProvider)),
  // How this phone runs a game: the rate "Frame rate (test)" saves in Settings,
  // which the host screens read when a round starts (m12 §0.5).
  party.hostingSettingsProvider.overrideWith((ref) => hostingSettingsAt(ref.watch(hostingFrameRateProvider))),
  // A round on this phone starts with the "Get ready" beat, so thumbs find the
  // pad before the clock runs (m12-host-touch rule 3). The TV asks for none
  // (rule 6).
  party.readyCountdownProvider.overrideWithValue(party.Pausable.ready),
  // The battery and heat a hosted session records (m12 §0.1): this phone's own
  // reading, as the Diagnostics screen shows it.
  party.hostDeviceMonitorProvider.overrideWith((ref) => PhoneHostMonitor(ref.watch(deviceStatusSourceProvider))),
  // A phone that hosts keeps its screen on for the whole time it hosts, in both
  // modes (m12 bug 1108a fix2 Q2): one that dims or locks while it waits for
  // players pauses and then abandons the round. This phone draws the game it
  // hosts for exactly that time, so that is what it turns the seam on with; the
  // TV keeps its rule, on while a controller is connected.
  party.keepAwakeWhileHostingProvider.overrideWith((ref) => ref.watch(gameShownProvider)),
  // This phone's own player in the match it hosts, so the puzzle screen draws
  // its own side of a phones match (m12-phone-layout §3). "Show on this device"
  // has no own player: the phone is the screen, and the whole match is drawn
  // there (m12 bug 1108a rule A).
  party.ownPlayerIdProvider.overrideWith((ref) {
    final host = ref.watch(hostingProvider);
    return host == null || !host.playsHere ? null : ref.watch(identityProvider).controllerId;
  }),
  // A tablet has the room for both sides, so the same screen draws the whole
  // match there (m12-phone-layout §0.6).
  party.wholeMatchProvider.overrideWith((ref) => ref.watch(isTabletProvider)),
  // Wind-Up Rally is offered and picked in a night on a phone host too (the party_host default stays off).
  party.rallyOfferedProvider.overrideWithValue(true),
  // This phone is worked by touch (m12 bug 1107f rules A and B): its host's
  // screens show no focus look until a joined phone's pad moves the focus, and
  // a thumb hides it again. The TV and the Windows app keep the default, where
  // the focus look shows from the start.
  party.hostTouchFirstProvider.overrideWithValue(true),
  // The phone has no bar over the host's screens (topbar1): the floating Pause and dots take the top right corner, so a
  // frame header's right end leaves that room. The TV has no corner.
  party.hostCornerInsetProvider.overrideWith((ref) => ref.watch(cornerInsetsProvider).fromRight + cornerRightPx),
  // The dots on a map screen open the one menu, in the rail's own place (map-home A5, topbar1).
  party.hostMapMenuProvider.overrideWithValue(
    (railRight, onClose) =>
        PartyMenu(onClose: onClose, top: _railMenuTopPx, right: railRight, pointerRight: railRight + _railDotsMiddlePx),
  ),
  // This phone's party menu is over the game it hosts, in Play here and Display here alike, and it ends the night
  // (partyMenuEndNight), so a night's result bar leaves End night out. The TV has no menu and keeps the bar's.
  party.endNightInMenuProvider.overrideWithValue(true),
  // The pad this phone draws over the game it hosts, and its density, so a
  // round it plays keeps the other side's mirror clear of the thumb, as a
  // joined phone's game does (m12-opponent-mirror rules 3, 7 and 8). "Show on
  // this device" shares no view and draws no pad, so it passes none.
  party.hostPadProvider.overrideWith((ref) {
    final mm = ref.watch(pxPerMmProvider);
    final host = ref.watch(hostingProvider);
    if (host == null || !host.service.shareView) {
      return (pxPerMm: mm, rects: (Size box) => const <Rect>[], hudRects: (Size box) => const <Rect>[]);
    }
    final mode = ref.watch(gyroProvider.select((g) => g.mode));
    final sticks = ref.watch(stickSettingsProvider);
    // The status pill at the top center, while it shows: the HUD keeps out of it as out of the corner.
    final pill = ref.watch(pillObstructionProvider);
    // A game that hides all four face buttons leaves their square out of the HUD's rects.
    final faceHidden = allFaceButtonsHidden(ref.watch(gameLayoutProvider.select((g) => g.hidden)));
    // The halves pad split onto the two sides of a landscape screen (the rally's race view is the column between).
    final split = ref.watch(splitHalvesProvider);
    return (
      pxPerMm: mm,
      rects: (Size box) => _hostPadRects(box, mode: mode, mm: mm, sticks: sticks, split: split),
      hudRects: (Size box) => withPill(
        _hostHudRects(box, mode: mode, mm: mm, sticks: sticks, faceHidden: faceHidden, split: split),
        box,
        pill,
      ),
    );
  }),
];

/// Where a map screen's rail puts its menu card (frame px): a gap under the rail's top row (8 + 56), and the dots' middle
/// in from the rail's right edge.
const _railMenuTopPx = 72.0;
const _railDotsMiddlePx = 25.5;

/// The pad's rects in the box of a host screen, `box`: the whole safe area now that no bar covers its top, in device px,
/// as [leftPadRects] lays the pad out. A framed board keeps clear of the arms where they are drawn.
List<Rect> _hostPadRects(
  Size box, {
  required PadMode mode,
  required double mm,
  required StickSettings sticks,
  bool split = false,
}) => leftPadRects(box, mode: mode, mm: mm, sticks: sticks, split: split);

/// The right hand's rects in the box of a host screen, `box`, and the floating corner's group (B-044, topbar1): the HUD
/// keeps clear of them where they are drawn.
List<Rect> _hostHudRects(
  Size box, {
  required PadMode mode,
  required double mm,
  required StickSettings sticks,
  bool faceHidden = false,
  bool split = false,
}) => rightPadRects(box, mode: mode, mm: mm, sticks: sticks, faceHidden: faceHidden, split: split);
