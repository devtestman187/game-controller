import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/host_app.dart';
import 'support/pump_app.dart';
import 'support/test_font.dart';

/// topbar1 review: the host menu's code row ("Code 1234" over the address) fits the smallest phone, 568x320, in the look's
/// own fonts, and its code line is cut with an ellipsis like the address line when a row is ever too narrow.
void main() {
  setUpAll(loadPuzzles);
  setUpAll(loadHostFonts);

  testWidgets('the host menu at 568x320: the code row fits its box with no overflow', (tester) async {
    await pumpHostApp(tester, screen: const Size(568, 320));
    final host = await enterHostMode(tester);
    // The game picker behind the menu overflows by 8 px at this size on its own, before any menu (not this test's
    // subject: reported separately); drop that one so only what opening the menu adds is checked.
    tester.takeException();
    await tester.tap(find.byKey(const Key('floatingDots')));
    await settle(tester);
    final row = find.byKey(const Key('partyMenuCode'));
    expect(row, findsOneWidget);
    final code = find.descendant(of: row, matching: find.textContaining('Code ${host.service.state.host.pairingCode}'));
    expect(code, findsOneWidget);
    expect(
      tester.getRect(code).right,
      lessThanOrEqualTo(tester.getRect(row).right + 0.01),
      reason: 'the code stays in its row',
    );
    expect(tester.takeException(), isNull, reason: 'opening the menu adds no RenderFlex overflow');
    await tester.runAsync(host.dispose);
  });

  testWidgets('the code line is one line cut with an ellipsis, as the address line is', (tester) async {
    await pumpHostApp(tester, screen: const Size(568, 320));
    final host = await enterHostMode(tester);
    // The picker's own 8 px overflow at this size (see the test above) is not this test's subject.
    tester.takeException();
    await tester.tap(find.byKey(const Key('floatingDots')));
    await settle(tester);
    final text = tester.widget<Text>(
      find.descendant(
        of: find.byKey(const Key('partyMenuCode')),
        matching: find.textContaining('Code ${host.service.state.host.pairingCode}'),
      ),
    );
    expect(text.maxLines, 1);
    expect(text.overflow, TextOverflow.ellipsis);
    await tester.runAsync(host.dispose);
  });
}
