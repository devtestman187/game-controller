import 'dart:async';

import 'package:connection/connection.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:protocol/protocol.dart';

import '../providers.dart';

/// How long an opening message stays on the phone without a newer one, in ms (opening1b, spec section 8): the longest
/// opening runs 20 s, so a phone that missed the end does not hold the picture for ever.
const openingLimitMs = 30000;

/// The opening of a City Rush night as the host sent it to this phone (opening1b), or null when none shows: the phone's
/// own spot, the player count, the price and the games. Set on `active` true. Cleared on `active` false, on any choices
/// or view message (the night went on), on a dropped link, on the host going away, and [openingLimitMs] after it was
/// set; a message that arrives again (a phone that returned) sets it again and restarts the limit.
final openingProvider = NotifierProvider<OpeningNotifier, OpeningMessage?>(OpeningNotifier.new);

/// Holds the opening of [openingProvider].
class OpeningNotifier extends Notifier<OpeningMessage?> {
  Timer? _limit;

  @override
  OpeningMessage? build() {
    final client = ref.watch(clientProvider);
    final subs = [
      client.openings.listen(_onOpening),
      client.choices.listen((_) => _clear()),
      client.view.listen((event) {
        switch (event) {
          case ViewStarted() || HostAway():
            _clear();
          case ViewEnded() || ViewFrame() || HostBack() || PlayerAway() || PlayerBack():
            break;
        }
      }),
    ];
    ref.onDispose(() {
      _limit?.cancel();
      for (final sub in subs) {
        unawaited(sub.cancel());
      }
    });
    ref.listen(clientStateProvider, (previous, next) {
      if (!next.isConnected) _clear();
    });
    return null;
  }

  void _clear() {
    _limit?.cancel();
    _limit = null;
    state = null;
  }

  void _onOpening(OpeningMessage message) {
    if (!message.active) return _clear();
    _limit?.cancel();
    _limit = Timer(const Duration(milliseconds: openingLimitMs), _clear);
    state = message;
  }
}
