import 'package:flutter/material.dart';
import 'package:party_host/party_host.dart' show PhoneText, ToyCard, ToyLookScope, choiceCardLabel;
import 'package:protocol/protocol.dart';

import '../providers.dart';

// choiceCardLabel moved to party_host with the map shop; the plain choices screen still takes it from here.
export 'package:party_host/party_host.dart' show choiceCardLabel;

/// What the round gave the player, once the host ended it (M17 phone1b): the card they got, the card chosen
/// for them, or "No choice".
class ChoicesResult extends StatelessWidget {
  const ChoicesResult({super.key, required this.state, required this.end});

  final ChoicesState state;
  final ChoicesEndMessage end;

  @override
  Widget build(BuildContext context) {
    final look = ToyLookScope.of(context);
    final result = end.result;
    final card = result == null ? null : state.message.cards.where((c) => c.id == result).firstOrNull;
    // A result that names no card of this round is shown as no choice, never as a raw id.
    final label = card == null ? null : choiceCardLabel(card, end.count);
    final text = label == null
        ? PhoneText.choicesNoChoice
        : end.byDefault
        ? PhoneText.choicesChosenForYou(label)
        : PhoneText.choicesYouGot(label);
    return ToyCard(
      key: const Key('choicesResult'),
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: look.type.title.copyWith(color: look.colors.ink),
      ),
    );
  }
}
