import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers.dart';

/// How many games the night has, as the host last said in an opening (opening1b), or null when this phone has not heard
/// it: a phone that joined after the opening, or came back mid-night, shows the game without the total. Kept while
/// the night runs, so the stop's "After game 2 of 5" can say the total; cleared at the night's end and on a dropped
/// link, so a leftover total never stands in for another night's.
final nightGamesProvider = NotifierProvider<NightGamesNotifier, int?>(NightGamesNotifier.new);

/// Holds the total of [nightGamesProvider].
class NightGamesNotifier extends Notifier<int?> {
  @override
  int? build() {
    final client = ref.watch(clientProvider);
    final subs = [
      client.openings.listen((message) {
        if (message.active) state = message.games;
      }),
      client.nightEnds.listen((_) => state = null),
    ];
    ref.onDispose(() {
      for (final sub in subs) {
        unawaited(sub.cancel());
      }
    });
    ref.listen(clientStateProvider, (previous, next) {
      if (!next.isConnected) state = null;
    });
    return null;
  }
}
