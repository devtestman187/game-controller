import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:party_host/party_host.dart';

/// The build flag for the Godot map home. Set with `--dart-define=GODOT_HOST=true`, together with the Gradle
/// property that adds the Godot module to the APK. Off: the flag alone turns nothing on (see [godotHostOn]: an iOS
/// release build has the 3D home on without it).
const bool godotHostEnabled = bool.fromEnvironment('GODOT_HOST');

/// Whether the Godot map home is on: with the flag, or in an iOS release build that is not web (the 3D home is the
/// iOS home there). Android and the TV keep the flag alone. A test run is never a release iOS build, so tests feed in
/// [release], [web] and [platform] by hand.
bool godotHostOn({required bool flag, required bool release, required bool web, required TargetPlatform platform}) =>
    flag || (release && !web && platform == TargetPlatform.iOS);

/// Whether the Godot map home is on in this build, read from the flag, the release mode, the web check and the platform
/// (see [godotHostOn]). A test can switch it on with an override.
final godotHostEnabledProvider = Provider<bool>(
  (ref) => godotHostOn(flag: godotHostEnabled, release: kReleaseMode, web: kIsWeb, platform: defaultTargetPlatform),
);

/// The Godot look for a measuring night, set with `--dart-define=GODOT_LOOK=night|pools|off|day`. Empty (the default)
/// adds no launch argument, and the feed's `init` look follows the night (day or night per game, as the 2D map does).
const String godotLook = String.fromEnvironment('GODOT_LOOK');

/// The Godot project's look switches (read from its look.gd) for [look]: `night` is 2 lights per mesh with the
/// headlights off, `pools` the lamp pools without lamp lights, `off` no lights. `day` and empty add none (day is the
/// feed's own `init` look, see [godotFeedLook]). An unknown name is an error.
List<String> godotLookArgs(String look) => switch (look) {
  '' || 'day' => const [],
  'night' => const ['--lightsper=2', '--headlights=0'],
  'pools' => const ['--lamps=pools'],
  'off' => const ['--lights=none'],
  _ => throw ArgumentError.value(look, 'GODOT_LOOK', 'must be night, pools, off or day'),
};

/// The `look` the feed's `init` carries: `day` for the day look, `night` for every other.
String godotFeedLook(String look) => look == 'day' ? 'day' : 'night';

/// The touch UI switch of a Godot launch: `--touch-ui=1` on a phone (Godot's own touch detection is unproven on Android,
/// so the phone says so), `--touch-ui=0` on the TV (Godot would otherwise ask Android, which answers "touch" on a TV).
String godotTouchArg({required bool touch}) => '--touch-ui=${touch ? 1 : 0}';

/// Whether a Godot launch keeps the engine running (`--keep-running=1`): on iOS only, where the engine can start once per
/// app run and must never quit (see docs/godot-feed.md, "Keep running"). Android and the TV are unchanged.
final godotKeepsRunningProvider = Provider<bool>((ref) => !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS);

/// The user args of a Godot launch: the look's switches (see [godotLookArgs]), then the touch switch (see [godotTouchArg]),
/// then `--keep-running=1` when [keepRunning] is true (see [godotKeepsRunningProvider]).
List<String> godotLaunchArgs(String look, {required bool touch, bool keepRunning = false}) => [
  ...godotLookArgs(look),
  godotTouchArg(touch: touch),
  if (keepRunning) '--keep-running=1',
];

/// Godot's screen, driven over the platform channel. `launch` carries the feed's port and token (and, when [lookArgs] is
/// not empty, the Godot look switches as `look`). On Android the channel ends in MainActivity: Godot is an activity of
/// its own, the arguments are intent extras, `front` and `back` swap the two activities with REORDER_TO_FRONT and
/// `finish` ends Godot. On iOS it ends in GodotHostController.swift: Godot is a view over the app's own, started once
/// and never ended; [cover], [uncover] and [park] are for iOS alone.
/// A build without the Godot module answers nothing useful: every call is then a quiet no-op, and the night falls
/// back to the 2D map home when Godot never says `ready`.
class ChannelGodotSurface implements GodotSurface, GodotPrepareSurface {
  ChannelGodotSurface({MethodChannel? channel, this.lookArgs = const [], this.record, this.takeTest})
    : _channel = channel ?? const MethodChannel('thumbparty/godot_host');

  /// The Godot project's look arguments added to every launch.
  final List<String> lookArgs;

  /// The run store's folder (`record`), sent with a launch only when set: the iOS keep-running build with a store.
  final String? record;

  /// Takes the armed test kind (`test`: crash, exit, hang or noready) for one launch, or null for none. Called at launch
  /// and only with a [record] folder, so a test never goes without keep-running and a store, and stays armed until then.
  final String? Function()? takeTest;

  final MethodChannel _channel;

  Future<void> _call(String method, [Object? arguments]) async {
    try {
      await _channel.invokeMethod<String>(method, arguments);
    } on MissingPluginException {
      // No native side: nothing to do.
    } on PlatformException {
      // The native call failed: the ready timeout gives up on Godot.
    }
  }

  /// The arguments of a `launch`: the port, the token, the look (when set), the record folder (when set) and [test]
  /// (when given). Shared by [launch] and [start], so the two cannot drift apart.
  Map<String, Object?> _launchArgs(int port, String token, String? test) {
    final folder = record;
    return {'port': port, 'token': token, if (lookArgs.isNotEmpty) 'look': lookArgs, 'record': ?folder, 'test': ?test};
  }

  @override
  Future<void> launch(int port, String token) {
    final folder = record;
    final test = folder == null ? null : takeTest?.call();
    return _call('launch', _launchArgs(port, token, test));
  }

  /// Starts the engine like [launch] but with no test kind: an armed kind stays armed for a normal launch. False when the
  /// call fails, when there is no native side, or when the native side refuses ("not available").
  @override
  Future<bool> start(int port, String token) async {
    try {
      final answer = await _channel.invokeMethod<String>('launch', _launchArgs(port, token, null));
      return answer != 'not available';
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }

  /// Puts the cover up with [words] (and the record folder, when set). Answers once it is on screen.
  @override
  Future<void> cover(String words) {
    final folder = record;
    return _call('cover', {'words': words, 'record': ?folder});
  }

  @override
  Future<void> uncover() => _call('uncover');

  @override
  Future<void> front() => _call('front');

  @override
  Future<void> back() => _call('back');

  @override
  Future<void> park() => _call('park');

  @override
  Future<void> finish() => _call('finish');
}

/// The real surface. Only read when [godotHostEnabledProvider] is on.
final godotSurfaceProvider = Provider<GodotSurface>(
  (ref) => channelGodotSurface(
    ref,
    lookArgs: godotLaunchArgs(godotLook, touch: false, keepRunning: ref.watch(godotKeepsRunningProvider)),
  ),
);

/// The channel surface with the run record's folder and the armed test kind on its launches. Every app builds its
/// surface here, also one that overrides [godotSurfaceProvider], so none can leave the record out.
GodotSurface channelGodotSurface(Ref ref, {required List<String> lookArgs}) {
  // The store is null unless keep-running is on (see godotRunStoreProvider), so the folder goes only with it.
  final store = ref.watch(godotRunStoreProvider);
  return ChannelGodotSurface(lookArgs: lookArgs, record: store?.dir.path, takeTest: () => _takeTestKind(ref));
}

/// A test problem for the iOS 3D map's crash capture (batch A3): the next launch with a run store sends it, once.
enum GodotTestProblem { none, crash, exit, hang, noready }

/// The test problem armed for the next launch. In memory only: it is never saved, so an app start begins with none.
final class GodotTestProblemNotifier extends Notifier<GodotTestProblem> {
  @override
  GodotTestProblem build() => GodotTestProblem.none;

  void arm(GodotTestProblem kind) => state = kind;
}

/// The test problem for the next launch (see [GodotTestProblem]): the launch takes it and sets it back to none.
final godotTestProblemProvider = NotifierProvider<GodotTestProblemNotifier, GodotTestProblem>(
  GodotTestProblemNotifier.new,
);

/// Takes the armed test problem for one launch: its wire name, or null for none. The armed problem is cleared here.
String? _takeTestKind(Ref ref) {
  final kind = ref.read(godotTestProblemProvider);
  if (kind == GodotTestProblem.none) return null;
  ref.read(godotTestProblemProvider.notifier).arm(GodotTestProblem.none);
  return kind.name;
}

/// Lets the 3D map home count again after a problem (batch A3): clears the store's block and asks [godotMapHomeProvider]
/// again. Never while a hosted night is running: the block is cleared and the home counts from the next night
/// ([godotMapHomeProvider] asks again when the night ends). With no
/// run store it does nothing.
void godotAllowAgain(Ref ref) {
  final store = ref.read(godotRunStoreProvider);
  if (store == null) return;
  store.allowAgain();
  if (ref.read(partyNightProvider) != null) return;
  ref.invalidate(godotMapHomeProvider);
}

/// The Diagnostics screen's "Turn 3D map on": [godotAllowAgain] with the screen's own ref.
final godotAllowAgainProvider = Provider<void Function()>(
  (ref) =>
      () => godotAllowAgain(ref),
);

/// Follows the night from the flow and the state and tells the Godot map home when a map home starts, changes and ends.
/// Does nothing, and reads none of the night, when the build has the gate off. The app watches it for its whole life.
final godotHomeDriverProvider = Provider<void>((ref) {
  final home = ref.watch(godotMapHomeProvider);
  if (home == null) return;
  // An explicit GODOT_LOOK wins; unset (empty) follows the night, as the 2D map does.
  attachGodotHome(
    ref,
    home,
    look: godotLook.isEmpty ? null : godotFeedLook(godotLook),
    taps: ref.watch(godotTapsProvider),
  );
});

/// The taps of a hosting device (a phone or tablet): what Godot's buttons run, and the checks for them. Null (the
/// default) on the TV, which then never answers an `input`, shows no Godot buttons and ignores `leave`. A hosting app
/// overrides it.
final godotTapsProvider = Provider<GodotTaps?>((ref) => null);

/// Tells party_host's host-present seam whether the Godot map home is in front: the music, the stats and the screens of
/// a hosting app treat that as shown, as the presence does. A hosting app adds it to its overrides (false everywhere
/// while the build has the gate off).
final Override godotInFrontOverride = hostGodotInFrontProvider.overrideWith((ref) {
  final home = ref.watch(godotMapHomeProvider);
  return () => home?.godotInFront ?? false;
});

/// Makes the run store for the app's folder and app version, and calls `begin` on it once with the app line. A hosting
/// app overrides this (W3b); null (the default) means no run record. Only read with [godotKeepsRunningProvider] on.
final godotRunStoreMakerProvider = Provider<GodotRunStore Function()?>((ref) => null);

/// The run store of the iOS keep-running build, or null: null when [godotKeepsRunningProvider] is off, there is no
/// maker or the maker throws. With keep-running on and a null store, [godotMapHomeProvider] is null too. The maker runs
/// once per provider life, so `begin` runs once.
final godotRunStoreProvider = Provider<GodotRunStore?>((ref) {
  if (!ref.watch(godotKeepsRunningProvider)) return null;
  final maker = ref.watch(godotRunStoreMakerProvider);
  try {
    return maker?.call();
  } on Object {
    // A store that cannot be made is no store: the 2D home is used and the night goes on.
    return null;
  }
});

/// Records the map home's steps into the run store and follows the run: a launch opens it, a finish closes it. Between
/// a launch and a finish, a background and the foreground that follows it are recorded too. A background is the first
/// of inactive, hidden, paused or detached (iOS can report only `inactive` when the app is closed from the app
/// switcher); one background is recorded until the foreground (`resumed`). Only the iOS keep-running build has a run
/// store, so Android, the TV and Windows have no tracker and are unchanged.
final class _GodotRunTracker with WidgetsBindingObserver {
  _GodotRunTracker(this._store);

  final GodotRunStore _store;
  bool _inRun = false;
  bool _backgrounded = false;

  void onStep(GodotStep step, String note) {
    if (step == GodotStep.launch || step == GodotStep.prepare) _inRun = true;
    if (step == GodotStep.finish || step == GodotStep.prepared) {
      _inRun = false;
      _backgrounded = false;
    }
    _store.step(step, note: note.isEmpty ? null : note);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (!_inRun) return;
    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.hidden ||
        state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached) {
      if (_backgrounded) return;
      _backgrounded = true;
      _store.step(GodotStep.background);
    } else if (state == AppLifecycleState.resumed) {
      if (!_backgrounded) return;
      _backgrounded = false;
      _store.step(GodotStep.foreground);
    }
  }
}

/// The app's one Godot map home controller, or null when the Godot home is off (see [godotHostEnabledProvider]). With a
/// run store that blocks this version, null too. With keep-running on and no run store, null too: no crash protection
/// means no 3D home, so the 2D home is used and nothing is shown. Off iOS (keep-running off) a missing store still gives
/// the 3D home. The surface is read only after these checks.
final godotMapHomeProvider = Provider<GodotMapHome?>((ref) {
  if (!ref.watch(godotHostEnabledProvider)) return null;
  final store = ref.watch(godotRunStoreProvider);
  if (store == null && ref.watch(godotKeepsRunningProvider)) return null;
  if (store != null && !store.allowed) {
    // "Turn 3D map on" during a night waits for that night to end: ask again then.
    ref.listen(partyNightProvider, (_, night) {
      if (night == null && store.allowed) ref.invalidateSelf();
    });
    return null;
  }
  final tracker = store == null ? null : _GodotRunTracker(store);
  if (tracker != null) {
    WidgetsBinding.instance.addObserver(tracker);
    ref.onDispose(() => WidgetsBinding.instance.removeObserver(tracker));
  }
  final home = GodotMapHome(
    surface: ref.watch(godotSurfaceProvider),
    container: ref.container,
    keepsRunning: ref.watch(godotKeepsRunningProvider),
    onStep: tracker?.onStep,
  );
  ref.onDispose(home.dispose);
  return home;
});
