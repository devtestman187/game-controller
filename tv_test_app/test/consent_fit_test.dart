import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/party_host.dart';

import 'support/pump_app.dart';

/// The crash reports prompt on a TV: a remote's viewer sees all of it at once,
/// nothing cut off and nothing to scroll, also with large text.
void main() {
  for (final scale in [1.0, 1.3]) {
    testWidgets('the whole crash prompt is on a 960x540 TV at text scale $scale', (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await pumpApp(tester, consent: null, crashAvailable: true);
      expect(tester.takeException(), isNull);

      final text = find.text(ConsentText.crashBody);
      final body = tester.renderObject<RenderParagraph>(text);
      expect(
        body.size.height,
        greaterThanOrEqualTo(body.getMaxIntrinsicHeight(body.size.width) - 0.5),
        reason: 'no line of the text is cut off',
      );
      final dialog = tester.getRect(
        find.descendant(of: find.byKey(const Key('crashConsentDialog')), matching: find.byType(Material)).first,
      );
      for (final part in [
        text,
        find.text(ConsentText.crashQuestion),
        find.byKey(const Key('crashNo')),
        find.byKey(const Key('crashYes')),
      ]) {
        final rect = tester.getRect(part);
        expect(rect.top, greaterThanOrEqualTo(dialog.top), reason: '$part');
        expect(rect.bottom, lessThanOrEqualTo(dialog.bottom), reason: '$part');
        expect(rect.left, greaterThanOrEqualTo(dialog.left), reason: '$part');
        expect(rect.right, lessThanOrEqualTo(dialog.right), reason: '$part');
      }
      final scrollables = find.descendant(
        of: find.byKey(const Key('crashConsentDialog')),
        matching: find.byType(Scrollable),
      );
      for (final state in tester.stateList<ScrollableState>(scrollables)) {
        expect(state.position.maxScrollExtent, 0, reason: 'a remote cannot scroll the text');
      }
    });
  }
}
