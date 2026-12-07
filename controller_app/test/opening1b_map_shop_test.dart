import 'package:connection/connection.dart';
import 'package:controller/src/gyro.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/party_host.dart' show CityMapView;
import 'package:protocol/protocol.dart';

import 'support/fakes.dart';
import 'support/ob1b_rig.dart';
import 'support/pump_app.dart';

Finder _k(String key) => find.byKey(Key(key));

/// The joined phone's map-first shop (opening1b B5; OB5, OB6, OB7, OB9 and OB11 on the screen): the live map with the
/// floating rail at 852 x 393 and the compact 640 x 360.
void main() {
  for (final entry in ob1bSizes.entries) {
    final size = entry.value;
    group('at ${entry.key}', () {
      testWidgets('the rail shows Bolts, the Build price, Save and Lock in over the map, with no top bar', (
        tester,
      ) async {
        final app = await pumpOb1b(tester, size);
        await ob1bStop(tester, app);
        expect(_k('mapShop'), findsOneWidget);
        expect(find.byType(CityMapView), findsOneWidget);
        expect(find.descendant(of: _k('railBolts'), matching: find.text('7 Bolts')), findsOneWidget);
        expect(find.descendant(of: _k('railBuild'), matching: find.text('Build')), findsOneWidget);
        expect(find.descendant(of: _k('railBuild'), matching: find.text('3 Bolts')), findsOneWidget);
        expect(find.descendant(of: _k('railSave'), matching: find.text('Save')), findsOneWidget);
        expect(find.descendant(of: _k('railLock'), matching: find.text('Lock in')), findsOneWidget);
        expect(_k('railLess'), findsNothing, reason: 'nothing to take back before Build is picked');
        expect(_k('railTimer'), findsOneWidget);
        expect(_k('railDots'), findsOneWidget);
        expect(_k('floatingDots').hitTestable(), findsNothing, reason: 'the map shop has its own dots, not the corner');
        expect(_k('roundStrip'), findsNothing);
        expect(tester.takeException(), isNull);
      });

      testWidgets('the rail sits inside the safe area: 104 wide at 852, 116 at 640 and inside x 16 to 624', (
        tester,
      ) async {
        final app = await pumpOb1b(tester, size);
        await ob1bStop(tester, app);
        final rail = tester.getRect(_k('mapShopRail'));
        final compact = size.width < 700;
        expect(rail.width, compact ? 116 : 104);
        expect(rail.right, lessThanOrEqualTo(size.width - (compact ? 16 : 8)));
        expect(rail.top, greaterThanOrEqualTo(8));
        expect(rail.bottom, lessThanOrEqualTo(size.height - (compact ? 10 : 8)));
        for (final key in ['railTimer', 'railDots', 'railBolts', 'railBuild', 'railSave', 'railLock']) {
          final r = tester.getRect(_k(key));
          expect(r.left, greaterThanOrEqualTo(rail.left - 0.5), reason: key);
          expect(r.right, lessThanOrEqualTo(rail.right + 0.5), reason: key);
          expect(r.height, greaterThanOrEqualTo(48), reason: '$key is a thumb-sized target');
        }
        expect(tester.takeException(), isNull);
      });

      testWidgets('tapping Build adds one each time up to the cap; Less takes one back; Lock in sends the lock', (
        tester,
      ) async {
        final app = await pumpOb1b(tester, size);
        await ob1bStop(tester, app);
        await tester.tap(_k('railBuild'));
        await tester.pump();
        expect(app.client.choicePicks.last.pick, 'build');
        expect(app.client.choicePicks.last.count, 1);
        expect(find.descendant(of: _k('railBuild'), matching: find.text('Build 1')), findsOneWidget);
        await tester.tap(_k('railBuild'));
        await tester.pump();
        expect(app.client.choicePicks.last.count, 2);
        expect(find.descendant(of: _k('railBuild'), matching: find.text('Build 2')), findsOneWidget);
        expect(find.descendant(of: _k('railBuild'), matching: find.text('6 Bolts')), findsOneWidget);
        expect(_k('railLess'), findsOneWidget);
        await tester.tap(_k('railBuild'));
        await tester.tap(_k('railBuild'));
        await tester.pump();
        expect(app.client.choicePicks.last.count, 3, reason: 'the cap of the card');
        await tester.tap(_k('railLess'));
        await tester.pump();
        expect(app.client.choicePicks.last.count, 2);
        await tester.tap(_k('railLock'));
        await tester.pump();
        final sent = app.client.choicePicks.last;
        expect((sent.pick, sent.count, sent.locked), ('build', 2, true));
        expect(find.descendant(of: _k('railLock'), matching: find.textContaining('Bolts')), findsNothing);
        expect(tester.takeException(), isNull);
      });

      testWidgets('Less at one Build clears the pick', (tester) async {
        final app = await pumpOb1b(tester, size);
        await ob1bStop(tester, app);
        await tester.tap(_k('railBuild'));
        await tester.pump();
        await tester.tap(_k('railLess'));
        await tester.pump();
        expect(app.client.choicePicks.last.pick, isNull);
        expect(_k('railLess'), findsNothing);
      });

      testWidgets('Save picks Save', (tester) async {
        final app = await pumpOb1b(tester, size);
        await ob1bStop(tester, app);
        await tester.tap(_k('railSave'));
        await tester.pump();
        expect(app.client.choicePicks.last.pick, 'save');
      });

      testWidgets('locked: Build and Save are inert, the waiting pill and Undo show, and Undo takes the lock back', (
        tester,
      ) async {
        final app = await pumpOb1b(tester, size);
        await ob1bStop(tester, app, round: ob1bRound(picked: 'build', count: 2, locked: true));
        expect(find.text('Waiting for the others'), findsOneWidget);
        expect(find.text('Locked in'), findsOneWidget);
        expect(_k('railUndo'), findsOneWidget);
        expect(_k('railLock'), findsNothing);
        expect(_k('railLess'), findsNothing);
        final before = app.client.choicePicks.length;
        await tester.tap(_k('railSave'));
        await tester.pump();
        expect(app.client.choicePicks.length, before, reason: 'a locked pick takes no change');
        await tester.tap(_k('railUndo'));
        await tester.pump();
        expect(app.client.choicePicks.last.locked, isFalse);
        expect(find.text('Waiting for the others'), findsNothing);
        expect(_k('railLock'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });

      testWidgets('gated: Open gate and Save only, no Less and no Roadworks', (tester) async {
        final app = await pumpOb1b(tester, size);
        await ob1bStop(
          tester,
          app,
          round: ob1bRound(
            cards: const [ob1bGate, ob1bSave, ob1bRoadworks],
            shop: const ChoiceShop(bolts: 7, tilesBuilt: 2, roadLength: 6, tokenIndex: 2, nextTileGated: true),
          ),
        );
        expect(find.descendant(of: _k('railBuild'), matching: find.text('Open gate')), findsOneWidget);
        expect(find.descendant(of: _k('railBuild'), matching: find.text('No tile')), findsOneWidget);
        expect(_k('railSave'), findsOneWidget);
        expect(_k('railRoadworks'), findsNothing, reason: 'the rule never offers Roadworks at a gate');
        await tester.tap(_k('railBuild'));
        await tester.pump();
        expect(app.client.choicePicks.last.pick, 'build');
        expect(_k('railLess'), findsNothing);
        await tester.tap(_k('railBuild'));
        await tester.pump();
        expect(app.client.choicePicks.last.pick, isNull, reason: 'a second tap on a one-pick card clears it');
        expect(tester.takeException(), isNull);
      });

      testWidgets('Roadworks shows for the last place and picks the card', (tester) async {
        final app = await pumpOb1b(tester, size);
        await ob1bStop(tester, app, round: ob1bRound(cards: const [ob1bBuild, ob1bSave, ob1bRoadworks]));
        expect(_k('railRoadworks'), findsOneWidget);
        await tester.tap(_k('railRoadworks'));
        await tester.pump();
        expect(app.client.choicePicks.last.pick, 'roadworks');
        expect(tester.takeException(), isNull);
      });

      testWidgets('poor: Build is greyed with what it needs, and Save can be picked', (tester) async {
        final app = await pumpOb1b(tester, size);
        await ob1bStop(
          tester,
          app,
          round: ob1bRound(
            cards: const [ob1bPoorBuild, ob1bSave],
            shop: const ChoiceShop(bolts: 1, tilesBuilt: 2, roadLength: 6, tokenIndex: 2),
            picked: 'save',
          ),
        );
        expect(find.descendant(of: _k('railBolts'), matching: find.text('1 Bolt')), findsOneWidget);
        if (size.width < 700) {
          expect(find.descendant(of: _k('railBuild'), matching: find.text('Need 3, have 1')), findsOneWidget);
        } else {
          expect(find.descendant(of: _k('railBuild'), matching: find.text('Need 3')), findsOneWidget);
          expect(find.descendant(of: _k('railBuild'), matching: find.text('have 1')), findsOneWidget);
        }
        final before = app.client.choicePicks.length;
        await tester.tap(_k('railBuild'));
        await tester.pump();
        expect(app.client.choicePicks.length, before, reason: 'a greyed card takes no tap');
        expect(
          tester
              .widget<Semantics>(find.descendant(of: _k('railSave'), matching: find.byType(Semantics)).first)
              .properties
              .selected,
          isTrue,
        );
        expect(tester.takeException(), isNull);
      });

      testWidgets('the name pill reads the name and the game', (tester) async {
        final app = await pumpOb1b(tester, size);
        await ob1bStop(tester, app);
        expect(
          find.descendant(of: _k('namePill'), matching: find.text('${ob1bName(tester)} · After game 1 of 5')),
          findsOneWidget,
        );
      });

      testWidgets('a phone that missed the opening has the name and the game without the total', (tester) async {
        final app = await pumpOb1b(tester, size);
        app.client.city(ob1bCity(ob1bMe(tester)));
        app.client.choicesRound(ob1bRound());
        await tester.pump();
        await tester.pump();
        expect(
          find.descendant(of: _k('namePill'), matching: find.text('${ob1bName(tester)} · After game 1')),
          findsOneWidget,
        );
      });

      testWidgets('OB9: a joiner admitted at a stop gets the map with its own token drawn', (tester) async {
        final app = await pumpOb1b(tester, size);
        app.client.city(ob1bCity(ob1bMe(tester), players: 3));
        app.client.choicesRound(ob1bRound());
        await tester.pump();
        await tester.pump();
        final map = tester.widget<CityMapView>(find.byType(CityMapView));
        expect(map.snapshot.tokens.map((t) => t.playerId), contains(ob1bMe(tester)));
        expect(map.snapshot.tokens, hasLength(3));
        expect(_k('mapShopRail'), findsOneWidget);
      });

      testWidgets('OB7: a phone that returns mid-stop keeps its pick and lock', (tester) async {
        final app = await pumpOb1b(tester, size);
        await ob1bStop(tester, app);
        app.client.emit(const ClientSnapshot(status: ClientStatus.idle));
        await tester.pump();
        await tester.pump();
        expect(_k('mapShop'), findsNothing, reason: 'a dropped link clears the round and the city');
        app.client.emit(connected);
        await tester.pump();
        app.client.city(ob1bCity(ob1bMe(tester)));
        app.client.choicesRound(ob1bRound(picked: 'build', count: 2, locked: true));
        await tester.pump();
        await tester.pump();
        expect(find.descendant(of: _k('railBuild'), matching: find.text('Build 2')), findsOneWidget);
        expect(find.text('Waiting for the others'), findsOneWidget);
      });

      testWidgets('after the round ends the result shows over the map and the rail goes', (tester) async {
        final app = await pumpOb1b(tester, size);
        await ob1bStop(tester, app, round: ob1bRound(picked: 'build', count: 2, locked: true));
        app.client.choicesEnd(const ChoicesEndMessage(round: 1, result: 'build', count: 2, byDefault: false));
        await tester.pump();
        await tester.pump();
        expect(_k('choicesResult'), findsOneWidget);
        expect(_k('mapShopRail'), findsNothing);
        expect(find.byType(CityMapView), findsOneWidget);
        expect(tester.takeException(), isNull);
        await tester.pump(const Duration(seconds: 4));
      });

      testWidgets('the gate pick shows the map with its cards in the rail and no Bolts row', (tester) async {
        final app = await pumpOb1b(tester, size);
        app.client.city(ob1bCity(ob1bMe(tester), players: 3));
        app.client.choicesRound(
          const ChoicesMessage(
            round: 2,
            title: 'Gate a rival',
            cards: [
              ChoiceCard(id: 'gate:b', title: 'Ben'),
              ChoiceCard(id: 'gate:c', title: 'Cy'),
            ],
            endsInMs: 10000,
          ),
        );
        await tester.pump();
        await tester.pump();
        expect(_k('mapShop'), findsOneWidget);
        expect(find.byType(CityMapView), findsOneWidget);
        expect(_k('railBolts'), findsNothing);
        expect(_k('railCard-gate:b'), findsOneWidget);
        expect(find.descendant(of: _k('railCard-gate:b'), matching: find.text('Ben')), findsOneWidget);
        await tester.tap(_k('railCard-gate:c'));
        await tester.pump();
        expect(app.client.choicePicks.last.pick, 'gate:c');
        expect(_k('railLock'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });

      testWidgets('a shop without a city keeps today\'s plain screen', (tester) async {
        final app = await pumpOb1b(tester, size);
        app.client.choicesRound(ob1bRound());
        await tester.pump();
        await tester.pump();
        expect(_k('mapShop'), findsNothing);
        expect(_k('choicesColumn'), findsOneWidget);
        expect(_k('choiceCard_build'), findsOneWidget);
        expect(_k('floatingDots').hitTestable(), findsOneWidget, reason: 'the plain screen keeps the floating corner');
      });

      testWidgets('a city without a shop block keeps today\'s plain screen', (tester) async {
        final app = await pumpOb1b(tester, size);
        app.client.city(ob1bCity(ob1bMe(tester)));
        app.client.choicesRound(ob1bRound(shop: null));
        await tester.pump();
        await tester.pump();
        expect(_k('mapShop'), findsNothing);
        expect(_k('choicesColumn'), findsOneWidget);
      });

      testWidgets('OB11: the dots open the menu with the TV row and the modes; a mode changes the controller mode', (
        tester,
      ) async {
        final app = await pumpOb1b(tester, size);
        await ob1bStop(tester, app);
        expect(_k('partyMenu'), findsNothing);
        await tester.tap(_k('railDots'));
        await tester.pump();
        await tester.pump();
        expect(_k('partyMenu'), findsOneWidget);
        expect(find.descendant(of: _k('partyMenuTv'), matching: find.text('Android TV')), findsOneWidget);
        expect(
          find.descendant(
            of: _k('partyMenuTv'),
            matching: find.byWidgetPredicate((w) => w is Text && RegExp(r'^Connected, \d+ ms$').hasMatch(w.data ?? '')),
          ),
          findsOneWidget,
        );
        for (final mode in ['D-pad', 'Gyro', 'Sticks']) {
          expect(find.descendant(of: _k('partyMenu'), matching: find.text(mode)), findsOneWidget);
        }
        expect(find.descendant(of: _k('partyMenu'), matching: find.text('Settings')), findsOneWidget);
        final menu = tester.getRect(_k('partyMenu'));
        expect(menu.right, lessThanOrEqualTo(size.width - 8));
        expect(menu.bottom, lessThanOrEqualTo(size.height));
        await tester.tap(_k('partyMenuMode-sticks'));
        await tester.pump();
        await tester.pump();
        expect(ob1bContainer(tester).read(gyroProvider).mode, PadMode.sticks);
        await tester.tap(_k('partyMenuMode-dpad'));
        await tester.pump();
        await tester.pump();
        expect(ob1bContainer(tester).read(gyroProvider).mode, PadMode.dpad);
        expect(tester.takeException(), isNull);
        // A tap outside closes it.
        await tester.tapAt(const Offset(20, 200));
        await tester.pump();
        expect(_k('partyMenu'), findsNothing);
      });

      testWidgets('the menu\'s Settings row opens Settings', (tester) async {
        final app = await pumpOb1b(tester, size);
        await ob1bStop(tester, app);
        await tester.tap(_k('railDots'));
        await tester.pump();
        await tester.tap(_k('partyMenuSettings'));
        await settle(tester);
        await settle(tester);
        expect(find.text('Settings'), findsWidgets);
        expect(_k('partyMenu'), findsNothing);
      });
    });
  }

  testWidgets('FakeClient is the app client in these tests', (tester) async {
    final app = await pumpOb1b(tester, ob1bSizes['852x393']!);
    expect(app.client, isA<FakeClient>());
  });
}
