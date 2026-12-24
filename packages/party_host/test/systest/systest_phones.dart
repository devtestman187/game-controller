/// The two kinds of phone a system test pairs with its host. A part of systest_support.dart, which makes them: tests
/// import that file.
part of 'systest_support.dart';

/// A real, paired phone: a [ControllerClient] that records the vote rounds it is offered.
final class SystestPhone {
  SystestPhone._(this.id, this.client);

  /// The controller (and player) id.
  final String id;

  /// The phone's connection to the host.
  final ControllerClient client;

  /// Every choice round the phone was offered, oldest first.
  final offers = <ChoicesMessage>[];

  /// Every opening and city message the phone was sent, and every choice round, in the order they arrived.
  final arrivals = <Message>[];

  /// The opening messages the phone was sent, oldest first (only a phone that listed [Capability.opening] gets them).
  List<OpeningMessage> get openings => arrivals.whereType<OpeningMessage>().toList();

  /// The city messages the phone was sent, oldest first (only a phone that listed [Capability.city] gets them).
  List<CityStateMessage> get cities => arrivals.whereType<CityStateMessage>().toList();

  /// Votes for the [index]th offered card of the latest round, as a tap on that card does.
  void vote(int index, {bool locked = true}) {
    final offer = offers.last;
    if (index < 0 || index >= offer.cards.length) {
      fail('no card $index in the latest offer; the phone was offered ${_offered()}');
    }
    client.sendChoicePick(ChoicePickMessage(round: offer.round, pick: offer.cards[index].id, locked: locked));
  }

  /// Votes for card [cardId] of [offer], the offer a wait matched, whatever the phone was offered since. Fails, naming
  /// every offer the phone holds, when [offer] lacks the card.
  void voteCard(ChoicesMessage offer, String cardId, {bool locked = true}) {
    if (!offer.cards.any((c) => c.id == cardId)) {
      fail('card $cardId is not in the offer voted on (round ${offer.round}); the phone was offered ${_offered()}');
    }
    client.sendChoicePick(ChoicePickMessage(round: offer.round, pick: cardId, locked: locked));
  }

  /// Every offer the phone holds, oldest first, as `round N: card ids`.
  String _offered() => [for (final o in offers) 'round ${o.round}: ${o.cards.map((c) => c.id).join(', ')}'].join('; ');
}

/// A phone of an old build that lists no [Capability.choices]: raw frames, as the connection tests' WirePhone.
final class SystestOldPhone {
  SystestOldPhone._(this.id, this._channel) {
    _channel.incoming.listen((data) {
      final message = _codec.decode(data);
      if (message != null) fromHost.add(message);
    });
  }

  static const _codec = MessageCodec();

  /// The controller (and player) id.
  final String id;
  final MessageChannel _channel;

  /// Every message the host sent this phone, oldest first.
  final fromHost = <Message>[];
  int _seq = 0;

  void _send(Message message) => _channel.send(_codec.encode(message));

  /// Presses each of [buttons], then lets go.
  void press(Set<ControllerButton> buttons) {
    _send(InputStateMessage(seq: ++_seq, buttons: buttons));
    _send(InputStateMessage(seq: ++_seq));
  }

  /// The labels of the latest game layout the host sent, or null when it sent none.
  Map<ControllerButton, String>? get latestLabels => fromHost.whereType<GameLayoutMessage>().lastOrNull?.labels;
}
