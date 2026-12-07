import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/party_host.dart' as party;

import 'support/pump_app.dart';
import 'support/test_font.dart';
import 'touch_targets_test.dart' show minTargetDp, targetScreens;

/// The landscape phone the owner measured the pill's label at.
const _landscape = Size(667, 375);

/// topbar1: the bar's connection chip is the menu's connection row (`partyMenuTv`) on a joined phone. The row is opened
/// from the three dots.
void main() {
  // The menu is laid out in the look's own fonts; the box font is wider and would overflow.
  setUpAll(loadHostFonts);

  Future<void> openMenu(WidgetTester tester) async {
    await tester.tap(find.byKey(const Key('floatingDots')));
    await settle(tester);
  }

  for (final tv in [false, true]) {
    final look = tv ? 'TV' : 'menu';
    testWidgets('the connected row is at least 48 dp square and its label is not cut at 667x375 in the $look look', (
      tester,
    ) async {
      final app = await pumpApp(
        tester,
        paired: true,
        screen: _landscape,
        extra: [if (tv) party.toyTvProvider.overrideWithValue(true)],
      );
      app.client.emit(connected);
      await settle(tester);
      await openMenu(tester);
      final row = find.byKey(const Key('partyMenuTv'));
      final size = tester.getSize(row);
      expect(size.width, greaterThanOrEqualTo(minTargetDp), reason: 'row width $size');
      expect(size.height, greaterThanOrEqualTo(minTargetDp), reason: 'row height $size');
      final labels = find.descendant(of: row, matching: find.byType(Text));
      expect(labels, findsWidgets, reason: 'the connection row has its labels');
      for (final label in labels.evaluate()) {
        final paragraph = tester.renderObject<RenderParagraph>(find.byWidget(label.widget));
        expect(paragraph.didExceedMaxLines, isFalse, reason: 'the row label "${paragraph.text.toPlainText()}" is cut');
      }
    });
  }

  for (final entry in targetScreens.entries) {
    for (final tv in [false, true]) {
      testWidgets('the connected row is at least 48 dp square at ${entry.key} in the ${tv ? 'TV' : 'menu'} look', (
        tester,
      ) async {
        final app = await pumpApp(
          tester,
          paired: true,
          screen: entry.value,
          extra: [if (tv) party.toyTvProvider.overrideWithValue(true)],
        );
        app.client.emit(connected);
        await settle(tester);
        // The portrait phone asks to be turned and shows no corner, so no menu.
        if (entry.value.height > entry.value.width && find.byKey(const Key('floatingDots')).evaluate().isEmpty) return;
        await openMenu(tester);
        final row = find.byKey(const Key('partyMenuTv'));
        final size = tester.getSize(row);
        expect(size.width, greaterThanOrEqualTo(minTargetDp), reason: 'row width $size');
        expect(size.height, greaterThanOrEqualTo(minTargetDp), reason: 'row height $size');
        // B-044 control: at 568x320 in the TV look the old chip was 35.9x48, below 48 dp wide.
      });
    }
  }
}
