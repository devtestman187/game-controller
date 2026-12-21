import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:godot_host/godot_host.dart';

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

/// Starts the speed test in Godot and brings it to the front.
class SpeedTrial {
  SpeedTrial(this._surface);

  final ChannelGodotSurface _surface;

  /// The one start of this app run (the engine starts once); null before it, and again after one that failed.
  Future<bool>? _started;

  Future<void> open() async {
    if (!await (_started ??= _surface.start(_noFeedPort, _noFeedToken))) {
      _started = null;
      return;
    }
    await _surface.front();
  }
}

/// With a run record the launch names its folder, so the engine writes its log (the SPEED lines) where the
/// Diagnostics share already reads it.
final speedTrialProvider = Provider<SpeedTrial>(
  (ref) => SpeedTrial(ChannelGodotSurface(record: ref.read(godotRunStoreProvider)?.dir.path)),
);
