import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/party_host.dart' show CityMapView;
import 'package:protocol/protocol.dart';

import 'support/ob1b_rig.dart';

const _opening = OpeningMessage(active: true, seat: 0, players: 2, price: 3, games: 5);

/// The joined phone's Next button on the opening (polish B1b): one tap, one send, and the cards and map stay whole.
void main() {
  for (final entry in ob1bSizes.entries) {
    group('at ${entry.key}', () {
      testWidgets('no button shows while no opening is set', (tester) async {
        final app = await pumpOb1b(tester, entry.value);
        app.client.city(ob1bCity(ob1bMe(tester)));
        await tester.pump();
        expect(find.byKey(const Key('openingNext')), findsNothing);
        expect(tester.takeException(), isNull);
      });

      testWidgets('Next shows with the cards and the map, and each tap sends once', (tester) async {
        final app = await pumpOb1b(tester, entry.value);
        app.client.city(ob1bCity(ob1bMe(tester)));
        app.client.opening(_opening);
        await tester.pump();
        await tester.pump();
        final next = find.byKey(const Key('openingNext'));
        expect(next, findsOneWidget);
        expect(find.descendant(of: next, matching: find.text('Next')), findsOneWidget);
        expect(tester.getSize(next).height, greaterThanOrEqualTo(48));
        expect(find.byKey(const Key('openingSpot')), findsOneWidget);
        expect(find.byKey(const Key('openingGoal')), findsOneWidget);
        expect(find.byType(CityMapView), findsOneWidget);
        expect(app.client.openingNexts, 0);
        await tester.tap(next);
        await tester.pump();
        expect(app.client.openingNexts, 1);
        await tester.tap(next);
        await tester.pump();
        expect(app.client.openingNexts, 2);
        expect(tester.takeException(), isNull);
      });
    });
  }
}
