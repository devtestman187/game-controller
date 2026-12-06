import 'dart:async';

import 'package:connection/connection.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:party_host/party_host.dart' show CitySnapshot, citySnapshotOfMessage;

import '../providers.dart';

/// The city map the host sent this phone (opening1b), as the snapshot the board draws, or null when it holds none. Each
/// city message replaces it; one that cannot be a snapshot leaves none, so an old city never stands in for it. Cleared
/// on a dropped link, on the host going away and at the night's end, so a leftover city never pairs with a new shop
/// block: the host sends the city again before the choices it belongs to.
final cityProvider = NotifierProvider<CityNotifier, CitySnapshot?>(CityNotifier.new);

/// Holds the city of [cityProvider].
class CityNotifier extends Notifier<CitySnapshot?> {
  @override
  CitySnapshot? build() {
    final client = ref.watch(clientProvider);
    final subs = [
      client.cities.listen((message) => state = citySnapshotOfMessage(message)),
      client.nightEnds.listen((_) => state = null),
      client.view.listen((event) {
        if (event is HostAway) state = null;
      }),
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
