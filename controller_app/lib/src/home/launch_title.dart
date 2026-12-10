import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:party_host/party_host.dart' as party;

/// The least time the title stays up at a launch (startseq slice 3). A launch whose reconnect takes longer keeps the
/// title for that long. A zero minimum means no title beat at all, which is how the shared test harness runs; the
/// tests about the beat put the real value back.
final launchTitleMinimum = Provider<Duration>((ref) => const Duration(milliseconds: 800));

/// How long the title takes to fade in from the splash color, and to fade out to the pad.
const launchTitleFadeIn = Duration(milliseconds: 200);
const launchTitleFadeOut = Duration(milliseconds: 300);

/// The native splash's one plain color (both looks): the day grass green the city shows along its bottom edge. The
/// Android and iOS splash files carry the same value.
const launchSplashColor = party.CityDayPalette.grassLight;

/// The state of one launch's title beat: the title is up from the first frame, the minimum passes (or a tap skips
/// it), and then it fades away or the Home route covers it.
class LaunchBeat extends ChangeNotifier {
  /// Starts the beat: the title is shown, and [minimum] begins to run.
  LaunchBeat(Duration minimum) {
    _timer = Timer(minimum, skip);
  }

  Timer? _timer;
  Timer? _fadeTimer;
  final _held = Completer<void>();
  bool _shown = true;
  bool _leaving = false;
  Duration _fade = Duration.zero;

  /// Whether the title layer is in the tree.
  bool get shown => _shown;

  /// Whether the title is fading out.
  bool get leaving => _leaving;

  /// How long the fade out takes.
  Duration get fade => _fade;

  /// Completes when the minimum has passed or a tap skipped it.
  Future<void> get held => _held.future;

  /// Ends the minimum now (a tap on the title). The route choice still waits for the reconnect.
  void skip() {
    _timer?.cancel();
    if (!_held.isCompleted) _held.complete();
  }

  /// Takes the title away at once: a route covers it.
  void end() {
    skip();
    _fadeTimer?.cancel();
    if (!_shown) return;
    _shown = false;
    notifyListeners();
  }

  /// Fades the title over [duration], then removes it. Completes when it is gone.
  Future<void> fadeOut(Duration duration) {
    if (duration == Duration.zero) {
      end();
      return Future<void>.value();
    }
    final done = Completer<void>();
    _fade = duration;
    _leaving = true;
    notifyListeners();
    _fadeTimer = Timer(duration, () {
      end();
      done.complete();
    });
    return done.future;
  }

  @override
  void dispose() {
    _timer?.cancel();
    _fadeTimer?.cancel();
    super.dispose();
  }
}

/// The title over the pad while a launch's [beat] runs: the splash color, with the intro scene fading in over it.
/// A tap skips the minimum.
class LaunchTitleLayer extends StatelessWidget {
  const LaunchTitleLayer({required this.beat, super.key});

  final LaunchBeat beat;

  @override
  Widget build(BuildContext context) {
    final calm = MediaQuery.disableAnimationsOf(context);
    return ListenableBuilder(
      listenable: beat,
      builder: (context, _) {
        if (!beat.shown) return const SizedBox.shrink();
        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: beat.skip,
          child: AnimatedOpacity(
            opacity: beat.leaving ? 0 : 1,
            duration: beat.fade,
            child: Stack(
              fit: StackFit.expand,
              children: [
                const ColoredBox(color: launchSplashColor),
                TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0, end: 1),
                  duration: calm ? Duration.zero : launchTitleFadeIn,
                  builder: (context, opacity, child) => Opacity(opacity: opacity, child: child),
                  child: const party.TitleScene(stage: party.TitleStage.intro, music: false),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
