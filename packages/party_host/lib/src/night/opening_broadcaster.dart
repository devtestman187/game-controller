/// Tells the joined phones about the opening of a City Rush night (opening1b): at its start each seated phone that
/// lists `opening` gets its own spot, the night's goal and the start state of the city; a phone that returns while it
/// runs gets them again; and every exit sends the end. The host phone's own player is never sent to.
library;

import 'dart:async';

import 'package:connection/connection.dart';
import 'package:protocol/protocol.dart';

import '../city/city_night.dart';
import 'city_broadcaster.dart';

/// The opening's messages for one night. [start] it when the opening begins and [end] it on every way out.
final class OpeningBroadcaster {
  /// Sends through [server] for [night]; [localIds] are the seats that sit on the host phone itself.
  OpeningBroadcaster({required this.server, required this.night, this.localIds = const {}, this.daylight = false})
    : _cities = CityBroadcaster(server: server, night: night, localIds: localIds);

  /// The broadcaster for [night] on [host], or null when the host is not a server host (no phone can be sent to).
  /// [players] says which seats are the host phone's own; [daylight] is the host's board time for the opening.
  static OpeningBroadcaster? forHost(
    GameHost host,
    List<GamePlayer> players,
    CityNight night, {
    bool daylight = false,
  }) {
    if (host is! ServerGameHost) return null;
    final localIds = {
      for (final p in players)
        if (p.local || p.ownPlayer) p.id,
    };
    return OpeningBroadcaster(server: host.server, night: night, localIds: localIds, daylight: daylight);
  }

  /// Whether the opening's map is a day board, as the host draws it ([comingGameIsDay]); the phones draw the same.
  final bool daylight;

  /// The host the messages go through.
  final HostServer server;

  /// The night whose opening it is.
  final CityNight night;

  /// The seats on the host phone itself, which are never sent to.
  final Set<String> localIds;

  /// The Next presses that arrive from joined phones (each the sending controller's id): only seated phones that
  /// listed `opening` count, and a seat on the host phone itself is never sent to.
  Stream<String> get nexts => server.openingNexts.where((id) => !localIds.contains(id));

  /// The Skip presses that arrive from joined phones (each the sending controller's id): only seated phones that
  /// listed `opening` count, and a seat on the host phone itself is never sent to.
  Stream<String> get skips => server.openingSkips.where((id) => !localIds.contains(id));

  final CityBroadcaster _cities;
  StreamSubscription<void>? _arrivals;
  bool _isEnded = false;

  /// Sends the city and the opening to every seated phone now and again to each that returns. Does nothing twice.
  void start() {
    if (_arrivals != null || _isEnded) return;
    final seats = night.playerIds.where((id) => !localIds.contains(id)).toSet();
    _cities.attach(seats);
    for (final id in seats) {
      _sendOpening(id);
    }
    _arrivals = watchArrivals(server, seats, _sendOpening);
  }

  /// Sends the end to every seated phone and stops. Safe to call on every exit: it sends once.
  void end() {
    if (_isEnded) return;
    _isEnded = true;
    unawaited(_arrivals?.cancel());
    _arrivals = null;
    _cities.dispose();
    for (final id in night.playerIds.where((id) => !localIds.contains(id))) {
      server.send(id, const OpeningMessage.ended());
    }
  }

  void _sendOpening(String id) {
    final seat = night.playerIds.indexOf(id);
    if (seat < 0 || seat > OpeningMessage.maxSeat) return;
    server.send(
      id,
      OpeningMessage(
        active: true,
        seat: seat,
        players: night.startPlayers,
        price: night.rules.tileCost,
        games: night.rules.nightGames,
        daylight: daylight,
      ),
    );
  }
}
