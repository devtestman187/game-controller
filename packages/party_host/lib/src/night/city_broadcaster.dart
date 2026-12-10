/// Sends the City Rush night's map state to the joined phones that list the `city` capability (opening1b): at each
/// stop's start, again before a build round whose state changed (the gate is placed after the stop starts), and to a
/// phone that returns. The state always goes before the choices or the opening it belongs to.
library;

import 'dart:async';
import 'dart:convert';

import 'package:connection/connection.dart';
import 'package:protocol/protocol.dart';

import '../city/city_night.dart';
import '../city/city_night_json.dart';

/// The ids of the controllers that are connected on [server] now.
Set<String> liveIds(HostServer server) => {for (final c in server.snapshot.connected) c.controllerId};

/// Calls [onArrive] with each of [ids] that becomes connected on [server] after this call, once per return. The
/// listener is added when this is called, so one added before another is told first: a caller that must send before a
/// round's own resend subscribes first.
StreamSubscription<void> watchArrivals(HostServer server, Set<String> ids, void Function(String id) onArrive) {
  var live = liveIds(server);
  return server.changes.listen((_) {
    final now = liveIds(server);
    final arrived = now.difference(live);
    live = now;
    for (final id in arrived.where(ids.contains)) {
      onArrive(id);
    }
  });
}

/// The city message of [night] as it stands: the rules' inputs, the gate, the tiles built on each road, every token and
/// every seat's Bolts. Null only if the night does not fit the message's ranges, which a night of 1 to 8 does.
CityStateMessage? cityStateOf(CityNight night) {
  final tokens = [for (final id in night.playerIds) ?night.tokenOf(id)];
  return CityStateMessage.fromPayload({
    'startPlayers': night.startPlayers,
    'kids': night.rules.kidsPreset,
    'roadLength': night.rules.roadLength,
    'gate': gateJson(night.board),
    'tilesBuilt': {for (final t in tokens) t.roadId: night.tilesBuilt(t.playerId)},
    'tokens': [for (final t in tokens) tokenJson(t)],
    'bolts': {for (final t in tokens) t.playerId: night.bolts(t.playerId).clamp(0, CityStateMessage.maxBolts)},
    'roadworks': false,
    'tileCost': night.rules.tileCost,
    'placeBolts': night.rules.placementBolts,
    'saveBonus': night.rules.saveBonus,
  });
}

/// Sends [night]'s city to the phones that list `city`, never to the seats in [localIds] (the host phone's own player
/// takes no opening and no city). Make one for a stop or an opening, [attach] it, and [dispose] it at the end.
final class CityBroadcaster {
  /// Sends through [server] for [night]; [localIds] are the seats that sit on the host phone itself.
  CityBroadcaster({required this.server, required this.night, this.localIds = const {}});

  /// The host the city goes through; it sends only to a phone that listed the capability.
  final HostServer server;

  /// The night whose state is sent.
  final CityNight night;

  /// The seats on the host phone itself, which are never sent to.
  final Set<String> localIds;

  final _lastSent = <String, String>{};
  StreamSubscription<void>? _arrivals;

  /// Sends the city to every seat in [ids] that is connected and lists `city`, then sends it again to each of them
  /// that returns until [dispose].
  void attach(Iterable<String> ids) {
    final seats = ids.toSet();
    sendTo(seats);
    unawaited(_arrivals?.cancel());
    _arrivals = watchArrivals(server, seats, (id) => sendTo([id], force: true));
  }

  /// Sends the city to [ids]; a seat that already has this very state from this broadcaster is skipped unless [force]
  /// (a phone that returned has lost it). Returns nothing: a phone that is away or lists no `city` is skipped.
  void sendTo(Iterable<String> ids, {bool force = false}) {
    final city = cityStateOf(night);
    if (city == null) return;
    final key = jsonEncode(city.toPayload());
    for (final id in ids) {
      if (localIds.contains(id) || (!force && _lastSent[id] == key)) continue;
      if (server.send(id, city)) _lastSent[id] = key;
    }
  }

  /// Stops watching for returns.
  void dispose() {
    unawaited(_arrivals?.cancel());
    _arrivals = null;
  }
}
