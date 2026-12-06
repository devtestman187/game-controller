import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:protocol/protocol.dart';

import 'support/ob1b_rig.dart';
import 'support/test_font.dart';

Finder _k(String key) => find.byKey(Key(key));

/// The gate of the A4d picture: a closed broken bridge on the player's next tile (tile 2, after the 2 built).
const _gate = CityGateState(roadId: 'cog-hill', tileIndex: 2, kind: 'brokenBridge', open: false);

/// True-size pictures of the joined phone's screens (opening1b B6 review: compared by eye with the accepted mock-ups
/// 4 and A1d to A6d). One file per state and size, written to `build/opening1b-renders` of this package, or to the
/// folder `OB1B_RENDER_DIR` names; no golden is compared, so no machine can fail on a pixel.
void main() {
  setUpAll(loadHostFonts);
  setUpAll(loadIconFont);

  for (final entry in ob1bSizes.entries) {
    final size = entry.key;
    final screen = entry.value;

    Future<void> shoot(WidgetTester tester, String name) async {
      final path = await ob1bPng(tester, '$name-$size');
      expect(tester.takeException(), isNull);
      expect(path, endsWith('$name-$size.png'));
    }

    testWidgets('opening frame at $size', (tester) async {
      final app = await pumpOb1b(tester, screen);
      app.client.city(ob1bCity(ob1bMe(tester), players: 4));
      app.client.opening(const OpeningMessage(active: true, seat: 0, players: 4, price: 3, games: 5));
      await tester.pump();
      await tester.pump();
      await shoot(tester, 'opening');
    });

    testWidgets('A1d stop, Build 2 picked at $size', (tester) async {
      final app = await pumpOb1b(tester, screen);
      await ob1bStop(
        tester,
        app,
        city: ob1bCity(ob1bMe(tester), players: 4, bolts: 12, tokenAt: 1),
        round: ob1bRound(
          shop: const ChoiceShop(bolts: 12, tilesBuilt: 2, roadLength: 6, tokenIndex: 1),
          picked: 'build',
          count: 2,
        ),
      );
      await shoot(tester, 'A1d-stop');
    });

    testWidgets('A2d whole city at $size', (tester) async {
      final app = await pumpOb1b(tester, screen);
      await ob1bStop(
        tester,
        app,
        city: ob1bCity(ob1bMe(tester), players: 4, bolts: 12, tokenAt: 1),
        round: ob1bRound(
          shop: const ChoiceShop(bolts: 12, tilesBuilt: 2, roadLength: 6, tokenIndex: 1),
          picked: 'build',
          count: 2,
        ),
      );
      await tester.tap(_k('mapZoomToggle'));
      await tester.pump();
      await shoot(tester, 'A2d-whole');
    });

    testWidgets('A3d locked at $size', (tester) async {
      final app = await pumpOb1b(tester, screen);
      await ob1bStop(
        tester,
        app,
        city: ob1bCity(ob1bMe(tester), players: 4, bolts: 12, tokenAt: 1),
        round: ob1bRound(
          shop: const ChoiceShop(bolts: 12, tilesBuilt: 2, roadLength: 6, tokenIndex: 1),
          picked: 'build',
          count: 2,
          locked: true,
        ),
      );
      await shoot(tester, 'A3d-locked');
    });

    testWidgets('A4d gated at $size', (tester) async {
      final app = await pumpOb1b(tester, screen);
      await ob1bStop(
        tester,
        app,
        city: ob1bCity(ob1bMe(tester), players: 4, tokenAt: 1, gate: _gate),
        round: ob1bRound(
          cards: const [ob1bGate, ob1bSave],
          shop: const ChoiceShop(bolts: 7, tilesBuilt: 2, roadLength: 6, tokenIndex: 1, nextTileGated: true),
        ),
      );
      await shoot(tester, 'A4d-gated');
    });

    testWidgets('A5d poor at $size', (tester) async {
      final app = await pumpOb1b(tester, screen);
      await ob1bStop(
        tester,
        app,
        city: ob1bCity(ob1bMe(tester), players: 4, bolts: 1, tokenAt: 1),
        round: ob1bRound(
          cards: const [ob1bPoorBuild, ob1bSave],
          shop: const ChoiceShop(bolts: 1, tilesBuilt: 2, roadLength: 6, tokenIndex: 1),
          picked: 'save',
        ),
      );
      await shoot(tester, 'A5d-poor');
    });

    testWidgets('A6d menu at $size', (tester) async {
      final app = await pumpOb1b(tester, screen);
      await ob1bStop(
        tester,
        app,
        city: ob1bCity(ob1bMe(tester), players: 4, bolts: 12, tokenAt: 1),
        round: ob1bRound(picked: 'build', count: 2),
      );
      await tester.tap(_k('railDots'));
      await tester.pump();
      await tester.pump();
      await shoot(tester, 'A6d-menu');
    });

    testWidgets('gate pick at $size', (tester) async {
      final app = await pumpOb1b(tester, screen);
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
      await shoot(tester, 'gate-pick');
    });
  }
}
