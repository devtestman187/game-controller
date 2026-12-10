import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/src/city/art/map_drift.dart';

import '../../support/lobby_harness.dart';

/// Polish A3: the lobby's map fills the whole screen behind everything; the code card and the players' chips lie over it
/// and the footer bar stays.
void main() {
  const mapArea = Key('lobbyMapArea');

  for (final size in const [Size(844, 390), Size(1280, 800)]) {
    testWidgets('the map fills the whole screen at ${size.width.toInt()}x${size.height.toInt()}', (tester) async {
      await pumpLobby(tester, size: size);
      await tester.pump(const Duration(seconds: 1));
      final screen = tester.getRect(find.ancestor(of: find.byKey(lobbyKey), matching: find.byType(Scaffold)).first);
      expect(find.byKey(mapArea), findsOneWidget);
      expect(tester.getRect(find.byKey(mapArea)), screen);
    });
  }

  testWidgets('the code card and the players lie over the map, and the footer bar stays', (tester) async {
    await pumpLobby(tester);
    await tester.pump(const Duration(seconds: 1));
    final map = find.byKey(mapArea);
    // The nearest Stack that holds both the map and the code card is the screen's layers, bottom first.
    final stacks = find.ancestor(of: find.byKey(const Key('nightStartCode')), matching: find.byType(Stack));
    bool holds(Widget child, Finder inside) =>
        find.descendant(of: find.byWidget(child), matching: inside, matchRoot: true).evaluate().isNotEmpty;
    final layers = stacks.evaluate().map((e) => e.widget as Stack).firstWhere((stack) {
      return stack.children.any((child) => holds(child, map));
    });
    int layerOf(Finder inside) => layers.children.indexWhere((child) => holds(child, inside));
    final mapLayer = layerOf(map);
    expect(mapLayer, 0, reason: 'the map is the bottom layer');
    expect(layerOf(find.byKey(const Key('nightStartCode'))), greaterThan(mapLayer));
    expect(layerOf(find.byKey(lobbyPlayersKey)), greaterThan(mapLayer));
    expect(layerOf(find.byKey(const Key('hostFrameFooterBand'))), greaterThan(mapLayer));
  });

  test('the shared drift is the title scene\'s: a 60 s loop of 5 percent of the room', () {
    expect(mapDriftSeconds, 60);
    expect(mapDriftShare, 0.05);
    const room = Size(1000, 500);
    expect(mapDriftOffset(seconds: 0, size: room, calm: false).dx, 0);
    expect(mapDriftOffset(seconds: 15, size: room, calm: false).dx, closeTo(50, 1e-9));
    expect(mapDriftOffset(seconds: 15, size: room, calm: true), Offset.zero);
  });
}
