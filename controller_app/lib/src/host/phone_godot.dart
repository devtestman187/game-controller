import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:godot_host/godot_host.dart';
import 'package:party_host/party_host.dart' as party;
import 'package:protocol/protocol.dart';

import '../providers.dart';
import 'hosting.dart';

/// The Godot map home on a hosting phone (M17 godot-phone). Dart stays the authority: Godot shows the night's map home
/// and sends `input`; this file is what those inputs run on the phone. A build without the Godot module has none of
/// it: [godotMapHomeProvider] is null and nothing here does anything.

/// The user args of every Godot launch on this phone: the look's switches, then the touch UI on (the wordless leave icon;
/// see [godotLaunchArgs]), then keep-running on iOS (see [godotKeepsRunningProvider]). Godot's own touch detection is
/// unproven on Android, so the phone says it outright.
List<String> phoneGodotLookArgs(String look, {bool keepRunning = false}) =>
    godotLaunchArgs(look, touch: true, keepRunning: keepRunning);

/// The Godot surface of this phone: the real channel, with the look, the touch switch and keep-running on every launch,
/// and on iOS the run record's folder (see [channelGodotSurface]).
final phoneGodotSurfaceProvider = Provider<party.GodotSurface>(
  (ref) => channelGodotSurface(
    ref,
    lookArgs: phoneGodotLookArgs(godotLook, keepRunning: ref.watch(godotKeepsRunningProvider)),
  ),
);

/// The vote card this phone's own player tapped in Godot, as the index `i` of the vote's offered list (the same `i` as
/// the `vote` input) and the round of that vote; null when none. The driver sends it back to Godot as `myPick`.
typedef PhoneVotePick = ({int round, int index});

/// Holds [PhoneVotePick]. A pick of an earlier round is never read as this round's.
final phoneVotePickProvider = NotifierProvider<PhoneVotePickNotifier, PhoneVotePick?>(PhoneVotePickNotifier.new);

class PhoneVotePickNotifier extends Notifier<PhoneVotePick?> {
  @override
  PhoneVotePick? build() => null;

  void set(PhoneVotePick? pick) => state = pick;
}

/// The buttons a vote's cards are on, in card order, as the old-phone buttons map them (A, B, X, then Y for the
/// fourth): this phone's own player has no `choices` capability, so its vote is these presses, as with its pad.
const _cardButtons = [ControllerButton.a, ControllerButton.b, ControllerButton.x, ControllerButton.y];

/// What Godot's buttons run on this phone: Start is the map-home screen's own registered Start, a vote is the press of
/// the vote card's button on this phone's own client (the same press its pad makes), and the checks are the host's own.
final phoneGodotTapsProvider = Provider<party.GodotTaps>((ref) {
  bool plays() => ref.read(hostingProvider)?.playsHere ?? false;
  return party.GodotTaps(
    start: () => ref.read(party.godotStartRegistryProvider).run(),
    vote: (cardId) => _vote(ref, cardId),
    playsHere: plays,
    canVote: () => _canVote(ref),
    myPick: () => _myPick(ref),
  );
});

/// Whether a vote tap would reach the host now: this host runs, this phone's own player plays and is paired.
bool _canVote(Ref ref) {
  final host = ref.read(hostingProvider);
  final client = host?.client;
  return host != null && host.live && host.playsHere && client != null && client.snapshot.isConnected;
}

void _vote(Ref ref, String cardId) {
  if (!_canVote(ref)) return;
  final vote = ref.read(party.godotOpenVoteProvider);
  final client = ref.read(hostingProvider)?.client;
  if (vote == null || client == null) return;
  final index = vote.offeredIds.indexOf(cardId);
  if (index < 0 || index >= _cardButtons.length) return;
  // The pick is noted first: the vote's count changes when the press arrives, and the driver reads both then.
  ref.read(phoneVotePickProvider.notifier).set((round: vote.round, index: index));
  client
    ..sendInput({_cardButtons[index]})
    ..sendInput(const {});
}

int? _myPick(Ref ref) {
  final pick = ref.read(phoneVotePickProvider);
  final vote = ref.read(party.godotOpenVoteProvider);
  if (pick == null || vote == null || pick.round != vote.round) return null;
  return pick.index;
}

/// The iOS prepare of the Godot map home on this phone (see [party.GodotMapHomePrepare]): null, or the function that runs
/// it now. It is null unless the 3D map is on, the home needs its prepare, and no "Test a 3D crash" kind is armed. The
/// function pauses Sentry's hang watch for the prepare (the engine's first start freezes the app for seconds) and
/// resumes it in a finally. Nothing it does throws out of it, so a failed prepare never stops hosting. Once it has run,
/// the next read is null, because the home then needs no prepare.
final phoneGodotPrepareProvider = Provider<Future<void> Function()?>((ref) {
  final home = ref.watch(godotMapHomeProvider);
  if (home == null || !home.needsPrepare) return null;
  if (ref.watch(godotTestProblemProvider) != GodotTestProblem.none) return null;
  var disposed = false;
  ref.onDispose(() => disposed = true);
  return () async {
    try {
      await party.pauseAppHangTracking();
      await home.prepare(words: party.HostText.preparingMap);
    } on Object catch (_) {
      // Never throws out: the prepare stops where it failed, and hosting goes on.
    } finally {
      try {
        await party.resumeAppHangTracking();
      } on Object catch (_) {}
      if (!disposed) ref.invalidateSelf();
    }
  };
});

/// Follows the night and drives the Godot map home, only while this phone hosts ([gameShownProvider]), and tells Godot
/// the night is over when the host stops. A phone that stops hosting drops the driver with its listeners. The app
/// listens to it for its whole life; with the gate off it reads nothing of the night.
final phoneGodotDriverProvider = Provider<void>((ref) {
  if (!ref.watch(gameShownProvider)) return;
  final home = ref.watch(godotMapHomeProvider);
  if (home == null) return;
  party.attachGodotHome(
    ref,
    home,
    // An explicit GODOT_LOOK wins; unset (empty) follows the Map setting, as the TV's does.
    look: godotLook.isEmpty ? null : godotFeedLook(godotLook),
    taps: ref.watch(phoneGodotTapsProvider),
    resyncOn: [phoneVotePickProvider],
  );
  ref.onDispose(() => unawaited(home.endNight()));
});
