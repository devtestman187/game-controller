import 'package:controller/src/providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/party_host.dart' as party;

import 'support/pump_app.dart';
import 'support/test_font.dart';

/// The crash reports prompt on a small upright phone with large text: every
/// word can be read, scrolled to where it must, and both buttons pressed.
void main() {
  setUpAll(loadHostFonts);

  testWidgets('the crash prompt fits a 360x640 phone at text scale 1.3', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final app = await pumpApp(
      tester,
      screen: const Size(360, 640),
      toConnect: false,
      extra: [launchConsentAskProvider.overrideWithValue(true), party.crashAvailableProvider.overrideWithValue(true)],
    );
    expect(tester.takeException(), isNull);

    final body = tester.renderObject<RenderParagraph>(find.text(party.ConsentText.crashBody));
    expect(
      body.size.height,
      greaterThanOrEqualTo(body.getMaxIntrinsicHeight(body.size.width) - 0.5),
      reason: 'no line of the text is cut off',
    );

    // The text's last line can be brought on screen.
    await Scrollable.ensureVisible(tester.element(find.text(party.ConsentText.crashBody)), alignment: 1);
    await tester.pump();
    expect(tester.getRect(find.text(party.ConsentText.crashBody)).bottom, lessThanOrEqualTo(640));

    for (final key in ['crashNo', 'crashYes']) {
      final button = tester.getRect(find.byKey(Key(key)));
      expect(button.top, greaterThanOrEqualTo(0), reason: key);
      expect(button.bottom, lessThanOrEqualTo(640), reason: key);
      final label = tester.renderObject<RenderParagraph>(
        find.descendant(of: find.byKey(Key(key)), matching: find.byType(RichText)),
      );
      expect(label.didExceedMaxLines, isFalse, reason: '$key: the label is whole');
    }
    await tester.tap(find.byKey(const Key('crashYes')));
    await settle(tester);
    expect(app.prefs.getBool(party.crashConsentKey), isTrue);
  });
}
