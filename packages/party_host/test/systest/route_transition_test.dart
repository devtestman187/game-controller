import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/party_host.dart';
import 'package:party_host/src/night/city_stop_provider.dart';
import 'package:party_host/src/night/night_flow.dart';
import 'package:party_host/src/night/night_flow_provider.dart';
import 'package:party_host/src/night/night_settings.dart';

import 'maphome_tv_support.dart';
import 'systest_support.dart';

/// S-route (docs/test/system-test-plan.md, transitions cases): a City Rush night on a TV host goes from map home into a
/// game round and back to map home. Every page comes in with the look's fade and slight scale, so the game page is
/// partly faded half-way in, and no page is left half faded once the way back to the map has settled.
void main() {
  systestWidgets('S-route: map home -> a game round -> back to map home, with the new page transition', (tester) async {
    final rig = await openTv(tester, 3, picker: NightPicker.shuffle, overrides: gameScreenOverrides());
    const settings = NightSettings(
      picker: NightPicker.shuffle,
      length: NightLength.five,
      cityRush: true,
      pool: {'bumperRound'},
    );
    rig.container.read(nightSettingsProvider.notifier).update(settings);
    final flow = rig.container.read(nightFlowControllerProvider)!;
    try {
      expect(key('nightMapHome'), findsOneWidget, reason: 'the night starts on map home');
      expect(_opacityAbove(tester, key('nightMapHome')).every((o) => o == 1), isTrue);

      // Game 1 is played to its stop, and the stop is closed: map home offers Start game 2.
      await playGame(rig, 1);
      await rig.finishStop(1, picks: everyoneSaves(rig));
      await tester.pump();
      expect(key('mapHomeStartGame'), findsOneWidget, reason: 'the way into round 2 is on map home');

      // Start game 2 pushes the game page: half-way in it is partly transparent under its scale.
      await tester.tap(key('mapHomeStartGame'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 150));
      expect(find.byType(GameScreen), findsOneWidget, reason: 'the picked game opens');
      final midFade = _opacityAbove(tester, find.byType(GameScreen));
      expect(midFade.where((o) => o > 0 && o < 1), isNotEmpty, reason: 'the game page fades in half-way');

      // Once the push has finished, the game page is fully shown.
      await tester.pump(const Duration(milliseconds: 500));
      expect(_opacityAbove(tester, find.byType(GameScreen)).every((o) => o == 1), isTrue);

      // Round 2 ends and the stop closes: back on map home, the game page gone, and map home fully shown.
      rig.container
          .read(partyNightProvider.notifier)
          .recordRound(rig.solo({for (final (i, id) in rig.seats.indexed) id: rig.seats.length - i}));
      flow
        ..roundEnded()
        ..next()
        ..next();
      await rig.t.until(() => rig.container.read(cityStopProvider) != null);
      await rig.finishStop(2, picks: everyoneSaves(rig));
      await tester.pump();
      expect(flow.flow.stage, NightStage.howTo, reason: 'the stop ends in round 3\'s how-to card');

      // The game page leaves on its own when its round ends; here the test takes it back, as the game does. Half-way
      // out it is partly transparent again, and once the pop has finished the map home is fully shown.
      Navigator.of(tester.element(find.byType(GameScreen))).pop();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 150));
      final popFade = _opacityAbove(tester, find.byType(GameScreen));
      expect(popFade.where((o) => o > 0 && o < 1), isNotEmpty, reason: 'the game page fades out half-way');

      await tester.pump(const Duration(milliseconds: 500));
      expect(key('nightMapHome'), findsOneWidget, reason: 'back on the map');
      expect(find.byType(GameScreen), findsNothing, reason: 'the game page has gone');
      expect(_opacityAbove(tester, key('nightMapHome')).every((o) => o == 1), isTrue);
      expect(tester.takeException(), isNull);
    } finally {
      await tester.pumpWidget(const SizedBox.shrink());
    }
  });
}

/// The opacity of every fade above [finder]'s widget (the page's own transition, when it is a route).
Iterable<double> _opacityAbove(WidgetTester tester, Finder finder) => tester
    .widgetList<FadeTransition>(find.ancestor(of: finder, matching: find.byType(FadeTransition)))
    .map((fade) => fade.opacity.value);
