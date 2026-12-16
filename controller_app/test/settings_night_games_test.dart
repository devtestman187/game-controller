// ignore_for_file: implementation_imports
import 'package:controller/src/host/phone_host.dart';
import 'package:controller/src/ui/settings_screen.dart' show SettingsScreen;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/party_host.dart' as party;
import 'package:party_host/src/night/night_awards.dart' show NightAward;
import 'package:party_host/src/night/night_settings.dart' show NightSettings;
import 'package:party_host/src/night/night_state.dart' show NightLength;
import 'package:party_host/src/night/party_night.dart' show partyNightProvider;
import 'package:party_host/src/night/variant.dart' show VariantGame;
import 'package:party_host/src/ui/rally_game_screen.dart' show RallyGameScreen;
import 'package:party_host/src/ui/variant_round.dart' show openVariantRound;

import 'support/host_app.dart';
import 'support/joined.dart';
import 'support/pump_app.dart';
import 'support/readability_probe.dart';
import 'support/test_font.dart';

/// Race bar S5c: the phone's Settings has a "Party night games" section for a phone that hosts, with the night's game
/// rows (Wind-Up Rally laps and so on). It edits the settings of the night this phone hosts, live.
const _title = 'Party night games';

/// A pool that names Wind-Up Rally, which is what shows the rally's rows.
const _rallyNight = NightSettings(pool: {'windUpRally'});

void main() {
  setUpAll(loadPuzzles);
  setUpAll(loadHostFonts);
  setUpAll(loadIconFont);

  testWidgets('a joined phone has no Party night games section', (tester) async {
    await joined(tester);
    await openSettings(tester);
    expect(find.text('Haptics'), findsWidgets, reason: 'the settings are open');
    await scrollTo(tester, find.text('About'));
    expect(find.text(_title), findsNothing, reason: 'a phone that only joined has no night to set');
    expect(find.byKey(const Key('setupRallyLaps-3'), skipOffstage: false), findsNothing);
  });

  testWidgets('a hosting phone shows the Party night games section', (tester) async {
    final host = await _hostOpeningSettings(tester);
    await scrollTo(tester, find.text(_title));
    expect(find.text(_title), findsOneWidget, reason: 'a hosting phone has the section');
    await tester.runAsync(host.dispose);
  });

  testWidgets('a change in the section reaches the night settings and the next round', (tester) async {
    final host = await _hostOpeningSettings(tester);
    final container = _container(tester);
    // A night in progress: the rows stay editable, as the setup's would not be.
    container.read(party.nightSettingsProvider.notifier).update(_rallyNight);
    container.read(partyNightProvider.notifier).start(length: NightLength.three, awards: _awards);
    await tester.pump();
    expect(container.read(party.nightSettingsProvider).rallyLaps, 5, reason: 'the default');

    await scrollTo(tester, find.byKey(const Key('setupRallyLaps-3')));
    await tester.tap(find.byKey(const Key('setupRallyLaps-3')));
    await tester.pump();
    final settings = container.read(party.nightSettingsProvider);
    expect(settings.rallyLaps, 3, reason: 'the row saves through the night settings');
    final next = openVariantRound(VariantGame.windUpRally, settings: settings) as RallyGameScreen;
    expect(next.laps, 3, reason: 'the next round is built from the saved settings');
    await tester.runAsync(host.dispose);
  });

  testWidgets('the Party night games section passes the readability probe', (tester) async {
    for (final size in const [Size(640, 360), Size(844, 390)]) {
      final host = await _hostOpeningSettings(tester, screen: size);
      _container(tester).read(party.nightSettingsProvider.notifier).update(_rallyNight);
      await tester.pump();
      await scrollTo(tester, find.text(_title));
      final failing = <String>[];
      // The page scrolls, so a text at its edge is cut by the viewport by design: size, lines and a known font are
      // checked for the section's own texts (the other sections are other slices' business) at every scroll step.
      var measured = 0;
      for (var step = 0; step < 8; step++) {
        final own = _sectionTexts(tester);
        final rows = probeReadability(tester, screen: 'partyNightGames$step', size: '${size.width.toInt()}');
        for (final r in rows.where((r) => own.contains(r.text))) {
          measured++;
          if (r.fontUnknown || r.px < r.floor - 0.01 || r.lines > maxLines) failing.add('${r.key}: ${r.failure}');
        }
        await tester.drag(find.byType(Scrollable).first, const Offset(0, -150));
        await tester.pump();
      }
      expect(measured, greaterThan(10), reason: 'the rows were measured at $size');
      expect(failing, isEmpty, reason: 'every text reaches its floor and at most 2 lines at $size');
      await tester.runAsync(host.dispose);
      await tester.pumpWidget(const SizedBox.shrink());
    }
  });
}

/// The texts of the rows now built inside the section, and its title, folded as the probe folds them.
Set<String> _sectionTexts(WidgetTester tester) {
  String fold(String s) {
    final one = s.replaceAll(RegExp(r'\s+'), ' ').trim();
    return one.length > 60 ? one.substring(0, 60) : one;
  }

  return {
    fold(_title),
    for (final t in tester.widgetList<Text>(
      find.descendant(of: find.byType(party.NightGameRows), matching: find.byType(Text)),
    ))
      fold(t.data ?? t.textSpan?.toPlainText() ?? ''),
  };
}

/// The app's one container, found from the open Settings screen (the controller screen is under it, off the tree).
ProviderContainer _container(WidgetTester tester) =>
    ProviderScope.containerOf(tester.element(find.byType(SettingsScreen)));

const _awards = [NightAward.bestHelper, NightAward.comeback, NightAward.sharpshooter];

/// This phone hosting, with its Settings open.
Future<PhoneHost> _hostOpeningSettings(WidgetTester tester, {Size screen = const Size(852, 393)}) async {
  await pumpHostApp(tester, screen: screen);
  final host = await enterHostMode(tester);
  await openSettings(tester);
  return host;
}
