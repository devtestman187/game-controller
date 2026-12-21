import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:godot_host/godot_host.dart';
import 'package:party_host/party_host.dart' show ScreenAwake, screenAwakeProvider;

/// The speed test trial of this branch: the iOS app carries newgame's test pack in the place of the 3D map's file.

/// [godotHostOn], but never on iOS: the file there is not the map, so the 2D map home stays.
bool trialGodotHostOn({
  required bool flag,
  required bool release,
  required bool web,
  required TargetPlatform platform,
}) => platform != TargetPlatform.iOS && godotHostOn(flag: flag, release: release, web: web, platform: platform);

/// The app's root overrides of the trial.
final List<Override> speedTrialOverrides = [
  godotHostEnabledProvider.overrideWith(
    (ref) =>
        trialGodotHostOn(flag: godotHostEnabled, release: kReleaseMode, web: kIsWeb, platform: defaultTargetPlatform),
  ),
];

/// There is no feed behind the speed test. The native side asks for a port and a token that is not empty, and the
/// test pages ignore both.
const _noFeedPort = 0;
const _noFeedToken = 'trial';

/// Starts the speed test in Godot and brings it to the front. The test runs 300 s without a touch, so the screen is
/// kept awake from before the start: the phone's auto-lock would otherwise stop it.
class SpeedTrial {
  SpeedTrial(this._surface, this._awake);

  final ChannelGodotSurface _surface;
  final ScreenAwake _awake;

  /// The one start of this app run (the engine starts once); null before it, and again after one that failed.
  Future<bool>? _started;

  /// Starts the engine and fronts it. False when the start failed, by a refusal or a throw; the screen may sleep
  /// again then, and the caller says so.
  Future<bool> open() async {
    await _awake.set(true);
    if (!await _start()) {
      await _awake.set(false);
      return false;
    }
    await _surface.front();
    return true;
  }

  /// A throw counts as a failed start, so the next open tries again rather than waiting on a dead future.
  Future<bool> _start() async {
    var started = false;
    try {
      started = await (_started ??= _surface.start(_noFeedPort, _noFeedToken));
    } catch (_) {
      started = false;
    }
    if (!started) _started = null;
    return started;
  }
}

/// With a run record the launch names its folder, so the engine writes its log (the SPEED lines) where the
/// Diagnostics share already reads it.
final speedTrialProvider = Provider<SpeedTrial>(
  (ref) =>
      SpeedTrial(ChannelGodotSurface(record: ref.read(godotRunStoreProvider)?.dir.path), ref.read(screenAwakeProvider)),
);
