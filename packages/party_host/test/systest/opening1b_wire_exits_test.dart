import 'package:flutter_test/flutter_test.dart';
import 'package:protocol/protocol.dart';

import 'ob_start_card.dart';
import 'opening_support.dart';
import 'systest_support.dart';

/// How long the cases let the clock run after a start, in s: past the opening's first beats, short of its end.
const _beatsS = 3;

/// The old long length plus a margin: the opening must still be up after it, since no card ends by time.
const _pastEndS = openingLongS + 4;

/// opening1b: the opening's messages on every way in and out of `_showOpening` (the broadcaster's exits), and a phone
/// that comes back while it runs. Beside OB8 and OB12 in opening1b_wire_more_test.dart.
void main() {
  systestWidgets('a phone that drops and returns while the opening runs gets the city, then the opening, again', (
    tester,
  ) async {
    final card = await ObStartCard.open(tester, localPlayer: true);
    await startAndSeeOpening(tester);
    await elapseS(tester, _beatsS);
    await card.settle();
    final [first, second] = card.newOnes;
    expect(first.all<OpeningMessage>(), hasLength(1));

    await first.drop();
    await first.reconnect();
    await elapseS(tester, 1);
    await card.settle();

    final openings = first.all<OpeningMessage>();
    expect(openings, hasLength(2), reason: 'the returning phone is told again');
    expect(openings.last.active, isTrue);
    expect(openings.last.seat, openings.first.seat, reason: 'its own spot');
    expect(first.all<CityStateMessage>().length, greaterThan(1), reason: 'and given the city again');
    expect(first.lastBefore<CityStateMessage>(openings.last), isNotNull, reason: 'the city went first');
    expect(second.all<OpeningMessage>(), hasLength(1), reason: 'the phone that stayed is not told twice');
    expect(tester.takeException(), isNull);
  });

  systestWidgets('a Back out of the opening ends it on the phones', (tester) async {
    final card = await ObStartCard.open(tester);
    await startAndSeeOpening(tester);
    await elapseS(tester, _beatsS);
    await card.settle();
    expect(card.newOnes.every((p) => p.last<OpeningMessage>()!.active), isTrue);

    await systemBack(tester);
    await card.settle();
    for (final phone in card.newOnes) {
      expect(phone.last<OpeningMessage>()!.active, isFalse, reason: '${phone.id}: a Back ends it');
      expect(phone.all<OpeningMessage>().where((o) => !o.active), hasLength(1), reason: 'once');
    }
    expect(tester.takeException(), isNull);
  });

  systestWidgets('an opening that runs to its end ends on the phones', (tester) async {
    final card = await ObStartCard.open(tester);
    await startAndSeeOpening(tester);
    await elapseS(tester, _pastEndS);
    await card.settle();
    for (final phone in card.newOnes) {
      expect(phone.last<OpeningMessage>()!.active, isTrue, reason: '${phone.id}: no card ends by time');
    }

    await nextThroughCards(tester);
    await card.settle();

    for (final phone in card.newOnes) {
      expect(phone.all<OpeningMessage>().first.active, isTrue);
      expect(phone.last<OpeningMessage>()!.active, isFalse, reason: '${phone.id}: the end');
    }
    expect(tester.takeException(), isNull);
  });
}
