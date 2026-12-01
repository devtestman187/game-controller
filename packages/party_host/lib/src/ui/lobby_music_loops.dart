part of 'lobby_music.dart';

/// Whether [loop] is one of a round's tempos: the puzzle's three or the
/// Arena's three (M14 design section 7).
bool _isRoundLoop(MusicLoop? loop) => switch (loop) {
  MusicLoop.round || MusicLoop.roundHurry || MusicLoop.roundFinal => true,
  MusicLoop.arena || MusicLoop.arenaHurry || MusicLoop.arenaFinal => true,
  _ => false,
};

/// Whether the app is shown in [state]: hidden, paused and detached are not.
/// No state yet means the app has not said otherwise, so it is shown.
bool _isShown(AppLifecycleState? state) =>
    state != AppLifecycleState.hidden && state != AppLifecycleState.paused && state != AppLifecycleState.detached;
