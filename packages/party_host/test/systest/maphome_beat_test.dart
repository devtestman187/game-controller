import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/party_host.dart';
import 'package:party_host/src/night/night_final.dart';
import 'package:party_host/src/night/night_flow.dart';
import 'package:party_host/src/night/night_flow_controller.dart';
import 'package:party_host/src/night/night_flow_provider.dart';
import 'package:party_host/src/night/night_settings.dart' show NightPicker;

import 'maphome_tv_support.dart';
import 'systest_support.dart';

// The last round's beat on a City Rush night where the host picks the games (MUSTHAVES item 3, no picker condition). With
// the host as picker the two game buttons show at the how-to card and the beat's frame absorbs taps, so the beat shows for
// the how-to card's wait, then lifts and the buttons start the last game.

/// How many times round [round] was started in [flow].
int _starts(NightFlowController flow, int round) =>
    flow.events.whereType<NightRoundStarted>().where((e) => e.round == round).length;

void main() {
  for (final picker in [NightPicker.host, NightPicker.rotating]) {
    systestWidgets('MH14: with $picker as picker the last how-to card shows the beat, then the buttons start game 5', (
      tester,
    ) async {
      final rig = await openTv(tester, 4, picker: picker, overrides: gameScreenOverrides());
      final flow = rig.container.read(nightFlowControllerProvider)!;
      for (var game = 1; game <= 4; game++) {
        await playGame(rig, game);
        await rig.finishStop(game, picks: everyoneSaves(rig));
      }
      await tester.pump(const Duration(milliseconds: 100));
      expect(flow.flow.stage, NightStage.howTo);
      expect(key('lastRoundBeat'), findsOneWidget, reason: 'the beat shows before the last game');
      await tester.tap(key('nightBumper'), warnIfMissed: false);
      expect(_starts(flow, 5), 0, reason: 'the beat covers the buttons while it shows');

      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.byType(NightLeaveDialog), findsNothing, reason: 'no Escape dialog under the beat');

      await tester.pump(flow.pacing.howTo + const Duration(seconds: 1));
      expect(key('lastRoundBeat'), findsNothing, reason: 'the beat lifts after the how-to card\'s wait');
      expect(key('nightBumper'), findsOneWidget, reason: 'the host\'s game buttons are there');
      await tester.tap(key('nightBumper'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(_starts(flow, 5), 1, reason: 'a tap on a game starts the last game once');

      await playGame(rig, 5);
      await rig.finishStop(5, picks: everyoneSaves(rig));
      await tester.pump();
      expect(rig.container.read(nightFinalProvider), isTrue, reason: 'the night completes');
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }
}
