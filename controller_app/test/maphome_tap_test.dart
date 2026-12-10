// The map-home tests read the camera and the road cells to place a finger on a token or a gate, as the map's own hit test
// does; those two live in party_host's src.
// ignore_for_file: implementation_imports
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/party_host.dart' show CityCamera, CityMapView;
import 'package:party_host/src/city/art/city_grid.dart' show cityCellCentreUnits, cityRoadCells, cityTileUnits;
import 'package:protocol/protocol.dart';

import 'support/ob1b_rig.dart';
import 'support/pump_app.dart';
import 'support/test_font.dart';

Finder _k(String key) => find.byKey(Key(key));

CityCamera _camera(WidgetTester tester) => tester.widget<CityMapView>(find.byType(CityMapView)).camera!;

/// Where tile [index] of road [roadId] is on the screen under [camera].
Offset _tileAt(CityCamera camera, String roadId, int index) {
  final unit = camera.tileWidth / cityTileUnits;
  return camera.at + (cityCellCentreUnits(cityRoadCells[roadId]![index]) - camera.focus) * unit;
}

/// The token's head: its foot is the tile's middle, and the head is a little over it.
Offset _headAt(CityCamera camera, String roadId, int index) {
  final unit = camera.tileWidth / cityTileUnits;
  return _tileAt(camera, roadId, index) - Offset(0, math.max(30 * unit, 12.0) * 1.2);
}

/// A point on the map that is no token, no gate, no pill, no button and not under the rail.
Offset _offTarget(WidgetTester tester, CityCamera camera, Size size, List<Offset> targets) {
  final rail = tester.getRect(_k('mapShopRail'));
  for (var y = size.height - 30; y > 100; y -= 20) {
    for (var x = 300.0; x < rail.left - 30; x += 20) {
      final point = Offset(x, y);
      if (targets.every((t) => (t - point).distance > 90)) return point;
    }
  }
  fail('no free point on the map to tap');
}

const _gate = CityGateState(roadId: 'cog-hill', tileIndex: 2, kind: 'brokenBridge', open: false);
const _gatedShop = ChoiceShop(bolts: 7, tilesBuilt: 2, roadLength: 6, tokenIndex: 1, nextTileGated: true);

/// map-home Part A, MH3 on a joined phone (docs/test/system-test-plan.md): a tap on a token or a gate in the zoomed map
/// opens a card (place, "N to go" and Bolts for a token; the road's owner and how it opens for a gate) with a 48 pt close
/// button; a tap on nothing, and every tap on the whole-city map, does nothing; the gated rail has no Roadworks. The
/// card's keys are `mapTapCard` and `mapTapClose`. The host phone's half is in the party_host system test
/// maphome_tap_test.dart. Written before A6, so every case but the rail's fails until then.
void main() {
  setUpAll(loadHostFonts);
  setUpAll(loadIconFont);

  for (final entry in ob1bSizes.entries) {
    final size = entry.value;
    group('at ${entry.key}', () {
      Future<TestApp> stop(WidgetTester tester, {CityGateState? gate, ChoicesMessage? round}) async {
        final app = await pumpOb1b(tester, size);
        await ob1bStop(
          tester,
          app,
          round: round ?? ob1bRound(),
          city: ob1bCity(ob1bMe(tester), players: 3, tokenAt: 1, gate: gate),
        );
        return app;
      }

      testWidgets(
        'MH3: a tap on the own token shows its place, tiles to go and Bolts, and the close button closes it',
        (tester) async {
          await stop(tester);
          expect(_k('mapTapCard'), findsNothing);
          await tester.tapAt(_headAt(_camera(tester), 'cog-hill', 1));
          await tester.pump();
          expect(_k('mapTapCard'), findsOneWidget);
          expect(find.descendant(of: _k('mapTapCard'), matching: find.textContaining('1st')), findsOneWidget);
          expect(find.descendant(of: _k('mapTapCard'), matching: find.textContaining('4 to go')), findsOneWidget);
          expect(find.descendant(of: _k('mapTapCard'), matching: find.text('7 Bolts')), findsOneWidget);
          final close = tester.getRect(_k('mapTapClose'));
          expect(close.width, greaterThanOrEqualTo(48));
          expect(close.height, greaterThanOrEqualTo(48));
          await tester.tap(_k('mapTapClose'));
          await tester.pump();
          expect(_k('mapTapCard'), findsNothing);
          expect(tester.takeException(), isNull);
        },
      );

      testWidgets(
        'MH3: a tap on the gate shows the road\'s owner and how it opens, and the gated rail has no Roadworks',
        (tester) async {
          await stop(
            tester,
            gate: _gate,
            round: ob1bRound(cards: const [ob1bGate, ob1bSave, ob1bRoadworks], shop: _gatedShop),
          );
          expect(_k('railRoadworks'), findsNothing, reason: 'Roadworks is never offered on a gated tile');
          expect(find.descendant(of: _k('railBuild'), matching: find.text('Open bridge')), findsOneWidget);
          await tester.tapAt(_tileAt(_camera(tester), 'cog-hill', 2));
          await tester.pump();
          expect(_k('mapTapCard'), findsOneWidget);
          expect(find.descendant(of: _k('mapTapCard'), matching: find.textContaining('Bridge')), findsOneWidget);
          expect(find.descendant(of: _k('mapTapCard'), matching: find.textContaining('to open it')), findsOneWidget);
          expect(
            find.descendant(of: _k('mapTapCard'), matching: find.textContaining('Placed by')),
            findsNothing,
            reason: 'the wire does not carry who placed the gate',
          );
          expect(tester.takeException(), isNull);
        },
      );

      /// The card stands beside or above its target: inside the screen, clear of the rail and the zoom button, near the
      /// target, and never over it.
      void expectPlaced(WidgetTester tester, Offset foot, Offset head) {
        final card = tester.getRect(_k('mapTapCard'));
        final screen = Offset.zero & size;
        expect(
          screen.contains(card.topLeft) && screen.contains(card.bottomRight - const Offset(0.01, 0.01)),
          isTrue,
          reason: 'the card is inside the screen: $card',
        );
        expect(card.overlaps(tester.getRect(_k('mapShopRail'))), isFalse, reason: 'clear of the rail');
        expect(card.overlaps(tester.getRect(_k('mapZoomToggle'))), isFalse, reason: 'clear of the zoom button');
        expect(card.contains(foot) || card.contains(head), isFalse, reason: 'never over its own target');
        expect(card.inflate(70).contains(foot), isTrue, reason: 'next to its target, not in a corner: $card');
      }

      testWidgets('MH3: the token card stands next to its token, with a colored dot, a bolt, and a pointer', (
        tester,
      ) async {
        await stop(tester);
        final camera = _camera(tester);
        await tester.tapAt(_headAt(camera, 'cog-hill', 1));
        await tester.pump();
        expectPlaced(tester, _tileAt(camera, 'cog-hill', 1), _headAt(camera, 'cog-hill', 1));
        expect(find.descendant(of: _k('mapTapCard'), matching: _k('mapTapDot')), findsOneWidget);
        expect(find.descendant(of: _k('mapTapCard'), matching: find.byIcon(Icons.bolt)), findsOneWidget);
        expect(find.descendant(of: _k('mapTapCard'), matching: find.text('1st, 4 to go')), findsOneWidget);
        expect(_k('mapTapPointer'), findsOneWidget, reason: 'a pointer toward the token');
        expect(tester.takeException(), isNull);
      });

      testWidgets('MH3: the gate card stands next to the gate, says how it opens and never names the placer', (
        tester,
      ) async {
        await stop(
          tester,
          gate: _gate,
          round: ob1bRound(cards: const [ob1bGate, ob1bSave, ob1bRoadworks], shop: _gatedShop),
        );
        final tile = _tileAt(_camera(tester), 'cog-hill', 2);
        await tester.tapAt(tile);
        await tester.pump();
        expectPlaced(tester, tile, tile);
        expect(find.descendant(of: _k('mapTapCard'), matching: find.textContaining('No new tile')), findsOneWidget);
        expect(find.descendant(of: _k('mapTapCard'), matching: find.textContaining('to open it')), findsOneWidget);
        expect(_k('mapTapPointer'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });

      testWidgets('MH3: a tap on nothing does nothing, and neither does a tap on a token in the whole-city map', (
        tester,
      ) async {
        await stop(tester);
        final zoomed = _camera(tester);
        final targets = [for (var i = 0; i < 6; i++) _tileAt(zoomed, 'cog-hill', i)];
        await tester.tapAt(_offTarget(tester, zoomed, size, targets));
        await tester.pump();
        expect(_k('mapTapCard'), findsNothing, reason: 'a tap off every target does nothing');

        await tester.tap(_k('mapZoomToggle'));
        await tester.pump();
        final whole = _camera(tester);
        expect(whole.tileWidth, lessThan(zoomed.tileWidth));
        await tester.tapAt(_headAt(whole, 'cog-hill', 1));
        await tester.pump();
        expect(_k('mapTapCard'), findsNothing, reason: 'whole-city taps are ignored');
        expect(tester.takeException(), isNull);
      });
    });
  }
}
