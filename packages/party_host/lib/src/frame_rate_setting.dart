import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'look_providers.dart';

/// The pref key of the frame-time readout switch, kept with the look's settings on this device.
const showFrameRateKey = 'look.showFrameRate';

/// Whether the City map shows its frame times (avg, p95, dropped) in a corner: off by default, saved on this
/// device. It is for checking map frame times on any host.
final showFrameRateProvider = NotifierProvider<ShowFrameRateNotifier, bool>(ShowFrameRateNotifier.new);

/// Loads the readout switch from the look's prefs, and saves each change.
class ShowFrameRateNotifier extends Notifier<bool> {
  @override
  bool build() => ref.watch(lookPrefsProvider).getBool(showFrameRateKey) ?? false;

  /// Turns the readout on or off.
  void set(bool show) {
    state = show;
    unawaited(ref.read(lookPrefsProvider).setBool(showFrameRateKey, show));
  }
}
