import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/src/city/stop_cards.dart' show stopBuildId, stopCards;
import 'package:party_host/src/ui/map_shop/map_shop_cards.dart';
import 'package:party_host/src/ui/map_shop/map_shop_round.dart';
import 'package:protocol/protocol.dart' show ChoiceCard, ChoiceShop;
import 'package:toy_look/toy_look.dart';

import 'support/toy_fonts.dart';

// The greyed Build card with 1 Bolt against a cost of 3 or 2: its reason is "Need 3 Bolts" or "Need 2 Bolts" on one line,
// in full ink, on both the narrow tile (under 112 logical px) and the compact rail (116), so the child can read it from
// the couch.
final _look = ToyLook.build(palette: ToyPalette.sunny, tv: false);

const _actions = MapShopActions(onPick: _pick, onStep: _step, onLock: _noop, onUndo: _noop);
void _pick(String id) {}
void _step(String id, int delta) {}
void _noop() {}

const _shop = ChoiceShop(bolts: 1, tilesBuilt: 0, roadLength: 4, tokenIndex: 0);

ChoiceCard _build(int cost) => stopCards(
  bolts: 1,
  tileCost: cost,
  buildCap: 1,
  tilesLeft: 1,
  nextTileGated: false,
).firstWhere((c) => c.id == stopBuildId);

Widget _tile(double width, int cost) => ToyLookScope(
  look: _look,
  child: MaterialApp(
    home: Scaffold(
      body: Align(
        child: SizedBox(
          width: width,
          child: CardTile(
            card: _build(cost),
            round: MapShopRound(
              cards: [_build(cost)],
              pickedId: null,
              count: 0,
              locked: false,
              isPaused: false,
              leftMs: () => 0,
            ),
            shop: _shop,
            inert: false,
            actions: _actions,
            saveBonus: 2,
          ),
        ),
      ),
    ),
  ),
);

/// The WCAG contrast ratio of two colors, from 1 to 21.
double _contrast(Color a, Color b) {
  final lighter = a.computeLuminance() > b.computeLuminance() ? a.computeLuminance() : b.computeLuminance();
  final darker = a.computeLuminance() > b.computeLuminance() ? b.computeLuminance() : a.computeLuminance();
  return (lighter + 0.05) / (darker + 0.05);
}

void main() {
  setUpAll(loadLookFonts);

  for (final cost in [3, 2]) {
    for (final width in [104.0, 116.0]) {
      testWidgets(
        'the greyed reason at ${width.toInt()} px is "Need $cost Bolts" on one line, in full ink, at 4.5:1 or more',
        (tester) async {
          await tester.pumpWidget(_tile(width, cost));
          await tester.pump();

          final label = 'Need $cost Bolts';
          final reason = find.text(label);
          expect(reason, findsOneWidget);
          final text = tester.widget<Text>(reason);

          // One line: the text laid out in the tile's inner width (8 px of padding each side) stays on one line.
          final painter = TextPainter(
            text: TextSpan(text: label, style: text.style),
            textDirection: TextDirection.ltr,
          )..layout(maxWidth: width - 2 * ToySizes.space4);
          expect(painter.computeLineMetrics().length, 1, reason: '"$label" must not wrap at ${width.toInt()} px');

          // Full ink, not the muted lavender.
          expect(text.style?.color, _look.colors.ink);

          // Contrast against the tile's own (opaque, muted) fill is at least 4.5:1.
          final box = tester.widget<DecoratedBox>(find.ancestor(of: reason, matching: find.byType(DecoratedBox)).first);
          final fill = (box.decoration as BoxDecoration).color!;
          expect(_contrast(text.style!.color!, fill), greaterThanOrEqualTo(4.5));
        },
      );
    }
  }
}
