import 'dart:async';

import 'godot_test.dart';

/// What the swap probe needs from the native side (the GodotTestChannel does it;
/// a test supplies a fake).
abstract class SwapProbeNative {
  Future<String> keepLaunch(String args);
  Future<String> front();
  Future<String> back();
  Future<String> finishGodot();
}

/// Step 0 of the Godot TV host plan: keeps one Godot activity alive and swaps it
/// with Flutter's MainActivity, so the log shows what the TV does. Lines go to
/// logcat (tag flutter) as `KEEPALIVE tick <epochMs> <n>` once per second and
/// `KEEPALIVE step <name> <epochMs>` at each step.
class SwapProbe {
  SwapProbe({required this.native, required this.nowMs, void Function(String)? log}) : log = log ?? _print;

  static void _print(String line) => print(line); // ignore: avoid_print

  static const launchArgs = 'compatibility|--look=tv|--tour=night|--lightsper=2|--headlights=0';
  static const cycles = 10;
  static const settle = Duration(seconds: 15);
  static const swapHold = Duration(seconds: 8);
  static const finalHold = Duration(minutes: 10);

  final SwapProbeNative native;
  final int Function() nowMs;
  final void Function(String) log;

  /// Runs the whole sequence. Returns early (no throw) when the native side
  /// answers "not available".
  Future<void> run() async {
    var n = 0;
    final ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      n++;
      log('KEEPALIVE tick ${nowMs()} $n');
    });
    try {
      if (!await _step('launch', () => native.keepLaunch(launchArgs))) return;
      await Future<void>.delayed(settle);
      for (var i = 1; i <= cycles; i++) {
        if (!await _step('back-$i', native.back)) return;
        await Future<void>.delayed(swapHold);
        if (!await _step('front-$i', native.front)) return;
        await Future<void>.delayed(swapHold);
      }
      if (!await _step('hold-front', native.front)) return;
      await Future<void>.delayed(finalHold);
      if (!await _step('end-back', native.back)) return;
      await _step('finish', native.finishGodot);
    } on Object catch (e) {
      log('KEEPALIVE step error ${nowMs()} $e');
    } finally {
      ticker.cancel();
    }
  }

  /// Logs the step and runs it; false when the native side is not available.
  Future<bool> _step(String name, Future<String> Function() action) async {
    log('KEEPALIVE step $name ${nowMs()}');
    final answer = await action();
    if (answer == godotNotAvailable) {
      log('KEEPALIVE step stopped-not-available ${nowMs()}');
      return false;
    }
    return true;
  }
}
