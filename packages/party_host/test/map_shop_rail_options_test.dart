import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/src/city/stop_cards.dart' show stopBuildId, stopCards;
import 'package:party_host/src/ui/map_shop/map_shop_rail.dart';
import 'package:party_host/src/ui/map_shop/map_shop_round.dart';
import 'package:party_host/src/ui/opening_scrim.dart' show openingScrimColor;
import 'package:protocol/protocol.dart' show ChoiceShop;
import 'package:toy_look/toy_look.dart';

final _look = ToyLook.build(palette: ToyPalette.sunny, tv: false);

const _actions = MapShopActions(onPick: _pick, onStep: _step, onLock: _noop, onUndo: _noop);
void _pick(String id) {}
void _step(String id, int delta) {}
void _noop() {}

const _shop = ChoiceShop(bolts: 3, tilesBuilt: 0, roadLength: 4, tokenIndex: 0);

MapShopRound _round(int Function() leftMs) => MapShopRound(
  cards: stopCards(bolts: 3, tileCost: 3, buildCap: 1, tilesLeft: 1, nextTileGated: false),
  pickedId: stopBuildId,
  count: 1,
  locked: false,
  isPaused: false,
  leftMs: leftMs,
);

Widget _rail(MapShopRound round, {int? fixedLeftMs, Set<String>? litTiles, double height = 700}) => ToyLookScope(
  look: _look,
  child: MaterialApp(
    home: Scaffold(
      body: Align(
        alignment: Alignment.centerRight,
        child: SizedBox(
          width: 140,
          height: height,
          child: MapShopRail(
            round: round,
            shop: _shop,
            actions: _actions,
            isMenuOpen: false,
            onDots: _noop,
            saveBonus: 2,
            fixedLeftMs: fixedLeftMs,
            litTiles: litTiles,
          ),
        ),
      ),
    ),
  ),
);

String _timerText(WidgetTester tester) => tester
    .widget<Text>(find.descendant(of: find.byKey(const Key('railTimer')), matching: find.byType(Text)).first)
    .data!;

const _unlit = ['railTimer', 'railDots', 'railLess', 'railSave', 'railLock'];
const _lit = ['railBolts', 'railBuild'];

void main() {
  testWidgets('a default rail still ticks: the ring follows the clock each second', (tester) async {
    var left = 30000;
    await tester.pumpWidget(_rail(_round(() => left)));
    expect(_timerText(tester), '30');
    left = 25000;
    await tester.pump(const Duration(seconds: 1));
    expect(_timerText(tester), '25');
  });

  testWidgets('a fixed-time rail draws its value and never ticks', (tester) async {
    var left = 30000;
    await tester.pumpWidget(_rail(_round(() => left), fixedLeftMs: 20000));
    expect(_timerText(tester), '20');
    left = 5000;
    await tester.pump(const Duration(seconds: 3));
    expect(_timerText(tester), '20');
    await tester.pumpAndSettle();
    expect(_timerText(tester), '20');
  });

  testWidgets('litTiles null: nothing is dimmed and no ring is drawn', (tester) async {
    await tester.pumpWidget(_rail(_round(() => 30000)));
    expect(find.byKey(const Key('mapShopRail')), findsOneWidget);
    for (final id in [..._unlit, ..._lit]) {
      expect(find.byKey(Key('railScrim-$id')), findsNothing, reason: id);
      expect(find.byKey(Key('railRing-$id')), findsNothing, reason: id);
    }
  });

  testWidgets('litTiles Bolts and Build: every other tile is scrimmed, the lit two get a ring', (tester) async {
    await tester.pumpWidget(_rail(_round(() => 30000), fixedLeftMs: 30000, litTiles: {'railBolts', 'railBuild'}));
    for (final id in _unlit) {
      final scrim = find.byKey(Key('railScrim-$id'));
      expect(scrim, findsOneWidget, reason: id);
      final box = tester.widget<ColoredBox>(find.descendant(of: scrim, matching: find.byType(ColoredBox)));
      expect(box.color, openingScrimColor, reason: id);
      expect(find.byKey(Key('railRing-$id')), findsNothing, reason: id);
    }
    for (final id in _lit) {
      expect(find.byKey(Key('railScrim-$id')), findsNothing, reason: id);
      expect(find.byKey(Key('railRing-$id')), findsOneWidget, reason: id);
      expect(find.byKey(Key(id)), findsOneWidget, reason: id);
    }
  });

  const sizes = [Size(1280, 800), Size(844, 390)];
  const tileIds = ['railTimer', 'railBuild', 'railLock', 'railLess', 'railSave', 'railBolts'];
  for (final size in sizes) {
    testWidgets('litTiles keep every tile its full slot width at ${size.width.toInt()}x${size.height.toInt()}', (
      tester,
    ) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final round = _round(() => 30000);

      await tester.pumpWidget(_rail(round, fixedLeftMs: 30000, height: size.height));
      final plain = {for (final id in tileIds) id: tester.getRect(find.byKey(Key(id)))};
      final plainInner = {
        for (final id in tileIds)
          id: tester.getRect(find.descendant(of: find.byKey(Key(id)), matching: find.byType(DecoratedBox)).first),
      };
      final railRect = tester.getRect(find.byKey(const Key('mapShopRail')));
      expect(railRect.width, 140);
      for (final id in ['railBuild', 'railLock', 'railLess', 'railSave', 'railBolts']) {
        expect(plain[id]!.width, railRect.width, reason: 'plain $id');
      }

      await tester.pumpWidget(
        _rail(round, fixedLeftMs: 30000, litTiles: {'railBolts', 'railBuild'}, height: size.height),
      );
      for (final id in tileIds) {
        expect(tester.getRect(find.byKey(Key(id))), plain[id], reason: 'lit $id');
        final inner = tester.getRect(
          find.descendant(of: find.byKey(Key(id)), matching: find.byType(DecoratedBox)).first,
        );
        expect(inner, plainInner[id], reason: 'lit inner $id');
        final overlay = find.byKey(Key('railScrim-$id')).evaluate().isNotEmpty
            ? find.byKey(Key('railScrim-$id'))
            : find.byKey(Key('railRing-$id'));
        expect(tester.getRect(overlay), plain[id], reason: 'overlay $id');
      }
    });
  }
}
