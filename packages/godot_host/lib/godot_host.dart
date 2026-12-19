import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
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

/// The Godot activity, driven over the platform channel to MainActivity. `launch` carries the feed's port and token
/// (and, when [lookArgs] is not empty, the Godot look switches as `look`) as intent extras; `front` and `back` swap the
/// two activities with REORDER_TO_FRONT; `finish` ends Godot.
/// A build without the Godot module answers nothing useful: every call is then a quiet no-op, and the night falls
/// back to the 2D map home when Godot never says `ready`.
class ChannelGodotSurface implements GodotSurface {
  ChannelGodotSurface({MethodChannel? channel, this.lookArgs = const []})
    : _channel = channel ?? const MethodChannel('thumbparty/godot_host');

  /// The Godot project's look arguments added to every launch.
  final List<String> lookArgs;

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

  @override
  Future<void> launch(int port, String token) =>
      _call('launch', {'port': port, 'token': token, if (lookArgs.isNotEmpty) 'look': lookArgs});

  @override
  Future<void> front() => _call('front');

  @override
  Future<void> back() => _call('back');

  @override
  Future<void> finish() => _call('finish');
}

/// The real surface. Only read when [godotHostEnabledProvider] is on.
final godotSurfaceProvider = Provider<GodotSurface>(
  (ref) => ChannelGodotSurface(
    lookArgs: godotLaunchArgs(godotLook, touch: false, keepRunning: ref.watch(godotKeepsRunningProvider)),
  ),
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

/// The app's one Godot map home controller, or null when the Godot home is off (see [godotHostEnabledProvider]).
final godotMapHomeProvider = Provider<GodotMapHome?>((ref) {
  if (!ref.watch(godotHostEnabledProvider)) return null;
  final home = GodotMapHome(
    surface: ref.watch(godotSurfaceProvider),
    container: ref.container,
    keepsRunning: ref.watch(godotKeepsRunningProvider),
  );
  ref.onDispose(home.dispose);
  return home;
});
