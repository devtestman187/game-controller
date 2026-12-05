import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'prefs.dart';

/// The pref key that is true once the long opening ran to its end on this device.
const openingLongSeenKey = 'opening.longSeen';

/// The pref key of the "Show the intro" switch on the night setup screen.
const showIntroPrefKey = 'opening.showIntro';

/// Whether the long opening has run to its end on this device. A skip does not count, so a host who skipped it sees
/// it again. Saved on this device.
final openingLongSeenProvider = NotifierProvider<OpeningLongSeenNotifier, bool>(OpeningLongSeenNotifier.new);

/// Loads the seen flag from the prefs, and saves each change.
class OpeningLongSeenNotifier extends Notifier<bool> {
  @override
  bool build() => ref.watch(prefsProvider).getBool(openingLongSeenKey) ?? false;

  /// Sets the flag.
  void set(bool seen) {
    state = seen;
    unawaited(ref.read(prefsProvider).setBool(openingLongSeenKey, seen));
  }
}

/// Whether "Show the intro" is on: the long opening plays at the next start even if it has been seen. Off by default.
final showIntroProvider = NotifierProvider<ShowIntroNotifier, bool>(ShowIntroNotifier.new);

/// Loads the switch from the prefs, and saves each change.
class ShowIntroNotifier extends Notifier<bool> {
  @override
  bool build() => ref.watch(prefsProvider).getBool(showIntroPrefKey) ?? false;

  /// Turns the switch on or off.
  void set(bool show) {
    state = show;
    unawaited(ref.read(prefsProvider).setBool(showIntroPrefKey, show));
  }
}

/// Whether the next opening is the long one: until it has run to its end once, or whenever the switch is on.
final openingIsLongProvider = Provider<bool>(
  (ref) => !ref.watch(openingLongSeenProvider) || ref.watch(showIntroProvider),
);
