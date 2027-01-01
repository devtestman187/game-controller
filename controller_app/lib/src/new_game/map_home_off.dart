import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:godot_host/godot_host.dart';

/// [godotHostOn], but never on iOS: the file the old 3D map would start there is the new game, so the old game keeps
/// its 2D map.
bool mapHomeOn({required bool flag, required bool release, required bool web, required TargetPlatform platform}) =>
    platform != TargetPlatform.iOS && godotHostOn(flag: flag, release: release, web: web, platform: platform);

/// [mapHomeOn] for the app's root.
final Override mapHomeOffOverride = godotHostEnabledProvider.overrideWith(
  (ref) => mapHomeOn(flag: godotHostEnabled, release: kReleaseMode, web: kIsWeb, platform: defaultTargetPlatform),
);
