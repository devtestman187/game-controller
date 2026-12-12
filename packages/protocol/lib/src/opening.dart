part of 'messages.dart';

/// Controller → host (polish B1, needs [Capability.opening]): the player taps Next on the opening's guide cards. It
/// carries no fields; the host knows who sent it. A host that did not list the capability, or an older one, ignores it.
final class OpeningNextMessage extends Message {
  const OpeningNextMessage();

  static const String wireType = 'openingNext';

  @override
  String get type => wireType;

  @override
  Map<String, Object?> toPayload() => const {};

  /// The message [p] holds. Any extra field is ignored.
  static OpeningNextMessage fromPayload(Map<String, Object?> p) => const OpeningNextMessage();
}

/// Controller → host (polish F1, needs [Capability.opening]): the player taps Skip on the opening's guide. It carries
/// no fields; the host knows who sent it. A host that did not list the capability, or an older one, ignores it.
final class OpeningSkipMessage extends Message {
  const OpeningSkipMessage();

  static const String wireType = 'openingSkip';

  @override
  String get type => wireType;

  @override
  Map<String, Object?> toPayload() => const {};

  /// The message [p] holds. Any extra field is ignored.
  static OpeningSkipMessage fromPayload(Map<String, Object?> p) => const OpeningSkipMessage();
}

/// Host → controller (opening1b, needs [Capability.opening]): the opening of a City Rush night is on, or over. An
/// active one tells the phone its own spot and the night's goal for the opening frame; [OpeningMessage.ended] ends it.
///
/// A malformed message decodes to null (ignored), never to an error: a joined phone must not lose its link over a
/// picture. The phone also clears it on any round, view or choices message, on a disconnect and after 30 s.
final class OpeningMessage extends Message {
  /// An opening that is on: the phone's [seat] (0 to [maxSeat]), the night's [players] (1 to [maxPlayers]), the
  /// Build [price] in Bolts (1 to [maxPrice]) and the night's [games] (1 to [maxGames]).
  const OpeningMessage({
    required this.active,
    required this.seat,
    required this.players,
    required this.price,
    required this.games,
    this.daylight = false,
  });

  /// The opening is over; it is written as `{"active":false}` and the other fields mean nothing.
  const OpeningMessage.ended() : active = false, seat = 0, players = 1, price = 1, games = 1, daylight = false;

  static const String wireType = 'opening';

  /// The highest seat number, from 0.
  static const int maxSeat = 7;

  /// The most players a night has.
  static const int maxPlayers = 8;

  /// The most a Build costs, in Bolts.
  static const int maxPrice = 9;

  /// The most games a night has.
  static const int maxGames = 9;

  /// Whether the opening is on.
  final bool active;

  /// The phone's own spot, from 0.
  final int seat;

  /// How many players the night has.
  final int players;

  /// What one Build costs, in Bolts.
  final int price;

  /// How many games the night has.
  final int games;

  /// Whether the map of the opening is drawn as a day board (the coming game's board time, as the host draws it). It is
  /// optional on the wire: a message without it, or with a value that is not a bool, means night.
  final bool daylight;

  @override
  String get type => wireType;

  @override
  Map<String, Object?> toPayload() => active
      ? {'active': true, 'seat': seat, 'players': players, 'price': price, 'games': games, 'daylight': daylight}
      : {'active': false};

  /// The message [p] holds, or null when it is not a usable one. Never throws.
  static OpeningMessage? fromPayload(Map<String, Object?> p) {
    try {
      final active = p['active'];
      if (active is! bool) return null;
      if (!active) return const OpeningMessage.ended();
      final seat = _intIn(p['seat'], 0, maxSeat);
      final players = _intIn(p['players'], 1, maxPlayers);
      final price = _intIn(p['price'], 1, maxPrice);
      final games = _intIn(p['games'], 1, maxGames);
      if (seat == null || players == null || price == null || games == null) return null;
      final daylight = p['daylight'];
      return OpeningMessage(
        active: true,
        seat: seat,
        players: players,
        price: price,
        games: games,
        daylight: daylight is bool && daylight,
      );
    } on Object {
      return null;
    }
  }
}
