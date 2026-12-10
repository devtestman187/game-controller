import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/src/night/opening_plan.dart';
import 'package:party_host/src/night/variant.dart';
import 'package:party_host/src/ui/opening_bolts_card.dart' show OpeningBolt;
import 'package:party_host/src/ui/opening_screen.dart';

import 'support/opening_pump.dart';
import 'support/toy_fonts.dart';

const _panelKey = Key('openingBoltsPanel');
const _bannerKey = Key('openingBoltsBanner');
const _winningKey = Key('openingPayWinning');
const _otherKey = Key('openingPayOther');
const _soloKey = Key('openingPaySolo');

/// The bolts drawn in "bolts = a tile": as many as the price.
Finder get _priceBolts =>
    find.descendant(of: find.byKey(const Key('openingPriceBolts')), matching: find.byType(OpeningBolt));

/// Card 4 comes after three Next presses; one second into it is well inside its 5 s demo loop.
const _inBolts = 1.0;

/// Presses Next three times (to card 4) and lets [_inBolts] seconds of its demo pass.
Future<void> _toBoltsCard(WidgetTester tester, OpeningPump pump) async {
  for (var i = 0; i < 3; i++) {
    await pump.next(tester);
  }
  await tester.pump(Duration(milliseconds: (_inBolts * 1000).round()));
}

/// The short version's frame time, well inside its 8 s.
const _inShort = 4.0;

Future<OpeningPump> _bolts(
  WidgetTester tester,
  int players, {
  bool phone = false,
  VariantGame? game = VariantGame.shapeRace,
  bool kids = false,
  Size size = const Size(960, 540),
}) async {
  final pump = OpeningPump(players, phone: phone, game: game, kids: kids);
  await pump.open(tester, size: size);
  await _toBoltsCard(tester, pump);
  return pump;
}

/// Every string the opening's Text widgets show now, in tree order.
List<String> _words(WidgetTester tester) => [
  for (final text in tester.widgetList<Text>(
    find.descendant(of: find.byKey(openingRootKey), matching: find.byType(Text)),
  ))
    text.data ?? '',
];

Finder _in(Key key, String text) => find.descendant(of: find.byKey(key), matching: find.text(text));

void main() {
  setUpAll(loadLookFonts);

  group('the Bolts card, beat 4', () {
    testWidgets('a team night with Shape Race first: the mockup words and the two pay boxes', (tester) async {
      await _bolts(tester, 4);
      expect(find.text('Every game pays Bolts.'), findsOneWidget);
      expect(find.text('Win, earn more Bolts.'), findsOneWidget);
      expect(find.text('Shape Race pays'), findsOneWidget);
      expect(_in(_winningKey, 'Winning team'), findsOneWidget);
      expect(_in(_winningKey, '3 each'), findsOneWidget);
      expect(_in(_otherKey, 'Other team'), findsOneWidget);
      expect(_in(_otherKey, '1 each'), findsOneWidget);
      expect(find.byKey(_soloKey), findsNothing);
      expect(find.text('The last game pays x2'), findsOneWidget);
      expect(find.text('Bolts build your road.'), findsOneWidget);
      expect(find.text('3 Bolts a tile'), findsOneWidget);
      expect(_in(_bannerKey, 'Game 1: Shape Race'), findsOneWidget);
    });

    testWidgets('a solo night: one box that says 5, and no "Win, earn more Bolts."', (tester) async {
      await _bolts(tester, 1, phone: true, size: const Size(852, 393));
      expect(find.text('Every game pays Bolts.'), findsOneWidget);
      expect(find.text('Win, earn more Bolts.'), findsNothing);
      expect(_in(_soloKey, 'Shape Race pays 5'), findsOneWidget, reason: 'one line, as the system case reads it');
      expect(find.byKey(_winningKey), findsNothing);
      expect(find.byKey(_otherKey), findsNothing);
      expect(find.text('Winning team'), findsNothing);
      expect(_in(_bannerKey, 'Game 1: Shape Race'), findsOneWidget);
    });

    testWidgets('the Bumper Round first: no boxes and no "Shape Race pays", the banner names the game', (tester) async {
      final pump = await _bolts(tester, 4, game: VariantGame.bumperRound);
      expect(pump.plan.pay, OpeningPay.none);
      expect(find.byKey(_winningKey), findsNothing);
      expect(find.byKey(_otherKey), findsNothing);
      expect(find.byKey(_soloKey), findsNothing);
      expect(find.text('Shape Race pays'), findsNothing);
      expect(find.text('Every game pays Bolts.'), findsOneWidget);
      expect(find.text('The last game pays x2'), findsOneWidget);
      expect(_in(_bannerKey, 'Game 1: ${pump.plan.gameName}'), findsOneWidget);
    });

    testWidgets('game 1 not known: no boxes and no banner, and the rest of the card stays', (tester) async {
      await _bolts(tester, 4, game: null);
      expect(find.byKey(_winningKey), findsNothing);
      expect(find.byKey(_soloKey), findsNothing);
      expect(find.text('Shape Race pays'), findsNothing);
      expect(find.byKey(_bannerKey), findsNothing);
      expect(find.textContaining('Game 1'), findsNothing);
      expect(find.text('Every game pays Bolts.'), findsOneWidget);
      expect(find.text('Bolts build your road.'), findsOneWidget);
      expect(find.text('3 Bolts a tile'), findsOneWidget);
    });

    testWidgets('the price is 3 Bolts at 4 players and 2 at 8, with that many bolts drawn', (tester) async {
      await _bolts(tester, 4);
      expect(find.text('3 Bolts a tile'), findsOneWidget);
      expect(_priceBolts, findsNWidgets(3));
      await tester.pumpWidget(const SizedBox.shrink());
      final eight = await _bolts(tester, 8);
      expect(eight.plan.price, 2);
      expect(find.text('2 Bolts a tile'), findsOneWidget);
      expect(find.text('3 Bolts a tile'), findsNothing);
      expect(_priceBolts, findsNWidgets(2));
      expect(find.byKey(_winningKey), findsOneWidget, reason: '5 to 8 players seat everyone: two teams, as at 2 to 4');
      expect(find.byKey(_otherKey), findsOneWidget);
      expect(find.text('Shape Race pays'), findsOneWidget);
    });

    testWidgets('the last game multiplier is the plan\'s', (tester) async {
      final pump = await _bolts(tester, 4);
      expect(pump.plan.lastGameMultiplier, 2);
      expect(find.text('The last game pays x${pump.plan.lastGameMultiplier}'), findsOneWidget);
    });

    testWidgets('a Kids night says the same words as any other night', (tester) async {
      await _bolts(tester, 4);
      final plain = _words(tester);
      await tester.pumpWidget(const SizedBox.shrink());
      await _bolts(tester, 4, kids: true);
      expect(_words(tester), plain);
    });

    testWidgets('on the phone host the card and the banner stay clear of Skip', (tester) async {
      await _bolts(tester, 1, phone: true, size: const Size(852, 393));
      final skip = tester.getRect(find.byKey(openingSkipButtonKey));
      expect(tester.getRect(find.byKey(_panelKey)).overlaps(skip), isFalse, reason: 'panel and Skip');
      expect(tester.getRect(find.byKey(_bannerKey)).overlaps(skip), isFalse, reason: 'banner and Skip');
    });
  });

  group('the short version', () {
    testWidgets('a short plan shows the one frame, and a long plan never does', (tester) async {
      final pump = OpeningPump(4, long: false);
      await pump.open(tester);
      expect(find.byKey(openingShortFrameKey), findsOneWidget);
      expect(find.byKey(openingRootKey), findsOneWidget);
      expect(find.byKey(openingSkipButtonKey), findsOneWidget);
      expect(find.text('City Rush'), findsOneWidget);
      expect(find.text('Meet the city'), findsNothing);
      await tester.pumpWidget(const SizedBox.shrink());
      final long = OpeningPump(4);
      await long.open(tester);
      expect(find.byKey(openingShortFrameKey), findsNothing);
      expect(find.text('Meet the city'), findsOneWidget);
    });

    testWidgets('at 4 players: the goal, game 1 and the price in one frame', (tester) async {
      final pump = OpeningPump(4, long: false);
      await pump.open(tester);
      await pump.at(tester, _inShort);
      expect(find.text('Build your road.'), findsOneWidget);
      expect(find.text('Closest to the Plaza after 5 games wins.'), findsOneWidget);
      expect(find.text('Game 1: Shape Race'), findsOneWidget);
      expect(find.text('3 Bolts a tile'), findsOneWidget);
    });

    testWidgets('at 8 players the price is 2, and with no game 1 there is no banner', (tester) async {
      final pump = OpeningPump(8, long: false, game: null);
      await pump.open(tester);
      await pump.at(tester, _inShort);
      expect(find.text('2 Bolts a tile'), findsOneWidget);
      expect(find.textContaining('Game 1'), findsNothing);
      expect(find.text('Closest to the Plaza after 5 games wins.'), findsOneWidget);
    });

    testWidgets('solo reads "Reach the Plaza"', (tester) async {
      final pump = OpeningPump(1, long: false);
      await pump.open(tester);
      expect(find.text('Reach the Plaza in 5 games.'), findsOneWidget);
      expect(find.textContaining('Closest'), findsNothing);
    });

    testWidgets('it ends on Next with ranToEnd, never on time', (tester) async {
      final pump = OpeningPump(4, long: false);
      await pump.open(tester);
      await pump.at(tester, 60);
      expect(pump.results, isEmpty);
      expect(find.byKey(openingShortFrameKey), findsOneWidget);
      await pump.next(tester);
      await pump.settle(tester);
      expect(pump.results, [OpeningResult.ranToEnd]);
      expect(find.byKey(openingShortFrameKey), findsNothing);
    });

    testWidgets('Skip ends it once with skipped', (tester) async {
      final pump = OpeningPump(4, long: false);
      await pump.open(tester);
      await pump.at(tester, 3);
      await tester.tap(find.byKey(openingSkipButtonKey));
      await pump.settle(tester);
      expect(pump.results, [OpeningResult.skipped]);
      expect(find.byKey(openingRootKey), findsNothing);
    });
  });

  group('no overflow in beat 4 and the short version', () {
    final cases = [
      (label: '960x540 TV', size: const Size(960, 540), phone: false),
      (label: '852x393 phone host', size: const Size(852, 393), phone: true),
      (label: '640x360 phone host', size: const Size(640, 360), phone: true),
    ];
    for (final c in cases) {
      for (final count in [1, 4, 8]) {
        for (final long in [true, false]) {
          testWidgets('${c.label}, $count players, ${long ? 'beat 4' : 'short'}', (tester) async {
            final pump = OpeningPump(count, phone: c.phone, long: long);
            await pump.open(tester, size: c.size);
            if (long) {
              await _toBoltsCard(tester, pump);
            } else {
              await pump.at(tester, _inShort);
            }
            expect(tester.takeException(), isNull, reason: 'no overflow');
            final frame = tester.getRect(find.byKey(openingRootKey));
            bool inside(Rect r) => frame.inflate(0.5).contains(r.topLeft) && frame.inflate(0.5).contains(r.bottomRight);
            expect(inside(tester.getRect(find.byKey(openingSkipButtonKey))), isTrue, reason: 'Skip in frame');
            final texts = find.descendant(of: find.byKey(openingRootKey), matching: find.byType(Text));
            for (final element in texts.evaluate()) {
              final rect = tester.getRect(find.byWidget(element.widget));
              expect(inside(rect), isTrue, reason: '"${(element.widget as Text).data}" $rect in $frame');
            }
          });
        }
      }
    }
  });
}
