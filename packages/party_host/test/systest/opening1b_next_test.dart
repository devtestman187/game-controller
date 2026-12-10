import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/party_host.dart';

import 'ob_start_card.dart';
import 'opening_support.dart';
import 'systest_support.dart';

/// The opening's card counter ("2 of 4") now showing, or null when no counter is up.
String? _counter() {
  final texts = find.descendant(of: find.byKey(const Key('openingCounter')), matching: find.byType(Text));
  return texts.evaluate().isEmpty ? null : (texts.evaluate().single.widget as Text).data;
}

/// S-guide-cards: a joined phone's Next steps the host's opening, on the real WebSocket with raw frames. Beside the
/// other opening1b wire cases.
void main() {
  systestWidgets('S-guide-cards: four Nexts from a phone of the new build end the opening and open the first stop', (
    tester,
  ) async {
    final card = await ObStartCard.open(tester, newPhones: 1);
    final phone = card.newOnes.single;
    await startAndSeeOpening(tester);
    await card.settle();
    expect(_counter(), '1 of 4');

    for (var i = 2; i <= openingLongCards; i++) {
      phone.sendOpeningNext();
      await card.t.until(() => _counter() == '$i of 4');
    }
    expect(openingScreen, findsOneWidget, reason: 'three Nexts do not end it');

    phone.sendOpeningNext();
    await card.t.until(() => openingScreen.evaluate().isEmpty);
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(milliseconds: 500));
    expectGameOneOpen(tester);
    expect(tester.takeException(), isNull);
  });

  systestWidgets('S-guide-cards: a phone that did not list the opening sends Next and nothing moves', (tester) async {
    final card = await ObStartCard.open(tester, newPhones: 0, oldPhones: 1);
    final phone = card.oldOnes.single;
    await startAndSeeOpening(tester);
    await card.settle();

    for (var i = 0; i < openingLongCards; i++) {
      phone.sendOpeningNext();
      await card.settle();
      await card.settle();
    }
    expect(openingScreen, findsOneWidget, reason: 'the opening is still up');
    expect(_counter(), '1 of 4', reason: 'and still on its first card');
    expect(tester.takeException(), isNull);
  });

  systestWidgets('S-guide-skip: a Skip from a phone of the new build ends the opening, opens game one, is not seen', (
    tester,
  ) async {
    final card = await ObStartCard.open(tester, newPhones: 1);
    final phone = card.newOnes.single;
    await startAndSeeOpening(tester);
    await card.settle();
    expect(_counter(), '1 of 4');

    phone.sendOpeningSkip();
    await card.t.until(() => openingScreen.evaluate().isEmpty);
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(milliseconds: 500));
    expectGameOneOpen(tester);
    expect(card.container.read(prefsProvider).getBool(openingSeenKey), isNot(true), reason: 'a skip is not "seen"');
    expect(tester.takeException(), isNull);
  });

  systestWidgets('S-guide-skip: a phone that did not list the opening sends Skip and nothing changes', (tester) async {
    final card = await ObStartCard.open(tester, newPhones: 0, oldPhones: 1);
    final phone = card.oldOnes.single;
    await startAndSeeOpening(tester);
    await card.settle();

    phone.sendOpeningSkip();
    await card.settle();
    await card.settle();
    expect(openingScreen, findsOneWidget, reason: 'the opening is still up');
    expect(_counter(), '1 of 4', reason: 'and still on its first card');
    expect(tester.takeException(), isNull);
  });
}
