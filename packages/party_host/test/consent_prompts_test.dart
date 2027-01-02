import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/party_host.dart';
import 'package:party_host/testing.dart';

import 'support/host_harness.dart';

/// The two consent prompts (design sentry-consent.md): asked one at a time,
/// crash reports first, and only where an answer can do something.
void main() {
  late FakeCrashReporter crash;

  setUp(() {
    crash = FakeCrashReporter();
    CrashReports.use(crash);
  });

  /// The providers under the harness's screen, for the answers it saved.
  ProviderContainer consentContainer(WidgetTester tester) =>
      ProviderScope.containerOf(tester.element(find.byKey(const Key('ask'))));

  test('the crash prompt names the device details a report holds', () {
    expect(
      ConsentText.crashBody,
      contains(
        'and the device model. It also includes technical details about the device that help find the cause, '
        'such as memory, storage, battery level, screen size, processor and kind of connection (Wi-Fi or not). '
        'No names',
      ),
    );
  });

  testWidgets('with no DSN in the build, the launch asks only about stats', (tester) async {
    final fake = await pumpHost(tester, screen: const _AskScreen());
    await tester.tap(find.byKey(const Key('ask')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('crashConsentDialog')), findsNothing, reason: 'no report can be sent from this build');
    expect(find.byKey(const Key('consentDialog')), findsOneWidget);

    await tester.tap(find.byKey(const Key('consentYes')));
    await tester.pumpAndSettle();
    final container = consentContainer(tester);
    expect(container.read(prefsProvider).getBool('statsConsent'), isTrue);
    expect(container.read(prefsProvider).getBool('crashConsent2'), isNull);
    expect(fake.stats.consents, [true], reason: 'the running host\'s stats follow the answer');

    // Both questions are answered now (the crash one was never asked), so the
    // next launch asks nothing.
    await tester.tap(find.byKey(const Key('ask')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('consentDialog')), findsNothing);
  });

  testWidgets('with a DSN in the build, the crash question comes first and then the stats one', (tester) async {
    final fake = await pumpHost(
      tester,
      screen: const _AskScreen(),
      overrides: [crashAvailableProvider.overrideWithValue(true), crashReporterProvider.overrideWithValue(crash)],
    );
    await tester.tap(find.byKey(const Key('ask')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('crashConsentDialog')), findsOneWidget);
    expect(find.byKey(const Key('consentDialog')), findsNothing, reason: 'one question at a time, crash reports first');

    await tester.tap(find.byKey(const Key('crashYes')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('crashConsentDialog')), findsNothing);
    expect(find.byKey(const Key('consentDialog')), findsOneWidget, reason: 'then the stats question');

    await tester.tap(find.byKey(const Key('consentNo')));
    await tester.pumpAndSettle();
    final container = consentContainer(tester);
    expect(container.read(consentProvider).crash, isTrue);
    expect(container.read(consentProvider).stats, isFalse);
    expect(container.read(prefsProvider).getBool('crashConsent2'), isTrue);
    expect(container.read(prefsProvider).getBool('statsConsent'), isFalse);
    expect(crash.enabled, isTrue, reason: 'the yes turns reports on at once');
    expect(fake.stats.consents, [false]);
  });

  testWidgets('the first host\'s prompt takes a thumb and nothing else', (tester) async {
    await pumpHost(tester, screen: const _AskScreen(touchOnly: true));
    await tester.tap(find.byKey(const Key('ask')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('consentDialog')), findsOneWidget);

    await tester.sendKeyEvent(LogicalKeyboardKey.select);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('consentDialog')), findsOneWidget, reason: 'no key reaches either button');
    expect(
      consentContainer(tester).read(prefsProvider).getBool('statsConsent'),
      isNull,
      reason: 'nothing was answered',
    );

    await tester.tap(find.byKey(const Key('consentNo')));
    await tester.pumpAndSettle();
    expect(consentContainer(tester).read(prefsProvider).getBool('statsConsent'), isFalse);
  });

  /// The prompt open over the asker, and the providers under it.
  Future<ProviderContainer> openCrashPrompt(WidgetTester tester) async {
    await pumpHost(
      tester,
      screen: const _CrashAskScreen(),
      overrides: [crashAvailableProvider.overrideWithValue(true), crashReporterProvider.overrideWithValue(crash)],
    );
    await tester.tap(find.byKey(const Key('ask')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('crashConsentDialog')), findsOneWidget);
    return ProviderScope.containerOf(tester.element(find.byKey(const Key('ask'))));
  }

  /// Asserts nothing answered the question: no answer in the providers, none
  /// saved, and the reporter never touched.
  void expectUnanswered(ProviderContainer ref) {
    expect(ref.read(consentProvider).crash, isNull, reason: 'the question is still open');
    expect(ref.read(prefsProvider).getBool('crashConsent2'), isNull, reason: 'nothing was saved');
    expect(crash.enableCount, 0);
    expect(crash.disableCount, 0, reason: 'the reporter was left as it was');
  }

  testWidgets('"Don\'t send" answers no, saves it, and keeps reports off', (tester) async {
    final ref = await openCrashPrompt(tester);

    await tester.tap(find.byKey(const Key('crashNo')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('crashConsentDialog')), findsNothing, reason: 'the answer closes the prompt');
    expect(ref.read(consentProvider).crash, isFalse);
    expect(ref.read(prefsProvider).getBool('crashConsent2'), isFalse);
    expect(crash.disableCount, 1, reason: 'the answer reaches the reporter once');
    expect(crash.enableCount, 0, reason: 'no never starts reports');
    expect(crash.enabled, isFalse);
  });

  testWidgets('Esc does not answer the crash question', (tester) async {
    final ref = await openCrashPrompt(tester);

    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('crashConsentDialog')), findsOneWidget, reason: 'the prompt stays up');
    expectUnanswered(ref);
  });

  testWidgets('back does not answer the crash question', (tester) async {
    final ref = await openCrashPrompt(tester);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    // A back closes the dialog itself, as it closes any dialog; the question
    // stays unanswered, so the next launch asks it again.
    expect(find.byKey(const Key('crashConsentDialog')), findsNothing);
    expectUnanswered(ref);
  });
}

/// A host screen with one button that opens this instance's consent questions,
/// as an app's first launch does.
class _AskScreen extends ConsumerWidget {
  const _AskScreen({this.touchOnly = false});

  /// Whether the prompts take a thumb only, as the phone's first host does.
  final bool touchOnly;

  @override
  Widget build(BuildContext context, WidgetRef ref) => Scaffold(
    body: Center(
      child: HostButton(
        key: const Key('ask'),
        label: 'Ask',
        onPressed: () async {
          await askConsents(context, ref, touchOnly: touchOnly);
        },
      ),
    ),
  );
}

/// A host screen with one button that opens the crash question, as an app's
/// first launch does.
class _CrashAskScreen extends ConsumerWidget {
  const _CrashAskScreen();

  @override
  Widget build(BuildContext context, WidgetRef ref) => Scaffold(
    body: Center(
      child: HostButton(
        key: const Key('ask'),
        label: 'Ask',
        onPressed: () async {
          await askCrashConsent(context, ref);
        },
      ),
    ),
  );
}
