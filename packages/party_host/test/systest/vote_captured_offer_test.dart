import 'package:flutter_test/flutter_test.dart';
import 'package:protocol/protocol.dart';

import 'systest_support.dart';

const _round = 3;

ChoicesMessage _offer(int round, List<String> ids) => ChoicesMessage(
  round: round,
  title: 'Offer',
  cards: [for (final id in ids) ChoiceCard(id: id, title: id)],
  endsInMs: 10000,
);

void main() {
  // The wait sees an offer that holds the card; the vote must go to that offer. An offer that lands between the wait and
  // the vote (the test appends one by hand, at that instant) must not move the vote or break it.
  systestWidgets('a vote goes to the offer the wait matched, not to an offer that landed after it', (tester) async {
    final t = await openSystest(tester);
    final phone = await t.addPhone('phone-1');
    final picks = <ChoicePickMessage>[];
    final sub = t.server.messages.listen((m) {
      final message = m.message;
      if (message is ChoicePickMessage) picks.add(message);
    });
    addTearDown(sub.cancel);

    phone.offers.add(_offer(_round, ['build', 'save']));
    await t.voteWhenOffered(
      phone,
      _round,
      'save',
      afterMatch: () => phone.offers.add(_offer(_round, ['gate:rival-1', 'gate:rival-2'])),
    );
    await t.until(() => picks.isNotEmpty);

    expect(picks.single.round, _round);
    expect(picks.single.pick, 'save');
  });

  systestWidgets('a vote for a card the offer lacks fails with the rounds and card ids of every offer', (tester) async {
    final t = await openSystest(tester);
    final phone = await t.addPhone('phone-1');
    phone.offers
      ..add(_offer(2, ['build', 'save']))
      ..add(_offer(_round, ['gate:rival-1', 'gate:rival-2']));

    Object? failure;
    try {
      phone.voteCard(phone.offers.last, 'save');
    } catch (error) {
      failure = error;
    }

    expect(failure, isA<TestFailure>(), reason: 'a described failure, not a RangeError');
    final text = (failure! as TestFailure).message!;
    expect(text, contains('round 2: build, save'));
    expect(text, contains('round 3: gate:rival-1, gate:rival-2'));
    expect(text, contains('save'));
  });
}
