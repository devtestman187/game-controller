import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:godot_host/godot_host.dart';
import 'package:godot_host/new_game.dart';
import 'package:party_host/party_host.dart' as party;

/// What the app shows after [GameDoor.open].
enum DoorEnd { newGame, oldGame, notStarted }

/// Opens the new game from the app's first page: behind a cover, as the engine's first start holds the whole app up for
/// seconds, and with the crash reporter's hang watch paused for that time.
class GameDoor {
  GameDoor(
    this._surface, {
    this._pauseHangWatch = party.pauseAppHangTracking,
    this._resumeHangWatch = party.resumeAppHangTracking,
    this._inFront = _appInFront,
  });

  /// How long the start may take while the app is in front: far more than the slowest start seen (5.6 s, the old map on
  /// an iPhone). It ends a wait for an engine that runs and never draws. An engine that holds up the app's main thread
  /// for good holds up this clock and the cover too; only closing the app ends that.
  static const limitS = 30;

  /// Between two tries while the app has no window yet.
  static const _retry = Duration(milliseconds: 250);

  final NewGameSurface _surface;
  final Future<void> Function() _pauseHangWatch;
  final Future<void> Function() _resumeHangWatch;
  final bool Function() _inFront;

  /// Never throws. Called once: the engine starts once in a run of the app.
  Future<DoorEnd> open() async {
    if (await _surface.opensOldGame()) return DoorEnd.oldGame;
    final patience = _Patience(limitS, _inFront);
    var opened = false;
    try {
      opened = await _openCovered(patience);
    } on Object catch (_) {
      // The page that says it did not start is the answer to every error here.
    } finally {
      patience.stop();
      if (!opened) await _surface.back();
      await _surface.uncover();
      await _resumeHangWatch();
    }
    return opened ? DoorEnd.newGame : DoorEnd.notStarted;
  }

  Future<bool> _openCovered(_Patience patience) async {
    if (!await _until(patience, _surface.cover)) return false;
    await _pauseHangWatch();
    var start = GameStart.noWindow;
    await _until(patience, () async => (start = await _surface.open()) != GameStart.noWindow);
    if (start != GameStart.started || !await patience.orFalse(_surface.drawn())) return false;
    await _surface.front();
    return true;
  }

  /// Tries again until [step] works. False when the time is up first.
  Future<bool> _until(_Patience patience, Future<bool> Function() step) async {
    while (!patience.isOver) {
      if (await step()) return true;
      await Future<void>.delayed(_retry);
    }
    return false;
  }

  static bool _appInFront() {
    final state = WidgetsBinding.instance.lifecycleState;
    return state == null || state == AppLifecycleState.resumed;
  }
}

/// A time limit that counts only the seconds the app is in front.
class _Patience {
  _Patience(int seconds, bool Function() inFront) {
    var left = seconds;
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!inFront() || --left > 0) return;
      timer.cancel();
      _over.complete(false);
    });
  }

  late final Timer _timer;
  final _over = Completer<bool>();

  bool get isOver => _over.isCompleted;

  /// What [answer] says, or false when the time is up first.
  Future<bool> orFalse(Future<bool> answer) => Future.any([answer, _over.future]);

  void stop() => _timer.cancel();
}

/// The door of this app run. With a run record the engine writes its log where the Diagnostics share reads it.
final gameDoorProvider = Provider<GameDoor>(
  (ref) => GameDoor(NewGameSurface(record: ref.read(godotRunStoreProvider)?.dir.path)),
);
