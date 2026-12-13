import 'package:game_kit/game_kit.dart';

import 'rally_snapshot.dart';
import 'rally_viewer.dart';

/// Wind-Up Rally as a viewer draws it: frames of [RallyFrame].
final class RallyModule implements GameModule {
  const RallyModule();

  @override
  String get id => 'rally';

  @override
  int get snapshotVersion => RallyFrame.version;

  @override
  GameViewer createViewer(Map<String, Object?> setup) => const RallyViewer();
}

/// The one Rally module the apps put in their registry.
const rallyModule = RallyModule();
