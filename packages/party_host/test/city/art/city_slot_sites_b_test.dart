import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/src/city/art/city_map_view.dart';
import 'package:party_host/src/city/city_demo_snapshot.dart';
import 'package:party_host/src/city/stop_cards.dart' show stopBuildId, stopCards;
import 'package:party_host/src/ui/map_shop/map_shop_body.dart';
import 'package:party_host/src/ui/map_shop/map_shop_round.dart';
import 'package:protocol/protocol.dart' show ChoiceShop;
import 'package:toy_look/toy_look.dart';

final _look = ToyLook.build(palette: ToyPalette.sunny, tv: false);

void _pick(String id) {}
void _step(String id, int delta) {}
void _noop() {}

const _actions = MapShopActions(onPick: _pick, onStep: _step, onLock: _noop, onUndo: _noop);
const _shop = ChoiceShop(bolts: 3, tilesBuilt: 0, roadLength: 4, tokenIndex: 0);

/// The map shop for the player "me", whose colour slot is [ownSlot] (null when the player has no character).
Widget _shopBody({int? ownSlot}) => ToyLookScope(
  look: _look,
  child: MaterialApp(
    home: Scaffold(
      body: MapShopBody(
        snapshot: cityDemoSnapshot(),
        me: 'me',
        ownColor: null,
        ownSlot: ownSlot,
        pillText: 'Test',
        round: MapShopRound(
          cards: stopCards(bolts: 3, tileCost: 3, buildCap: 1, tilesLeft: 1, nextTileGated: false),
          pickedId: stopBuildId,
          count: 1,
          locked: false,
          isPaused: false,
          leftMs: () => 30000,
        ),
        shop: _shop,
        actions: _actions,
      ),
    ),
  ),
);

void main() {
  testWidgets('the map shop gives the own player their colour slot and rivals none', (tester) async {
    await tester.pumpWidget(_shopBody(ownSlot: 3));
    await tester.pump();
    final view = tester.widget<CityMapView>(find.byType(CityMapView));
    expect(view.slotOf!('me'), 3);
    expect(view.slotOf!('rival'), isNull);
  });

  testWidgets('with no own slot the map shop gives the own player no slot', (tester) async {
    await tester.pumpWidget(_shopBody());
    await tester.pump();
    final view = tester.widget<CityMapView>(find.byType(CityMapView));
    expect(view.slotOf!('me'), isNull);
  });
}
