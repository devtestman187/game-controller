import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/party_host.dart' as party;

import 'support/host_app.dart';
import 'support/pump_app.dart';
import 'support/test_font.dart';

/// topbar1 Part B fix round 1, item 1: the host phone's start card, seen at four screens. The code pill stands right
/// after the title and meets nothing (not the status pill at the top center, not the rounds chips, not the corner
/// buttons).
const _screens = [
  ('852x393', Size(852, 393), false),
  ('640x360', Size(640, 360), false),
  ('568x320', Size(568, 320), false),
  ('1180x820', Size(1180, 820), true),
];

Finder _k(String key) => find.byKey(Key(key));

/// Where the drawn letters of [text] end, on screen (the Text widget's own box can be wider than its letters).
double _textRight(WidgetTester tester, String text) {
  final paragraph = tester.renderObject<RenderParagraph>(find.text(text));
  final boxes = paragraph.getBoxesForSelection(TextSelection(baseOffset: 0, extentOffset: text.length));
  return paragraph.localToGlobal(Offset(boxes.last.right, 0)).dx;
}

void main() {
  setUpAll(loadHostFonts);
  setUpAll(loadPuzzles);
  setUpAll(loadIconFont);

  for (final (name, size, tablet) in _screens) {
    testWidgets('start card at $name: the code pill follows the title and meets nothing', (tester) async {
      await pumpHostApp(tester, screen: size, tablet: tablet);
      final host = await enterHostMode(tester);
      await tester.tap(_k('pickPartyNight'));
      await untilShown(tester, _k('nightStartCode'), 'The start card\'s code pill');
      await settle(tester);

      final code = tester.getRect(_k('nightStartCode'));
      final pill = tester.getRect(_k('statusPill'));
      final chips = tester.getRect(find.byType(party.RoundSegment));
      final corner = tester.getRect(_k('floatingCorner'));
      final titleRight = _textRight(tester, 'Party night');
      // ignore: avoid_print
      print('RECTS $name code=$code pill=$pill chips=$chips corner=$corner titleRight=$titleRight');

      expect(
        tester.renderObject<RenderParagraph>(find.text('Party night')).didExceedMaxLines,
        isFalse,
        reason: 'the title is whole at $name, not cut with an ellipsis',
      );
      expect(code.left, greaterThanOrEqualTo(titleRight), reason: 'the code pill follows the title');
      expect(code.left - titleRight, lessThan(40), reason: 'right after the title, as in picture S1');
      expect(code.overlaps(pill), isFalse, reason: 'code $code vs status pill $pill at $name');
      expect(code.overlaps(chips), isFalse, reason: 'code $code vs chips $chips at $name');
      expect(code.overlaps(corner), isFalse, reason: 'code $code vs corner $corner at $name');
      expect(chips.overlaps(pill), isFalse, reason: 'chips $chips vs status pill $pill at $name');
      expect(chips.overlaps(corner), isFalse, reason: 'chips $chips vs corner $corner at $name');

      await tester.runAsync(host.dispose);
    });
  }
}
