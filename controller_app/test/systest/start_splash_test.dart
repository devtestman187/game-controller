import 'package:controller/src/home/home_text.dart';
import 'package:controller/src/providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/party_host.dart' as party;

import '../support/pump_app.dart';

/// S-start-splash (docs/test/system-test-plan.md, startseq cases): the title beat on the phone's cold start. The
/// shared harness zeroes the beat's minimum, so these tests put the real 0.8 s back. [pumpApp] itself spends 0.5 s of
/// fake time settling, so the clock below starts at 0.5 s.
const _beat = Duration(milliseconds: 800);

final _title = find.byType(party.TitleScene);
final _consent = find.byKey(const Key('crashConsentDialog'));

/// Whether Home with its three role buttons is on screen.
bool _homeShown() =>
    find.text(HomeText.joinGame).evaluate().isNotEmpty &&
    find.text(HomeText.playHere).evaluate().isNotEmpty &&
    find.text(HomeText.displayHere).evaluate().isNotEmpty;

Future<TestApp> _launch(WidgetTester tester, {required bool paired, Duration reconnect = Duration.zero}) => pumpApp(
  tester,
  paired: paired,
  toConnect: false,
  reconnectWait: reconnect,
  launchTitle: _beat,
  extra: [
    launchConsentAskProvider.overrideWithValue(true),
    party.crashAvailableProvider.overrideWithValue(true),
  ],
);

void main() {
  testWidgets('S-start-splash: cold launch, not paired: the title shows at least 0.8 s, then Home with its buttons', (
    tester,
  ) async {
    await _launch(tester, paired: false);
    // 0.5 s in.
    expect(_title, findsOneWidget, reason: 'the title is the first thing shown');
    expect(_homeShown(), isFalse);
    await tester.pump(const Duration(milliseconds: 200));
    // 0.7 s in: still inside the 0.8 s minimum, though the reconnect answered at once.
    expect(_title, findsOneWidget);
    expect(find.text(HomeText.joinGame), findsNothing);
    await tester.pump(const Duration(milliseconds: 400));
    // 1.1 s in.
    expect(_homeShown(), isTrue, reason: 'Home with Join a Game, Play here and Display here');
    expect(_title, findsOneWidget, reason: 'Home\'s background is the title scene');
    // The title rises on Home's first frame.
    await tester.pump(const Duration(milliseconds: 50));
    expect(tester.widget<party.TitleScene>(_title).stage, party.TitleStage.home);
  });

  testWidgets('S-start-splash: paired: the title, then the pad, then the consent prompt is visible', (tester) async {
    await _launch(tester, paired: true);
    expect(_title, findsOneWidget, reason: 'the title first');
    expect(_consent, findsNothing);
    await tester.pump(const Duration(milliseconds: 200));
    expect(_title, findsOneWidget, reason: 'still within the 0.8 s minimum');
    expect(_consent, findsNothing);
    await tester.pump(const Duration(milliseconds: 600));
    // 1.3 s in: the 0.3 s fade after the minimum is over.
    expect(_title, findsNothing, reason: 'the title has faded to the pad');
    expect(find.byKey(const Key('floatingDots')), findsOneWidget, reason: 'the pad is there');
    expect(_consent, findsOneWidget, reason: 'then the consent prompt');
  });

  testWidgets('S-start-splash: the consent prompt fires only after the title is gone', (tester) async {
    await _launch(tester, paired: true);
    var promptAt = -1;
    var titleGoneAt = -1;
    for (var step = 0; step < 40; step++) {
      if (titleGoneAt < 0 && _title.evaluate().isEmpty) titleGoneAt = step;
      if (promptAt < 0 && _consent.evaluate().isNotEmpty) {
        promptAt = step;
        expect(_title, findsNothing, reason: 'the prompt is never hidden under the title');
      }
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(promptAt, greaterThan(-1), reason: 'the prompt was asked');
    expect(titleGoneAt, greaterThan(-1), reason: 'the title left');
    expect(titleGoneAt, lessThanOrEqualTo(promptAt));
  });

  testWidgets('S-start-splash: a tap skips the beat, not the reconnect', (tester) async {
    // Not paired: the reconnect answers at once, so the tap ends the 0.8 s minimum.
    await _launch(tester, paired: false);
    await tester.tap(_title);
    await tester.pump(const Duration(milliseconds: 50));
    expect(_homeShown(), isTrue, reason: 'Home came before the 0.8 s mark (now 0.6 s)');
  });

  testWidgets('S-start-splash: a tap does not cut the reconnect short', (tester) async {
    // Paired, with the remembered TV not found for 1 s: the route choice waits for that answer.
    await _launch(tester, paired: true, reconnect: const Duration(seconds: 1));
    await tester.tap(_title);
    await tester.pump(const Duration(milliseconds: 300));
    // 0.8 s in: past the minimum, before the reconnect's answer.
    expect(_title, findsOneWidget, reason: 'the title waits for the reconnect');
    expect(_consent, findsNothing);
    await tester.pump(const Duration(milliseconds: 900));
    // 1.7 s in: answer at 1.0 s, fade done at 1.3 s.
    expect(_title, findsNothing);
    expect(_consent, findsOneWidget);
  });

  testWidgets('S-start-splash: reduced motion gives the still frame, then Home', (tester) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await _launch(tester, paired: false);
    expect(_title, findsOneWidget, reason: 'the still frame');
    expect(tester.binding.hasScheduledFrame, isFalse, reason: 'nothing moves under reduced motion');
    expect(_homeShown(), isFalse);
    await tester.pump(const Duration(milliseconds: 600));
    expect(_homeShown(), isTrue);
  });
}
