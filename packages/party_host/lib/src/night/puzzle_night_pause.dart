import 'package:flutter/foundation.dart';

import 'night_flow_controller.dart';

/// Joins a puzzle round to the night's pause: the screen reads [isPaused] to stand the board and the present fuse
/// still.
final class PuzzleNightPause extends ChangeNotifier implements NightPausable {
  /// Adds itself to [controller] (null: a night with none); a night already paused starts this paused.
  PuzzleNightPause(this.controller) {
    controller?.addPausable(this);
    _isPaused = controller?.isPaused ?? false;
  }

  /// The night that owns the pause, or null when the round runs outside a night.
  final NightFlowController? controller;
  bool _isPaused = false;

  /// Whether the night has paused the round.
  bool get isPaused => _isPaused;

  @override
  void pause() => _set(true);

  @override
  void resume() => _set(false);

  void _set(bool isPaused) {
    if (_isPaused == isPaused) return;
    _isPaused = isPaused;
    notifyListeners();
  }

  /// Takes this out of the night's pausables; safe to call twice.
  void detach() => controller?.removePausable(this);

  @override
  void dispose() {
    detach();
    super.dispose();
  }
}
