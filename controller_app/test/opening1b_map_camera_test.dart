import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/party_host.dart' show CityMapView;
import 'package:protocol/protocol.dart';

import 'support/ob1b_rig.dart';
import 'support/pump_app.dart';
import 'support/test_font.dart';

Finder _k(String key) => find.byKey(Key(key));

CityMapView _map(WidgetTester tester) => tester.widget<CityMapView>(find.byType(CityMapView));

const _gate = CityGateState(roadId: 'cog-hill', tileIndex: 2, kind: 'brokenBridge', open: false);
const _gatedShop = ChoiceShop(bolts: 7, tilesBuilt: 2, roadLength: 6, tokenIndex: 1, nextTileGated: true);
const _shop = ChoiceShop(bolts: 7, tilesBuilt: 2, roadLength: 6, tokenIndex: 1);

/// The joined phone's map camera, the planned tiles, the gate and the inert cards (opening1b B5b; joined-mockups A1d to
/// A5d): at 852 x 393 and the compact 640 x 360.
void main() {
  setUpAll(loadHostFonts);
  setUpAll(loadIconFont);

  for (final entry in ob1bSizes.entries) {
    final size = entry.value;
    final compact = size.width < 700;
    final zoomTile = compact ? 60.0 : 80.0;
    final wholeTile = compact ? 36.0 : 46.0;
    group('at ${entry.key}', () {
      Future<TestApp> stop(WidgetTester tester, {ChoicesMessage? round, CityStateMessage? city}) async {
        final app = await pumpOb1b(tester, size);
        await ob1bStop(
          tester,
          app,
          round: round ?? ob1bRound(shop: _shop),
          city: city ?? ob1bCity(ob1bMe(tester), tokenAt: 1),
        );
        return app;
      }

      testWidgets('the map opens zoomed on the own road with the token clear of the name pill and the button', (
        tester,
      ) async {
        await stop(tester);
        final camera = _map(tester).camera;
        expect(camera, isNotNull, reason: 'the map is placed by a camera');
        expect(camera!.tileWidth, zoomTile);
        final pill = tester.getRect(_k('namePill'));
        final button = tester.getRect(_k('mapZoomToggle'));
        expect(button.height, greaterThanOrEqualTo(48));
        expect(button.top, greaterThanOrEqualTo(pill.bottom), reason: 'the button is under the name pill');
        expect(find.descendant(of: _k('mapZoomToggle'), matching: find.text('Whole city')), findsOneWidget);
        // The token's head, antenna and foot, 2.5 head radii above the foot (the head is at least 24 across).
        final unit = camera.tileWidth / 129.5;
        final r = math.max(30 * unit, 12.0);
        final foot = camera.at + (_tokenCentre(camera) - camera.focus) * unit;
        final token = Rect.fromLTRB(foot.dx - r, foot.dy - 2.5 * r, foot.dx + r, foot.dy + 0.3 * r);
        expect(token.overlaps(pill), isFalse, reason: 'the token is clear of the name pill');
        expect(token.overlaps(button), isFalse, reason: 'the token is clear of the button');
        expect(token.overlaps(tester.getRect(_k('mapShopRail'))), isFalse, reason: 'the token is clear of the rail');
        expect(tester.takeException(), isNull);
      });

      testWidgets('Whole city shows the whole board and the button reads My road; a second tap goes back', (
        tester,
      ) async {
        await stop(tester);
        await tester.tap(_k('mapZoomToggle'));
        await tester.pump();
        expect(_map(tester).camera!.tileWidth, wholeTile);
        expect(find.descendant(of: _k('mapZoomToggle'), matching: find.text('My road')), findsOneWidget);
        await tester.tap(_k('mapZoomToggle'));
        await tester.pump();
        expect(_map(tester).camera!.tileWidth, zoomTile);
        expect(find.descendant(of: _k('mapZoomToggle'), matching: find.text('Whole city')), findsOneWidget);
      });

      testWidgets(
        'Build 2 plans two tiles after the built ones, with the Up to here chip; nothing for none, Save or a gate',
        (tester) async {
          final app = await stop(tester);
          expect(_map(tester).plan, isNull, reason: 'nothing is picked');
          await tester.tap(_k('railBuild'));
          await tester.tap(_k('railBuild'));
          await tester.pump();
          final plan = _map(tester).plan;
          expect(plan, isNotNull);
          expect(plan!.first, 2, reason: 'after the 2 built tiles');
          expect(plan.count, 2);
          expect(plan.roadId, 'cog-hill');
          expect(plan.label, 'Up to here');
          await tester.tap(_k('railBuild'));
          await tester.pump();
          expect(_map(tester).plan!.count, 3);
          await tester.tap(_k('railSave'));
          await tester.pump();
          expect(_map(tester).plan, isNull, reason: 'Save plans no tile');
          expect(app.client.choicePicks.last.pick, 'save');
          expect(tester.takeException(), isNull);
        },
      );

      testWidgets('Open gate planned: no tile is planned', (tester) async {
        await stop(
          tester,
          round: ob1bRound(cards: const [ob1bGate, ob1bSave], shop: _gatedShop, picked: 'build'),
          city: ob1bCity('x', gate: _gate, tokenAt: 1),
        );
        expect(_map(tester).plan, isNull);
      });

      testWidgets('a gate on the next tile is on the map the phone draws, and the map shows it', (tester) async {
        final app = await pumpOb1b(tester, size);
        final me = ob1bMe(tester);
        final round = ob1bRound(cards: const [ob1bGate, ob1bSave], shop: _gatedShop);
        await ob1bStop(tester, app, round: round, city: ob1bCity(me, tokenAt: 1));
        final without = await ob1bPixels(tester);
        await ob1bStop(
          tester,
          app,
          round: round,
          city: ob1bCity(me, tokenAt: 1, gate: _gate),
        );
        final gate = _map(tester).snapshot.board.gate;
        expect(gate, isNotNull, reason: 'the city message\'s gate reaches the snapshot');
        expect(gate!.roadId, 'cog-hill');
        expect(gate.tileIndex, 2, reason: 'the player\'s next tile');
        final with_ = await ob1bPixels(tester);
        var differing = 0;
        final railLeft = (size.width - (compact ? 132 : 112)).round();
        for (var y = 0; y < size.height; y++) {
          for (var x = 0; x < railLeft; x++) {
            final i = 4 * (y * with_.width + x);
            if (with_.bytes[i] != without.bytes[i] || with_.bytes[i + 1] != without.bytes[i + 1]) differing++;
          }
        }
        expect(differing, greaterThan(400), reason: 'the barrier is drawn on the map');
      });

      testWidgets(
        'inert cards are opaque: locked Build and Save, the poor Build, with the Locked in card green with a check',
        (tester) async {
          final app = await stop(
            tester,
            round: ob1bRound(shop: _shop, picked: 'build', count: 2, locked: true),
          );
          for (final key in ['railBuild', 'railSave']) {
            expect(
              find.descendant(of: _k(key), matching: find.byType(Opacity)),
              findsNothing,
              reason: '$key has no Opacity',
            );
            final fill = _fill(tester, key);
            expect(fill.a, 1.0, reason: '$key has an opaque fill');
          }
          expect(
            find.descendant(of: _k('railLockedTag'), matching: find.byIcon(Icons.check_circle_outline)),
            findsOneWidget,
          );
          expect(
            _fill(tester, 'railLockedTag').g,
            greaterThan(_fill(tester, 'railLockedTag').r),
            reason: 'a green card',
          );
          expect(_k('railUndo'), findsOneWidget);
          expect(app, isNotNull);
          await tester.pump();
        },
      );

      testWidgets('the poor Build card is opaque', (tester) async {
        await stop(
          tester,
          round: ob1bRound(
            cards: const [ob1bPoorBuild, ob1bSave],
            shop: const ChoiceShop(bolts: 1, tilesBuilt: 2, roadLength: 6, tokenIndex: 1),
            picked: 'save',
          ),
        );
        expect(find.descendant(of: _k('railBuild'), matching: find.byType(Opacity)), findsNothing);
        expect(_fill(tester, 'railBuild').a, 1.0);
      });
    });
  }
}

/// The fill of the rail tile under [key].
Color _fill(WidgetTester tester, String key) {
  final box = tester.widget<DecoratedBox>(find.descendant(of: _k(key), matching: find.byType(DecoratedBox)).first);
  return (box.decoration as BoxDecoration).color!;
}

/// The own token's tile centre in stage units: road cog-hill, tile 1 = cell (3, 3), whose middle is at x 960 and, under
/// the board's top at y 79.125 with half a tile's quarter height per step, at y 79.125 + 7 x 32.375.
Offset _tokenCentre(Object camera) => const Offset(960, 79.125 + 7 * 32.375);
