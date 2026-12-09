import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/party_host.dart' show cityLifeProvider;
import 'package:party_host/src/city/art/city_grid.dart' show CityCamera;
import 'package:party_host/src/city/art/city_map_view.dart';
import 'package:party_host/src/city/art/city_scene.dart';
import 'package:party_host/src/city/board.dart';
import 'package:party_host/src/city/city_night.dart' show boardOf;
import 'package:party_host/src/city/rules.dart';
import 'package:party_host/src/ui/map_shop/map_shop_body.dart';
import 'package:party_host/src/ui/map_shop/map_shop_round.dart';

import 'support/all_looks.dart';

/// Slice 5: the camera of the host phone's map home eases back over 0.6 s (a cut under reduced motion).

CitySnapshot _snapshot() {
  final corner = CityRules.standard.corners.first;
  return CitySnapshot(
    board: boardOf(CityRules.standard),
    rules: CityRules.standard,
    tilesBuilt: const {},
    tokens: [Token(playerId: 'me', roadId: corner, tilePosition: 1)],
    bolts: null,
    hasRoadworks: false,
  );
}

Widget _body({required bool easeIn, required bool reduceMotion}) => Builder(
  builder: (context) => MediaQuery(
    data: MediaQuery.of(context).copyWith(disableAnimations: reduceMotion),
    child: MapShopBody(
      snapshot: _snapshot(),
      me: 'me',
      ownColor: null,
      pillText: 'Pill',
      round: MapShopRound(cards: const [], pickedId: null, count: 0, locked: false, isPaused: false, leftMs: () => 0),
      shop: null,
      actions: MapShopActions(onPick: (_) {}, onStep: (_, _) {}, onLock: () {}, onUndo: () {}),
      easeIn: easeIn,
    ),
  ),
);

/// Mounts the body on an empty screen first (the harness settles its own frames), then shows it, and pumps its first frame.
Future<void> _pump(WidgetTester tester, {required bool easeIn, required bool reduceMotion}) async {
  final show = ValueNotifier(false);
  addTearDown(show.dispose);
  await pumpHostLook(
    tester,
    HostLook.menu,
    overrides: [cityLifeProvider.overrideWithValue(false)],
    screen: ValueListenableBuilder<bool>(
      valueListenable: show,
      builder: (context, shown, _) =>
          shown ? _body(easeIn: easeIn, reduceMotion: reduceMotion) : const SizedBox.shrink(),
    ),
  );
  show.value = true;
  await tester.pump();
}

CityCamera _camera(WidgetTester tester) => tester.widget<CityMapView>(find.byType(CityMapView)).camera!;

void main() {
  test('CityCamera.lerp gives a at 0, b at 1 and the middle halfway, taking visible from b', () {
    const a = CityCamera(
      tileWidth: 40,
      focus: Offset(10, 20),
      at: Offset(100, 200),
      visible: Rect.fromLTWH(0, 0, 1, 1),
    );
    const b = CityCamera(
      tileWidth: 80,
      focus: Offset(30, 60),
      at: Offset(300, 400),
      visible: Rect.fromLTWH(0, 0, 9, 9),
    );
    expect(
      CityCamera.lerp(a, b, 0),
      const CityCamera(tileWidth: 40, focus: Offset(10, 20), at: Offset(100, 200), visible: Rect.fromLTWH(0, 0, 9, 9)),
    );
    expect(CityCamera.lerp(a, b, 1), b);
    final mid = CityCamera.lerp(a, b, 0.5);
    expect(mid.tileWidth, 60);
    expect(mid.focus, const Offset(20, 40));
    expect(mid.at, const Offset(200, 300));
    expect(mid.visible, b.visible);
  });

  testWidgets('the camera starts wide and eases to the computed one over 0.6 s', (tester) async {
    await _pump(tester, easeIn: true, reduceMotion: false);
    final start = _camera(tester);
    await tester.pump(const Duration(milliseconds: 300));
    final middle = _camera(tester);
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 50));
    final end = _camera(tester);

    expect(start, isNot(end), reason: 'the first frame is the wider shot');
    expect(middle, isNot(start));
    expect(middle, isNot(end));
    expect(
      middle.tileWidth,
      inExclusiveRange(
        start.tileWidth < end.tileWidth ? start.tileWidth : end.tileWidth,
        start.tileWidth < end.tileWidth ? end.tileWidth : start.tileWidth,
      ),
    );
    // The road camera at 960 wide is 80 px tiles (joined-mockups, section 2); the start is the whole-city 46.
    expect(end.tileWidth, 80);
    expect(start.tileWidth, 46);
  });

  testWidgets('under reduced motion the first frame is already the final camera', (tester) async {
    await _pump(tester, easeIn: true, reduceMotion: true);
    expect(_camera(tester).tileWidth, 80);
    await tester.pump(const Duration(milliseconds: 700));
    expect(_camera(tester).tileWidth, 80);
  });

  testWidgets('without easeIn the first frame is the final camera (the joined shop is unchanged)', (tester) async {
    await _pump(tester, easeIn: false, reduceMotion: false);
    expect(_camera(tester).tileWidth, 80);
  });
}
