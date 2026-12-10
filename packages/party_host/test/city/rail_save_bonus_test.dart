import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/src/ui/map_shop/map_shop_rail.dart';
import 'package:party_host/src/ui/map_shop/map_shop_round.dart';
import 'package:protocol/protocol.dart' show ChoiceCard;

import '../support/all_looks.dart';

/// The shop rail's Save coin shows the night's own save bonus ("+3" on a night set to 3), and "+2" on a night set to 2.

const _save = ChoiceCard(id: 'save', title: 'Save +3');

MapShopRound _round() =>
    MapShopRound(cards: const [_save], pickedId: null, count: 0, locked: false, isPaused: false, leftMs: () => 0);

MapShopActions _actions() => MapShopActions(onPick: (_) {}, onStep: (_, _) {}, onLock: () {}, onUndo: () {});

Future<void> _pump(WidgetTester tester, {int? bonus}) => pumpHostLook(
  tester,
  HostLook.menu,
  screen: SizedBox(
    width: 140,
    height: 400,
    child: bonus == null
        ? MapShopRail(round: _round(), shop: null, actions: _actions(), isMenuOpen: false, onDots: null, saveBonus: 2)
        : MapShopRail(
            round: _round(),
            shop: null,
            actions: _actions(),
            isMenuOpen: false,
            onDots: null,
            saveBonus: bonus,
          ),
  ),
);

Finder _coin() => find.descendant(of: find.byKey(const Key('railSave')), matching: find.textContaining('+'));

void main() {
  testWidgets('the rail\'s Save coin shows +3 on a night with a save bonus of 3', (tester) async {
    await _pump(tester, bonus: 3);
    expect(tester.widget<Text>(_coin()).data, '+3');
  });

  testWidgets('the rail\'s Save coin shows +2 on a night with a save bonus of 2', (tester) async {
    await _pump(tester);
    expect(tester.widget<Text>(_coin()).data, '+2');
  });
}
