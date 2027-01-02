import 'dart:async';

import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:godot_host/godot_host.dart';
import 'package:godot_host/new_game.dart';
import 'package:party_host/party_host.dart' as party;
import 'package:path_provider/path_provider.dart';
import 'package:protocol/protocol.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../app_info.dart';
import '../host/phone_host_setup.dart';
import '../providers.dart';
import 'app_link.dart';

/// What the app shows after [GameDoor.open].
enum DoorEnd {
  newGame,
  oldGame,
  notStarted,

  /// The engine runs but drew nothing in time. Nothing can end it, so the old game would play under its sound.
  neverDrew,
}

/// Opens the new game from the app's first page: behind a cover, as the engine's first start holds the whole app up for
/// seconds, and with the crash reporter's hang watch paused for that time.
class GameDoor {
  GameDoor(
    this._surface, {
    this._pauseHangWatch = party.pauseAppHangTracking,
    this._resumeHangWatch = party.resumeAppHangTracking,
    this._inFront = _appInFront,
    this._link,
  });

  /// The app's side of the new game's data sharing; none in a test that has no use for it.
  final AppLink? _link;

  /// How long the app may take to get a window, and then, counted anew, the engine to draw, while the app is in front:
  /// far more than the slowest start seen (5.6 s, the old map on an iPhone). The start itself has no limit, as nothing
  /// could end it: an engine that holds up the app's main thread for good holds up this clock and the cover too, and
  /// only closing the app ends that.
  static const limitS = 30;

  /// Between two tries while the app has no window yet.
  static const _retry = Duration(milliseconds: 250);

  final NewGameSurface _surface;
  final Future<void> Function() _pauseHangWatch;
  final Future<void> Function() _resumeHangWatch;
  final bool Function() _inFront;

  /// Never throws. Called once: the engine starts once in a run of the app.
  Future<DoorEnd> open() async {
    if (await _surface.opensOldGame()) {
      await _link?.oldGame();
      return DoorEnd.oldGame;
    }
    var end = DoorEnd.notStarted;
    try {
      await _link?.start();
      if (await _startCovered()) end = await _bringFront();
    } on Object catch (_) {
      // The page that says it did not start is the answer to every error here.
    } finally {
      if (end != DoorEnd.newGame) await _surface.back();
      await _surface.uncover();
      await _resumeHangWatch();
      if (end == DoorEnd.notStarted) await _link?.oldGame();
    }
    return end;
  }

  /// Whether the engine runs, started under the cover.
  Future<bool> _startCovered() async {
    final patience = _Patience(limitS, _inFront);
    try {
      if (!await _until(patience, _surface.cover)) return false;
      await _pauseHangWatch();
      var start = GameStart.noWindow;
      await _until(patience, () async => (start = await _surface.open()) != GameStart.noWindow);
      return start == GameStart.started;
    } finally {
      patience.stop();
    }
  }

  /// The game comes over the app once it has drawn. Its time begins here, however long the start took.
  Future<DoorEnd> _bringFront() async {
    final patience = _Patience(limitS, _inFront);
    try {
      if (!await patience.orFalse(_surface.drawn())) {
        // A no before the time is up is the phone's own: no engine runs.
        return patience.isOver ? DoorEnd.neverDrew : DoorEnd.notStarted;
      }
      await _surface.front();
      return DoorEnd.newGame;
    } finally {
      patience.stop();
    }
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

/// `--dart-define=NEW_GAME_FAILS=true`, in a debug build alone: the phone starts no engine, so that the page that says so
/// can be looked at.
bool get newGameFails => kDebugMode && const bool.fromEnvironment('NEW_GAME_FAILS');

/// The door of this app run. With a run record the engine writes its log where the Diagnostics share reads it.
final gameDoorProvider = Provider<GameDoor>(
  (ref) => GameDoor(
    NewGameSurface(record: ref.read(godotRunStoreProvider)?.dir.path, test: newGameFails ? 'noready' : null),
    link: ref.read(appLinkProvider),
  ),
);

/// Reads nothing until it is used, so that it costs an old game nothing.
final appLinkProvider = Provider<AppLink>((ref) {
  final link = AppLink(
    folder: getApplicationDocumentsDirectory,
    facts: () async {
      final details = await ref.read(deviceDetailsProvider.future);
      return AppFacts(
        kind: ref.read(isTabletProvider) ? DeviceInfo.tablet : DeviceInfo.phone,
        model: details.model,
        os: details.os,
        screen: _screenPixels(),
        id: ref.read(identityProvider).controllerId,
      );
    },
    status: () => ref.read(deviceStatusSourceProvider).read(),
    reporter: () => ref.read(party.crashReporterProvider),
    oldYes: () => oldAppCrashYes(ref.read(prefsProvider)),
    log: (line) => ref.read(logProvider).add('new game', line),
    dsn: sentryDsn,
    project: firestoreProject,
    apiKey: firestoreApiKey,
    version: appVersion,
    build: buildNumber,
  );
  ref.onDispose(link.stop);
  return link;
});

/// Whether the old app has a yes to today's crash words. [party.crashConsentKey] changes with the words, so a yes
/// to older ones does not count.
bool oldAppCrashYes(SharedPreferences prefs) => prefs.getBool(party.crashConsentKey) == true;

String? _screenPixels() {
  final size = WidgetsBinding.instance.platformDispatcher.displays.firstOrNull?.size;
  if (size == null || size.isEmpty) return null;
  return '${size.longestSide.round()}x${size.shortestSide.round()}';
}
