import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/party_host.dart' as party;

import 'support/pump_app.dart';
import 'support/test_font.dart';
import 'touch_targets_test.dart' show minTargetDp;

/// The two landscape phone sizes the connection row must read at: the smallest the app runs at (568x320) and the
/// landscape phone the owner measured the old chip's label at (667x375). topbar1: the bar's chip is the menu's connection
/// row (`partyMenuTv`), opened from the three dots.
const _chipScreens = {'568x320': Size(568, 320), '667x375': Size(667, 375)};

void main() {
  // The menu is laid out in the look's own fonts; the box font is wider and would overflow.
  setUpAll(loadHostFonts);

  Future<void> openMenu(WidgetTester tester) async {
    await tester.tap(find.byKey(const Key('floatingDots')));
    await settle(tester);
  }

  for (final entry in _chipScreens.entries) {
    for (final tv in [false, true]) {
      final where = '${entry.key} in the ${tv ? 'TV' : 'menu'} look';
      testWidgets('the connection row is visible, inside the screen, at least 48 dp square and its label is not cut '
          'at $where', (tester) async {
        final app = await pumpApp(
          tester,
          paired: true,
          screen: entry.value,
          extra: [if (tv) party.toyTvProvider.overrideWithValue(true)],
        );
        app.client.emit(connected);
        await settle(tester);
        await openMenu(tester);
        expect(tester.takeException(), isNull, reason: 'a layout error was thrown at $where');

        final row = find.byKey(const Key('partyMenuTv'));
        expect(row, findsOneWidget, reason: 'no connection row at $where');
        final rect = tester.getRect(row);
        final bounds = Offset.zero & entry.value;
        expect(
          bounds.contains(rect.topLeft) && rect.right <= bounds.right && rect.bottom <= bounds.bottom,
          isTrue,
          reason: 'the row $rect lies outside the screen $bounds at $where',
        );
        expect(rect.width, greaterThanOrEqualTo(minTargetDp), reason: 'row width ${rect.size} at $where');
        expect(rect.height, greaterThanOrEqualTo(minTargetDp), reason: 'row height ${rect.size} at $where');

        final labels = find.descendant(of: row, matching: find.byType(Text));
        expect(labels, findsWidgets, reason: 'the connection row has no label at $where');
        for (final label in labels.evaluate()) {
          final paragraph = tester.renderObject<RenderParagraph>(find.byWidget(label.widget));
          expect(
            paragraph.didExceedMaxLines,
            isFalse,
            reason: 'the row label "${paragraph.text.toPlainText()}" is cut at $where (row $rect)',
          );
        }
      });
    }
  }

  testWidgets('the connection row at 568x320 in the menu look has the label it shows at 700x400', (tester) async {
    List<String> rowTexts() => find
        .descendant(of: find.byKey(const Key('partyMenuTv')), matching: find.byType(Text))
        .evaluate()
        .map((e) => (e.widget as Text).data!)
        .toList();

    final narrow = await pumpApp(tester, paired: true, screen: const Size(568, 320));
    narrow.client.emit(connected);
    await settle(tester);
    await openMenu(tester);
    final narrowTexts = rowTexts();
    expect(narrowTexts, isNotEmpty);

    final wide = await pumpApp(tester, paired: true, screen: const Size(700, 400));
    wide.client.emit(connected);
    await settle(tester);
    // The second app may reuse the first one's open menu: open it only if it is shut.
    if (find.byKey(const Key('partyMenuTv')).evaluate().isEmpty) await openMenu(tester);
    expect(rowTexts(), narrowTexts);
  });
}
