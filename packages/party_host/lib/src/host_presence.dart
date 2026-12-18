import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'host_service.dart';

/// True from the moment the host app is hidden until it's shown again
/// (m12 §2.10). The screens pause the game then, as they do for an open
/// pause menu, without showing it.
///
/// The phone app overrides it with its [HostPresence.away]; the default never
/// goes away, so the TV never pauses this way.
final hostAwayProvider = Provider<ValueListenable<bool>>((ref) => const NeverAway());

/// Whether the Godot map home is in front right now. While it is, the app reports hidden (Godot's activity has the
/// window) but the host is present: the presence, the stats, the controller screen and the music treat it as shown.
/// A hosting app overrides it with its `GodotMapHome.godotInFront`; the default is never in front.
final hostGodotInFrontProvider = Provider<bool Function()>((ref) => _neverInFront);

bool _neverInFront() => false;

/// Pauses the game while the host app is hidden, and ends the round when it
/// stays hidden longer than [graceS] and one is playing (m12 §2.10). The host's game host hears
/// both events through its `hostAway`, so the phones that show the game can
/// say it's waiting for the host.
///
/// The shell drives it from the app's lifecycle (`hidden` when the app goes
/// to the background or the screen locks, `shown` when it comes back), and
/// supplies [onAbandon], which ends the round that is playing, if any (see
/// `abandonRound`).
class HostPresence {
  /// [nowMs] is the clock the hidden time is measured on; [graceS] is how
  /// long the app may stay hidden before the round is abandoned (30 s).
  HostPresence({
    required this.host,
    required this.onAbandon,
    int Function()? nowMs,
    this.graceS = 30,
    this.godotInFront,
  }) : _nowMs = nowMs ?? _monotonicMs;

  /// True while the Godot map home is in front (a `GodotMapHome.godotInFront`
  /// getter fits). The host counts as present then: no away report, no
  /// server restart, no abandon. Null means Godot is never in front.
  final bool Function()? godotInFront;

  /// The host whose server and advertising [shown] restarts.
  final HostService host;

  /// Ends the round the host lost sight of for longer than [graceS]. True when
  /// a round was ended, false when nothing was playing (the results, a menu).
  final bool Function() onAbandon;

  /// How long the app may stay hidden and still keep the round, in s.
  final int graceS;

  final int Function() _nowMs;
  final _away = ValueNotifier<bool>(false);
  int? _hiddenAtMs;
  bool _disposed = false;

  /// True from the moment the app is hidden until it's shown again.
  ValueListenable<bool> get away => _away;

  /// The app went to the background or the screen locked.
  void hidden() {
    if (_disposed || _hiddenAtMs != null) return;
    // Godot in front: the host is present, so nothing starts. A later real
    // hide starts its own grace period.
    if (godotInFront?.call() ?? false) return;
    // One period until it's shown: a second report of the same background
    // doesn't restart the grace period.
    _hiddenAtMs = _nowMs();
    _away.value = true;
    // A phone that shows the game can say "Waiting for the host" and count
    // down to the round's end (m12 §2.10); one it doesn't show sends nothing.
    host.gameHost.hostAway(graceS);
  }

  /// The app is back: restarts what the system stopped, then unpauses. Hidden
  /// for longer than [graceS], the round that is playing is abandoned first.
  /// The phones always hear that the host is back, so a phone that waited for
  /// the host never stays on its wait card.
  Future<void> shown() async {
    final at = _hiddenAtMs;
    if (_disposed || at == null) return;
    final awayMs = _nowMs() - at;
    _hiddenAtMs = null;
    // Godot came to the front during the away period: no restart, no abandon;
    // just tell the phones the host is back.
    if (godotInFront?.call() ?? false) {
      host.gameHost.hostAway(null);
      _away.value = false;
      return;
    }
    // The server and the advertising come back first, while the game is
    // still paused, so a phone can reconnect before the pause ends.
    await host.resume();
    if (_disposed) return;
    // Too long away: a round that is playing ends without running another
    // step. Either way the phones that show it hear that the host is back
    // (m12 §2.10).
    if (awayMs > graceS * Duration.millisecondsPerSecond) onAbandon();
    host.gameHost.hostAway(null);
    _away.value = false;
  }

  /// Stops listening: after it, [hidden] and [shown] do nothing. Calling it
  /// again does nothing.
  void dispose() {
    if (_disposed) return;
    _disposed = true;
    _hiddenAtMs = null;
    _away.dispose();
  }
}

/// The clock [HostPresence] measures a hidden period on when the shell passes
/// none: monotonic, so a clock change while hidden can't lengthen it.
final _clock = Stopwatch()..start();

int _monotonicMs() => _clock.elapsedMilliseconds;

/// A host that never goes away: [hostAwayProvider]'s value before an app has
/// a host of its own.
final class NeverAway implements ValueListenable<bool> {
  const NeverAway();

  @override
  bool get value => false;

  @override
  void addListener(VoidCallback listener) {}

  @override
  void removeListener(VoidCallback listener) {}
}
