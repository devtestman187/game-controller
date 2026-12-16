import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/party_host.dart';
import 'package:party_host/src/night/night_flow_provider.dart';
import 'package:party_host/src/night/night_settings.dart';

import 'maphome_tv_support.dart';
import 'systest_support.dart';

/// A City Rush night's settings for the case here.
const _city = NightSettings(
  picker: NightPicker.shuffle,
  length: NightLength.five,
  cityRush: true,
  pool: {'bumperRound'},
);

void main() {
  systestWidgets(
    'the map home has a Settings button at the how-to card, not during the stop, and it opens Game settings',
    (tester) async {
      final rig = await openTv(tester, 3, picker: NightPicker.shuffle, overrides: gameScreenOverrides());
      rig.container.read(nightSettingsProvider.notifier).update(_city);
      final flow = rig.container.read(nightFlowControllerProvider)!;

      flow.startNow();
      rig.container
          .read(partyNightProvider.notifier)
          .recordRound(rig.solo({for (final (i, id) in rig.seats.indexed) id: 9 - i}));
      flow
        ..roundEnded()
        ..next()
        ..next();
      await rig.t.until(() => flow.isStopActive);
      await tester.pump();
      expect(key('nightMapHome'), findsOneWidget, reason: 'a City Rush night is on the map home');
      expect(key('nightSettings'), findsNothing, reason: 'nothing to set while the stop runs');

      await rig.finishStop(1, picks: everyoneSaves(rig));
      await tester.pump();
      expect(key('mapHomeStartGame'), findsOneWidget, reason: 'the way on is up');
      expect(key('nightSettings'), findsOneWidget, reason: 'the Settings button comes with it');
      expect(tester.widget<HostButton>(key('nightSettings')).label, 'Settings');

      await tester.tap(key('nightSettings'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text('Game settings'), findsOneWidget, reason: 'the button opens the screen');
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );
}
