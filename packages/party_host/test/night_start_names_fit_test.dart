import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/party_host.dart';
import 'package:party_host/testing.dart';

import 'support/host_harness.dart';
import 'support/toy_fonts.dart';

/// The frame's body. pumpHost's default 960x540 device is the TV's frame at scale 1, with a 392 px body (DESIGN
/// section 2; MH14).
const _bodyKey = Key('hostFrameBody');

/// Nicknames of 10 to 12 letters: long for a card that sets the names several to a row.
const _names = [
  'Bartholomew',
  'Alexandrina',
  'Nightshades',
  'Marshmallow',
  'Quicksilver',
  'Thunderbolt',
  'Cinnamonroll',
  'Jellybeanie',
];

/// The seed the start card's awards are drawn from.
const _seed = 7;

class _NightInFrame extends StatelessWidget {
  const _NightInFrame({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => hostFrameBuilder(context, child);
}

Future<void> _pump(WidgetTester tester, int count) async {
  final fake = await pumpHost(
    tester,
    screen: const _NightInFrame(child: NightStartScreen(seed: _seed)),
  );
  fake.removeController('p1');
  fake.removeController('p2');
  var state = fake.state;
  for (var i = 0; i < count; i++) {
    state = withController(state, phoneInfo('p${i + 1}', i + 1, name: _names[i]));
  }
  fake.state = state;
  fake.emit();
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(loadLookFonts);

  for (final count in [7, 8]) {
    testWidgets('MH14: the night start card at the TV frame with $count long names has no overflow and no scrollable', (
      tester,
    ) async {
      await _pump(tester, count);

      expect(tester.takeException(), isNull, reason: 'nothing overflows the body');
      expect(
        find.descendant(of: find.byType(NightStartScreen), matching: find.byType(Scrollable)),
        findsNothing,
        reason: 'the night start draws no scrollable (DESIGN section 1, rule 6)',
      );
      final body = tester.getRect(find.byKey(_bodyKey));
      expect(body.height, 392, reason: 'the TV frame\'s body');
      final lines = {
        'the awards row': find.byType(AwardTile).last,
        'the last badge': find.descendant(of: find.byType(NightStartScreen), matching: find.byType(PlayerBadge)).last,
        'the pick-round line': find.text(NightText.pickRound(1)),
      };
      for (final MapEntry(key: line, value: finder) in lines.entries) {
        final rect = tester.getRect(finder);
        expect(rect.bottom, lessThanOrEqualTo(body.bottom), reason: '$line ends inside the body');
        expect(rect.right, lessThanOrEqualTo(body.right), reason: '$line ends inside the body');
      }
    });
  }

  testWidgets('MH14b: at 7 names the short last row lines up under the first columns of row 1', (tester) async {
    await _pump(tester, 7);

    double x(int i) => tester.getRect(find.text(_names[i])).left;
    for (var i = 0; i < 3; i++) {
      expect(x(4 + i), closeTo(x(i), 1), reason: 'name ${5 + i} stands under name ${1 + i}');
    }
  });
}
