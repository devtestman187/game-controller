import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/src/city/stop_cards.dart';
import 'package:party_host/src/sound_settings.dart';
import 'package:party_host/src/ui/stop_hold_ticker.dart';

import '../support/countdown_rig.dart';
import '../support/host_harness.dart';

/// The number the "Building in" count shows, the flips of its timer and the tick of each number (countdown1 c3): the
/// real stop, panel and host screen with a fake clock (`support/countdown_rig.dart`).

const _second = 1000;

/// A step that has a number just flipped: a hair over the whole second.
const _pastSecondMs = 1002;

/// How far into the second the panel's own 1 s ticker is from the hold's: it was mounted this long before the hold
/// started, so its beats fall this long after each of the hold's boundaries, never on them.
const _outOfPhaseMs = 600;

/// What the ticker is called with.
final class _Calls {
  int flips = 0;
  final numbers = <int>[];
}

StopHoldTicker _ticker(_Calls calls) => StopHoldTicker(onFlip: () => calls.flips++, onNumber: calls.numbers.add);

/// Pauses the night the way the host does: the rig's bare flow is taken into a round first, since it accepts a pause
/// only in play. The flow pauses the stop through the stop's own pausable.
bool _pauseNight(CountdownRig rig) {
  rig.flow
    ..startNow()
    ..startNow();
  return rig.flow.pause();
}

void main() {
  group('the number flips on the hold\'s own boundaries', () {
    testWidgets('the panel\'s own 1 s ticker 600 ms out of phase does not make the number late', (tester) async {
      final rig = await mountCountdown(tester);
      await rig.advance(tester, _outOfPhaseMs);
      await rig.lockEveryone(tester);
      expect(overlayNumber(tester), '5');
      await rig.advance(tester, _second - 1);
      expect(overlayNumber(tester), '5', reason: '1 ms before the boundary');
      expect(dialText(tester), '5');
      await rig.advance(tester, 3);
      expect(overlayNumber(tester), '4', reason: 'the boundary passed: the overlay flipped');
      expect(dialText(tester), '4', reason: 'and so did the dial');
      for (var n = 3; n >= 1; n--) {
        await rig.advance(tester, _second);
        expect(overlayNumber(tester), '$n');
        expect(dialText(tester), '$n');
      }
      await rig.unmount(tester);
    });

    testWidgets('the number is frozen while paused and counts on after the resume', (tester) async {
      final rig = await mountCountdown(tester);
      await rig.lockEveryone(tester);
      await rig.advance(tester, _pastSecondMs);
      expect(overlayNumber(tester), '4');
      final frozenMs = rig.controller.holdLeftMs;
      rig.controller.pause();
      await rig.advance(tester, 7 * _second);
      expect(overlayNumber(tester), '4', reason: 'the overlay stands still');
      expect(dialText(tester), '4', reason: 'and the dial');
      expect(rig.controller.holdLeftMs, frozenMs, reason: 'the hold is frozen');
      rig.controller.resume();
      await rig.advance(tester, _second + 100);
      expect(rig.controller.holdSecondsLeft, 3, reason: 'a second after the resume the hold is at 3');
      expect(overlayNumber(tester), '3');
      expect(dialText(tester), '3');
      await rig.unmount(tester);
    });
  });

  group('the ticker\'s timer', () {
    testWidgets('is one timer to the next whole second of the hold, then the next', (tester) async {
      final rig = await mountCountdown(tester);
      await rig.lockEveryone(tester);
      await rig.advance(tester, 400);
      final calls = _Calls();
      final ticker = _ticker(calls);
      addTearDown(ticker.dispose);
      expect(ticker.sync(rig.controller), 5, reason: '4600 ms left show 5');
      await rig.advance(tester, 600);
      expect(calls.flips, 0, reason: '4600 ms left: the boundary is 600 ms away, the timer 601');
      await rig.advance(tester, 1);
      expect(calls.flips, 1, reason: 'one flip, 601 ms after');
      expect(ticker.sync(rig.controller), 4);
      await rig.advance(tester, _second - 1);
      expect(calls.flips, 1, reason: '3999 ms left: the next flip is a second and a ms away');
      await rig.advance(tester, 1);
      expect(calls.flips, 2);
      expect(ticker.sync(rig.controller), 3);
      ticker.dispose();
      await rig.unmount(tester);
    });

    testWidgets('a hold on a whole second waits a whole second', (tester) async {
      final rig = await mountCountdown(tester);
      await rig.lockEveryone(tester);
      final calls = _Calls();
      final ticker = _ticker(calls);
      addTearDown(ticker.dispose);
      expect(ticker.sync(rig.controller), 5, reason: '5000 ms left');
      await rig.advance(tester, _second);
      expect(calls.flips, 0, reason: '5000 ms left: 1000 ms and the 1 ms later');
      await rig.advance(tester, 1);
      expect(calls.flips, 1);
      ticker.dispose();
      await rig.unmount(tester);
    });

    testWidgets('does not run while paused, nor with no hold', (tester) async {
      final rig = await mountCountdown(tester);
      final calls = _Calls();
      final ticker = _ticker(calls);
      addTearDown(ticker.dispose);
      expect(ticker.sync(rig.controller), isNull, reason: 'no hold yet');
      await rig.advance(tester, 3 * _second);
      expect(calls.flips, 0);
      await rig.lockEveryone(tester);
      await rig.advance(tester, _pastSecondMs);
      rig.controller.pause();
      expect(ticker.sync(rig.controller), 4, reason: 'paused: the number is still shown');
      await rig.advance(tester, 10 * _second);
      expect(calls.flips, 0, reason: 'no timer while paused');
      ticker.dispose();
      await rig.unmount(tester);
    });

    testWidgets('leaves no timer after dispose or after the hold drops', (tester) async {
      final rig = await mountCountdown(tester, host: HostSeat.tv);
      await rig.lockEveryone(tester);
      final calls = _Calls();
      final ticker = _ticker(calls);
      addTearDown(ticker.dispose);
      expect(ticker.sync(rig.controller), 5);
      ticker.dispose();
      await rig.advance(tester, 3 * _second ~/ 2);
      expect(calls.flips, 0, reason: 'a disposed ticker does not fire');
      // The hold drops: the host seat takes its lock back.
      expect(ticker.sync(rig.controller), 4, reason: 'the hold runs on, at 4');
      await tester.tap(find.byKey(const Key('localShopChange')));
      await tester.pump();
      await tester.pump();
      expect(rig.controller.holdLeftMs, isNull, reason: 'the hold dropped');
      expect(ticker.sync(rig.controller), isNull);
      await rig.advance(tester, 3 * _second);
      expect(calls.flips, 0, reason: 'no hold, no timer');
      ticker.dispose();
      await rig.unmount(tester);
    });
  });

  group('the tick', () {
    testWidgets('plays once for each number 5, 4, 3, 2, 1 however often the panel rebuilds', (tester) async {
      final rig = await mountCountdown(tester);
      await rig.lockEveryone(tester);
      expect(tickCount(), 1, reason: 'the first 5');
      // The same pick sent again is a change of the stop: the panel rebuilds, three frames on the same number.
      for (var i = 0; i < 3; i++) {
        rig.round.pick('p2', pickId: stopSaveId, locked: true);
        await rig.advance(tester, 100);
      }
      expect(overlayNumber(tester), '5');
      expect(tickCount(), 1, reason: 'three rebuilds on the 5 add no tick');
      for (var n = 4; n >= 1; n--) {
        if (n == 4) {
          await rig.advance(tester, _pastSecondMs - 300);
        } else {
          await rig.advance(tester, _second ~/ 2 - 1);
          rig.round.pick('p2', pickId: stopSaveId, locked: true);
          await rig.advance(tester, 1);
          expect(tickCount(), 6 - (n + 1), reason: 'half a second into ${n + 1}: the rebuilds add no tick');
          await rig.advance(tester, _second ~/ 2);
        }
        expect(overlayNumber(tester), '$n');
        expect(tickCount(), 6 - n, reason: 'one tick for the $n');
      }
      await rig.unmount(tester);
    });

    testWidgets('plays again once for a restart to 5', (tester) async {
      final rig = await mountCountdown(tester, isFunded: true);
      await rig.lockEveryone(tester);
      await rig.advance(tester, _pastSecondMs);
      await rig.advance(tester, _second);
      expect(overlayNumber(tester), '3');
      expect(tickCount(), 3, reason: '5, 4 and 3');
      // A re-lock on another card restarts the hold.
      rig.round.pick('p2', pickId: stopBuildId, locked: true);
      await tester.pump();
      await tester.pump();
      expect(overlayNumber(tester), '5', reason: 'the hold started over');
      expect(tickCount(), 4, reason: 'one more tick, for the new 5');
      await rig.advance(tester, _pastSecondMs);
      expect(overlayNumber(tester), '4');
      expect(tickCount(), 5);
      await rig.unmount(tester);
    });

    testWidgets('does not play while paused: a hold started in a pause ticks at the resume', (tester) async {
      final rig = await mountCountdown(tester);
      rig.controller.pause();
      await rig.lockEveryone(tester);
      await rig.advance(tester, 3 * _second);
      expect(overlayNumber(tester), '5', reason: 'the frozen hold shows its 5');
      expect(tickCount(), 0, reason: 'nothing ticks while paused');
      rig.controller.resume();
      // The resume itself is not a change of the stop; a pick sent again (the same one) is, and rebuilds the panel.
      rig.round.pick('p2', pickId: stopSaveId, locked: true);
      await rig.advance(tester, 100);
      expect(overlayNumber(tester), '5');
      expect(tickCount(), 1, reason: 'the 5 ticks once, when the clock runs');
      await rig.advance(tester, 100);
      expect(tickCount(), 1, reason: 'and only once');
      await rig.unmount(tester);
    });

    testWidgets('a pause and a resume of the night keep the next flip and tick on the hold\'s boundary', (
      tester,
    ) async {
      final rig = await mountCountdown(tester);
      await rig.advance(tester, _outOfPhaseMs);
      await rig.lockEveryone(tester);
      await rig.advance(tester, _pastSecondMs + 300);
      expect(overlayNumber(tester), '4');
      expect(tickCount(), 2, reason: '5 and 4');
      expect(_pauseNight(rig), isTrue);
      // The resume lands 100 ms after a beat of the panel's own 1 s ticker, the next beat 900 ms on.
      await rig.advance(tester, 6198);
      expect(rig.flow.resume(), isTrue);
      await rig.advance(tester, 690);
      expect(overlayNumber(tester), '4', reason: '3698 ms were left: the 3 is 698 ms after the resume');
      await rig.advance(tester, 60);
      expect(overlayNumber(tester), '3', reason: 'flipped within 50 ms of its boundary, not at the next 1 s beat');
      expect(tickCount(), 3, reason: 'and the 3 ticked then');
      await rig.unmount(tester);
    });

    testWidgets('a hold that starts while the night is paused ticks its 5 at the resume, then counts', (tester) async {
      final rig = await mountCountdown(tester);
      await rig.advance(tester, 100);
      expect(_pauseNight(rig), isTrue);
      await rig.lockEveryone(tester);
      await rig.advance(tester, 4000);
      expect(overlayNumber(tester), '5', reason: 'the frozen hold shows its 5');
      expect(tickCount(), 0, reason: 'no tick while paused');
      expect(rig.flow.resume(), isTrue);
      await rig.advance(tester, 50);
      expect(overlayNumber(tester), '5');
      expect(tickCount(), 1, reason: 'the 5 ticks within 50 ms of the resume, not at the next 1 s beat');
      await rig.advance(tester, _second - 50);
      expect(overlayNumber(tester), '4', reason: 'counted from the frozen 5000 ms: the 4 a second after the resume');
      expect(tickCount(), 2);
      await rig.unmount(tester);
    });

    testWidgets('does not play again for a number a pause stands on', (tester) async {
      final rig = await mountCountdown(tester);
      await rig.lockEveryone(tester);
      await rig.advance(tester, _pastSecondMs);
      expect(tickCount(), 2);
      rig.controller.pause();
      await rig.advance(tester, 6 * _second);
      expect(tickCount(), 2, reason: 'standing on the 4 plays nothing');
      rig.controller.resume();
      await rig.advance(tester, 900);
      expect(tickCount(), 2, reason: 'and neither does the resume: the 4 was heard');
      await rig.unmount(tester);
    });

    testWidgets('does not play with the sounds off', (tester) async {
      final rig = await mountCountdown(tester);
      rig.container.read(soundSettingsProvider.notifier).setSoundVolume(0);
      await tester.pump();
      await rig.lockEveryone(tester);
      await rig.advance(tester, _pastSecondMs);
      expect(overlayNumber(tester), '4', reason: 'the count itself runs');
      await rig.advance(tester, 3 * _second);
      expect(tickCount(), 0);
      await rig.unmount(tester);
    });

    testWidgets('does not play with no hold', (tester) async {
      final rig = await mountCountdown(tester);
      rig.lockAll(except: {'p4'});
      await rig.advance(tester, 6 * _second);
      expect(find.byKey(const Key('stopCountdown')), findsNothing);
      expect(tickCount(), 0);
      await rig.unmount(tester);
    });

    testWidgets('a sound engine restart mid-hold throws nothing and the next number ticks once', (tester) async {
      final rig = await mountCountdown(tester);
      await rig.lockEveryone(tester);
      await rig.advance(tester, _pastSecondMs);
      expect(tickCount(), 2);
      await sounds.restart();
      await tester.pump();
      await tester.pump();
      expect(rig.backend.forgets, 1, reason: 'the music went through its restart path');
      expect(tester.takeException(), isNull);
      expect(tickCount(), 2, reason: 'the restart plays no tick');
      await rig.advance(tester, _second);
      expect(overlayNumber(tester), '3');
      expect(tickCount(), 3, reason: 'exactly one tick for the 3');
      expect(tester.takeException(), isNull);
      await rig.unmount(tester);
    });
  });
}
