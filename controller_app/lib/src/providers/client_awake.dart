import 'dart:async';

import 'package:connection/connection.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:party_host/party_host.dart' as party;

import '../host/hosting.dart';
import '../providers.dart';

/// How long a phone that is joined to a TV keeps its screen on after the link
/// drops: a short Wi-Fi drop does not dim the phone, and the link retries on its
/// own. Past this the screen sleeps as any other phone's would.
const Duration kClientAwakeWindow = Duration(seconds: 60);

/// True while this phone holds the screen on because it is joined to a TV (owner
/// 1A): a phone that pairs a TV must not dim or lock, or the game pauses. Watched
/// once from the app root, so it lives as long as the app.
final clientKeepAwakeProvider = NotifierProvider<ClientKeepAwakeNotifier, bool>(ClientKeepAwakeNotifier.new);

/// Holds the screen while the phone is connected, and for [kClientAwakeWindow]
/// after a drop; any other status releases it at once. While this phone hosts,
/// the host's rule (party_host keep_awake.dart) owns the screen, so this does
/// nothing and never turns the screen off.
class ClientKeepAwakeNotifier extends Notifier<bool> {
  Timer? _window;

  /// Whether this rule holds the screen now: the state, read again where a
  /// provider may not be read (its dispose).
  bool _held = false;

  /// Whether this phone hosts, as it was at the last [_apply]. Kept because a
  /// provider may not be read in its dispose. A stop changes the client's status
  /// (the TV client comes back), so the next [_apply] sees it.
  bool _hosted = false;

  /// The app builds this at launch, before any TV is joined, so the first status
  /// it sees is idle and the screen starts released.
  @override
  bool build() {
    final awake = ref.read(party.screenAwakeProvider);
    ref.listen(clientStateProvider.select((s) => s.status), (_, next) => _apply(next));
    ref.listen(hostingProvider, (_, _) => _apply(ref.read(clientStateProvider).status));
    ref.onDispose(() {
      _window?.cancel();
      if (_held && !_hosted) unawaited(awake.set(false));
    });
    return false;
  }

  void _apply(ClientStatus status) {
    _window?.cancel();
    _window = null;
    _hosted = ref.read(hostingProvider)?.live ?? false;
    if (_hosted) return;
    switch (status) {
      case ClientStatus.connected:
        _hold(true);
      case ClientStatus.reconnecting:
        // Only a screen that is held keeps its window; a phone that was not
        // joined has nothing to keep on.
        if (_held) _window = Timer(kClientAwakeWindow, _windowEnded);
      case ClientStatus.idle:
      case ClientStatus.connecting:
      case ClientStatus.waitingForCode:
      case ClientStatus.pairing:
      case ClientStatus.failed:
        _hold(false);
    }
  }

  void _windowEnded() {
    _window = null;
    _hold(false);
  }

  void _hold(bool on) {
    if (_held == on) return;
    _held = on;
    state = on;
    unawaited(ref.read(party.screenAwakeProvider).set(on));
  }
}
