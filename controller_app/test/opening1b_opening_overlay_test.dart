import 'package:controller/src/providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/party_host.dart' show CityMapView;
import 'package:protocol/protocol.dart';

import 'support/ob1b_rig.dart';

OpeningMessage _opening({int players = 2}) =>
    OpeningMessage(active: true, seat: 0, players: players, price: 3, games: 5);

/// The joined phone's opening frame (opening1b B4, OB4 on the screen): the spot card, the goal card and the city with the
/// player's own road lit, under today's top bar, with Next and Skip.
void main() {
  for (final entry in ob1bSizes.entries) {
    group('at ${entry.key}', () {
      testWidgets('nothing shows while no opening is set', (tester) async {
        final app = await pumpOb1b(tester, entry.value);
        app.client.city(ob1bCity(ob1bMe(tester)));
        await tester.pump();
        expect(find.byKey(const Key('openingOverlay')), findsNothing);
        expect(tester.takeException(), isNull);
      });

      testWidgets('the spot card, the goal card and the map show, with Skip', (tester) async {
        final app = await pumpOb1b(tester, entry.value);
        app.client.city(ob1bCity(ob1bMe(tester)));
        app.client.opening(_opening());
        await tester.pump();
        await tester.pump();
        expect(find.byKey(const Key('openingOverlay')), findsOneWidget);
        final spot = find.byKey(const Key('openingSpot'));
        expect(find.descendant(of: spot, matching: find.text(ob1bName(tester))), findsOneWidget);
        expect(find.descendant(of: spot, matching: find.text('Your spot:')), findsOneWidget);
        expect(find.descendant(of: spot, matching: find.text('Cog Hill')), findsOneWidget);
        final goal = find.byKey(const Key('openingGoal'));
        expect(find.descendant(of: goal, matching: find.text('Build your road.')), findsOneWidget);
        expect(
          find.descendant(of: goal, matching: find.text('Closest to the Plaza after 5 games wins.')),
          findsOneWidget,
        );
        expect(find.byKey(const Key('openingMap')), findsOneWidget);
        final map = tester.widget<CityMapView>(find.byType(CityMapView));
        expect(map.snapshot.tokens.map((t) => t.playerId), [ob1bMe(tester)], reason: 'only this phone\'s token');
        expect(map.opening!.litProgress, 1, reason: 'the own road is lit');
        expect(find.byKey(const Key('openingSkip')), findsOneWidget, reason: 'the Skip button sits beside Next');
        expect(find.byKey(const Key('floatingDots')), findsOneWidget, reason: 'the corner\'s three dots stay');
        expect(tester.takeException(), isNull);
      });

      testWidgets('a night of one player reads the solo goal', (tester) async {
        final app = await pumpOb1b(tester, entry.value);
        app.client.city(ob1bCity(ob1bMe(tester), players: 1));
        app.client.opening(_opening(players: 1));
        await tester.pump();
        await tester.pump();
        expect(find.text('Reach the Plaza in 5 games.'), findsOneWidget);
        expect(find.textContaining('Closest'), findsNothing);
        expect(tester.takeException(), isNull);
      });

      testWidgets('active false and a choices round each clear it', (tester) async {
        final app = await pumpOb1b(tester, entry.value);
        app.client.city(ob1bCity(ob1bMe(tester)));
        app.client.opening(_opening());
        await tester.pump();
        await tester.pump();
        expect(find.byKey(const Key('openingOverlay')), findsOneWidget);

        app.client.opening(const OpeningMessage.ended());
        await tester.pump();
        await tester.pump();
        expect(find.byKey(const Key('openingOverlay')), findsNothing);

        app.client.opening(_opening());
        await tester.pump();
        app.client.choicesRound(ob1bRound());
        await tester.pump();
        await tester.pump();
        expect(find.byKey(const Key('openingOverlay')), findsNothing);
        expect(tester.takeException(), isNull);
      });

      testWidgets('without a city the cards still show and the map does not', (tester) async {
        final app = await pumpOb1b(tester, entry.value);
        app.client.opening(_opening());
        await tester.pump();
        await tester.pump();
        expect(find.byKey(const Key('openingGoal')), findsOneWidget);
        expect(find.byType(CityMapView), findsNothing);
        expect(tester.takeException(), isNull);
      });
    });
  }

  testWidgets('a phone that does not know its city token still draws the map', (tester) async {
    final app = await pumpOb1b(tester, ob1bSizes['852x393']!);
    app.client.city(ob1bCity('someone-else'));
    app.client.opening(_opening());
    await tester.pump();
    await tester.pump();
    expect(find.byType(CityMapView), findsOneWidget);
    expect(find.byKey(const Key('openingSpot')), findsNothing, reason: 'no spot to name');
    expect(ob1bContainer(tester).read(openingProvider), isNotNull);
    expect(tester.takeException(), isNull);
  });
}
