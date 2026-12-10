import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/src/city/art/city_map_view.dart';
import 'package:party_host/src/city/city_night.dart';
import 'package:party_host/src/city/city_snapshot.dart';
import 'package:party_host/src/host_presence.dart';
import 'package:party_host/src/night/opening_plan.dart';
import 'package:party_host/src/night/variant.dart';
import 'package:party_host/src/providers.dart';
import 'package:party_host/src/ui/opening_screen.dart';

import 'support/all_looks.dart';
import 'support/toy_fonts.dart';

const _rootKey = Key('openingScreen');
const _skipKey = Key('openingSkip');
const _nextKey = Key('openingNext');
const _counterKey = Key('openingCounter');
const _names = ['MW', 'Sam', 'Ava', 'Leo', 'Zoe', 'Max', 'Ivy', 'Ben'];

/// A home route with one button. It pushes a middle route and then the opening over it, and records every result the
/// opening's route completes with, so a second pop shows as the middle route going away.
class _Launcher extends StatelessWidget {
  const _Launcher({required this.screen, required this.results});

  final Widget Function() screen;
  final List<Object?> results;

  @override
  Widget build(BuildContext context) => Scaffold(
    key: const Key('home'),
    body: Center(
      child: TextButton(
        key: const Key('go'),
        onPressed: () async {
          final nav = Navigator.of(context);
          unawaited(nav.push(MaterialPageRoute<void>(builder: (_) => const Scaffold(key: Key('mid')))));
          results.add(await nav.push<Object?>(MaterialPageRoute<Object?>(builder: (_) => screen())));
        },
        child: const Text('go'),
      ),
    ),
  );
}

/// One test's opening: how many players, which host, and the time it has run on the fake clock.
class _Rig {
  _Rig(this.players, {this.phone = false, this.long = true});

  final int players;
  final bool phone;
  final bool long;
  final results = <Object?>[];
  final away = ValueNotifier<bool>(false);

  /// What a joined phone's Next arrives as: the sending controller's id.
  final nexts = StreamController<String>.broadcast();

  /// What a joined phone's Skip arrives as: the sending controller's id.
  final skips = StreamController<String>.broadcast();
  int _ms = 0;

  late final night = CityNight.start(playerIds: [for (var i = 1; i <= players; i++) 'p$i']);

  OpeningPlan get plan => OpeningPlan.from(night: night, kids: false, long: long, gameOne: VariantGame.shapeRace);

  Future<void> open(WidgetTester tester, {Size size = const Size(960, 540)}) async {
    await pumpHostLook(
      tester,
      phone ? HostLook.menu : HostLook.tv,
      size: size,
      framed: true,
      overrides: [hostAwayProvider.overrideWithValue(away), if (phone) hostTouchFirstProvider.overrideWithValue(true)],
      screen: _Launcher(
        results: results,
        screen: () => OpeningScreen(
          plan: plan,
          snapshot: citySnapshot(night),
          nameOf: (id) => _names[int.parse(id.substring(1)) - 1],
          nexts: nexts.stream,
          skips: skips.stream,
        ),
      ),
    );
    await tester.tap(find.byKey(const Key('go')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    _ms = 300;
  }

  /// Runs the fake clock on to [seconds] after the opening was pushed.
  Future<void> at(WidgetTester tester, double seconds) async {
    final target = (seconds * 1000).round();
    if (target > _ms) await tester.pump(Duration(milliseconds: target - _ms));
    _ms = target;
  }

  /// A Next arrives from a joined phone; the event is delivered and the frame it caused is drawn.
  Future<void> phoneNext(WidgetTester tester) async {
    nexts.add('p2');
    await tester.pump();
    await tester.pump();
  }

  /// A Skip arrives from a joined phone; the event is delivered and the frame it caused is drawn.
  Future<void> phoneSkip(WidgetTester tester) async {
    skips.add('p2');
    await tester.pump();
    await tester.pump();
  }

  /// Lets the route's pop animation finish.
  Future<void> settle(WidgetTester tester) async {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
  }
}

Future<void> _expectSkippedOnce(WidgetTester tester, _Rig rig) async {
  await rig.settle(tester);
  expect(rig.results, [OpeningResult.skipped], reason: 'one pop, with a non-null result that says skipped');
  expect(find.byKey(_rootKey), findsNothing);
  expect(find.byKey(const Key('mid')), findsOneWidget, reason: 'the opening popped once: the route under it stays');
}

CityMapView _map(WidgetTester tester) => tester.widget<CityMapView>(find.byType(CityMapView));

/// Presses Next [times] times (taps, one frame each).
Future<void> _nextTimes(WidgetTester tester, int times) async {
  for (var i = 0; i < times; i++) {
    await tester.tap(find.byKey(_nextKey));
    await tester.pump();
  }
}

Finder get _cards => find.byWidgetPredicate((w) {
  final key = w.key;
  return key is ValueKey<String> && key.value.startsWith('openingCard-');
});

void main() {
  setUpAll(loadLookFonts);

  group('step-through cards and the counter', () {
    testWidgets('the card changes only on Next: nothing moves on after 30 s and 120 s', (tester) async {
      final rig = _Rig(4);
      await rig.open(tester);
      expect(find.text('Meet the city'), findsOneWidget);
      await rig.at(tester, 30);
      expect(find.text('Meet the city'), findsOneWidget);
      await rig.at(tester, 120);
      expect(find.text('Meet the city'), findsOneWidget);
      expect(rig.results, isEmpty);
      expect(find.byKey(_rootKey), findsOneWidget);
    });

    testWidgets('the counter says 1 of 4, then 2 of 4, and Next steps the titles', (tester) async {
      final rig = _Rig(4);
      await rig.open(tester);
      expect(find.descendant(of: find.byKey(_counterKey), matching: find.text('1 of 4')), findsOneWidget);
      await tester.tap(find.byKey(_nextKey));
      await tester.pump();
      expect(find.descendant(of: find.byKey(_counterKey), matching: find.text('2 of 4')), findsOneWidget);
      expect(find.text('Find your spot'), findsOneWidget);
      expect(find.text('Meet the city'), findsNothing);
      await tester.tap(find.byKey(_nextKey));
      await tester.pump();
      expect(find.text('The goal'), findsOneWidget);
      expect(find.text('3 of 4'), findsOneWidget);
      await tester.tap(find.byKey(_nextKey));
      await tester.pump();
      expect(find.text('How Bolts work'), findsOneWidget);
      expect(find.text('4 of 4'), findsOneWidget);
      expect(rig.results, isEmpty);
    });

    testWidgets('the Next on the fourth card ends the opening once, ran to its end', (tester) async {
      final rig = _Rig(4);
      await rig.open(tester);
      for (var i = 0; i < 4; i++) {
        await tester.tap(find.byKey(_nextKey));
        await tester.pump();
      }
      await rig.settle(tester);
      expect(rig.results, [OpeningResult.ranToEnd]);
      expect(find.byKey(_rootKey), findsNothing);
      expect(find.byKey(const Key('mid')), findsOneWidget, reason: 'one pop only');
    });

    testWidgets('the short opening shows one card, no counter, and Next ends it', (tester) async {
      final rig = _Rig(4, long: false);
      await rig.open(tester);
      expect(find.byKey(_counterKey), findsNothing);
      expect(find.byKey(const Key('openingShort')), findsOneWidget);
      await rig.at(tester, 60);
      expect(rig.results, isEmpty);
      await tester.tap(find.byKey(_nextKey));
      await rig.settle(tester);
      expect(rig.results, [OpeningResult.ranToEnd]);
    });

    testWidgets('the time bar is gone', (tester) async {
      final rig = _Rig(4);
      await rig.open(tester);
      expect(find.byKey(const Key('openingTimeBar')), findsNothing);
      expect(find.byKey(const Key('openingTimeFill')), findsNothing);
    });

    testWidgets('the captions are the mockup words, solo and party', (tester) async {
      final rig = _Rig(4);
      await rig.open(tester);
      expect(find.text('Four corners. One Center Plaza in the middle.'), findsOneWidget);
      await _nextTimes(tester, 2);
      expect(find.text('Build your road.'), findsOneWidget);
      expect(find.text('Closest to the Plaza after 5 games wins.'), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
      final solo = _Rig(1);
      await solo.open(tester);
      await _nextTimes(tester, 2);
      expect(find.text('Build your road.'), findsOneWidget);
      expect(find.text('Reach the Plaza in 5 games.'), findsOneWidget);
      expect(find.textContaining('Closest'), findsNothing);
    });

    testWidgets('card 2 loops: tokens land one by one, then the demo starts over', (tester) async {
      final rig = _Rig(4);
      await rig.open(tester);
      expect(_map(tester).opening!.landing, isEmpty, reason: 'card 1: nobody has landed');
      await _nextTimes(tester, 1);
      await tester.pump(const Duration(milliseconds: 500));
      final early = _map(tester).opening!.landing;
      expect(early['p1'], greaterThan(0));
      expect(early.containsKey('p4'), isFalse, reason: 'the last player has not started to land');
      await tester.pump(const Duration(milliseconds: 2500));
      final mid = _map(tester).opening!.landing;
      expect(mid.length, inInclusiveRange(2, 3));
      await tester.pump(const Duration(milliseconds: 2900));
      expect(_map(tester).opening!.landing.values, [1.0, 1.0, 1.0, 1.0], reason: 'all landed near the end of the loop');
      await tester.pump(const Duration(milliseconds: 200));
      expect(_map(tester).opening!.landing.containsKey('p4'), isFalse, reason: 'the 6 s loop wrapped');
      expect(find.text('Find your spot'), findsOneWidget, reason: 'and the card stayed');
    });

    testWidgets('card 3 passes landing 1.0 and lights the roads in, looping at 5 s', (tester) async {
      final rig = _Rig(4);
      await rig.open(tester);
      await _nextTimes(tester, 2);
      final goal = _map(tester).opening!;
      expect(goal.landing.length, 4);
      expect(goal.landing.values.every((v) => v == 1.0), isTrue);
      expect(goal.litProgress, 0);
      await tester.pump(const Duration(seconds: 2));
      expect(_map(tester).opening!.litProgress, inExclusiveRange(0, 1));
      await tester.pump(const Duration(milliseconds: 2500));
      expect(_map(tester).opening!.litProgress, 1);
      await tester.pump(const Duration(milliseconds: 600));
      expect(_map(tester).opening!.litProgress, lessThan(1), reason: 'the 5 s loop wrapped');
    });

    testWidgets('a hidden host freezes the loop until it is shown again', (tester) async {
      final rig = _Rig(4);
      await rig.open(tester);
      await _nextTimes(tester, 2);
      await tester.pump(const Duration(seconds: 2));
      final lit = _map(tester).opening!.litProgress;
      rig.away.value = true;
      await tester.pump();
      await tester.pump(const Duration(seconds: 30));
      expect(find.text('The goal'), findsOneWidget, reason: 'still card 3 after 30 s hidden');
      expect(_map(tester).opening!.litProgress, lit);
      expect(rig.results, isEmpty);
      rig.away.value = false;
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      expect(_map(tester).opening!.litProgress, greaterThan(lit), reason: 'it resumes from the frozen point');
    });
  });

  group('skip, Next keys and the end', () {
    testWidgets('a tap on Skip pops once with skipped', (tester) async {
      final rig = _Rig(4);
      await rig.open(tester);
      await rig.at(tester, 2);
      await tester.tap(find.byKey(_skipKey));
      await _expectSkippedOnce(tester, rig);
    });

    testWidgets('Enter presses the autofocused Next, not Skip', (tester) async {
      final rig = _Rig(4);
      await rig.open(tester);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pump();
      expect(find.text('2 of 4'), findsOneWidget);
      expect(rig.results, isEmpty);
    });

    testWidgets('Space presses the focused Next', (tester) async {
      final rig = _Rig(4);
      await rig.open(tester);
      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      await tester.pump();
      expect(find.text('2 of 4'), findsOneWidget);
      expect(rig.results, isEmpty);
    });

    testWidgets('Select (the remote) presses Next too, once per press', (tester) async {
      final rig = _Rig(4);
      await rig.open(tester);
      await tester.sendKeyEvent(LogicalKeyboardKey.select);
      await tester.pump();
      expect(find.text('2 of 4'), findsOneWidget);
      await tester.sendKeyEvent(LogicalKeyboardKey.select);
      await tester.pump();
      expect(find.text('3 of 4'), findsOneWidget);
    });

    testWidgets('a tap on the card background advances one card', (tester) async {
      final rig = _Rig(4);
      await rig.open(tester);
      final frame = tester.getRect(find.byKey(_rootKey));
      await tester.tapAt(frame.center);
      await tester.pump();
      expect(find.text('2 of 4'), findsOneWidget);
      expect(rig.results, isEmpty);
    });

    testWidgets('a tap on Skip does not also advance, and is not counted as seen', (tester) async {
      final rig = _Rig(4);
      await rig.open(tester);
      await tester.tap(find.byKey(_skipKey));
      await _expectSkippedOnce(tester, rig);
    });

    testWidgets('moving the focus right reaches Skip, and Enter there skips', (tester) async {
      final rig = _Rig(4);
      await rig.open(tester);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await _expectSkippedOnce(tester, rig);
    });

    testWidgets('Escape skips, and never pops with null', (tester) async {
      final rig = _Rig(4);
      await rig.open(tester);
      await rig.at(tester, 5);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await _expectSkippedOnce(tester, rig);
    });

    testWidgets('a system back skips, and never pops with null', (tester) async {
      final rig = _Rig(4);
      await rig.open(tester);
      await rig.at(tester, 12);
      await tester.binding.handlePopRoute();
      await _expectSkippedOnce(tester, rig);
    });

    testWidgets('a skip while hidden still ends the opening', (tester) async {
      final rig = _Rig(4);
      await rig.open(tester);
      await rig.at(tester, 6);
      rig.away.value = true;
      await tester.pump();
      await tester.tap(find.byKey(_skipKey));
      await _expectSkippedOnce(tester, rig);
    });
  });

  group('a joined phone\'s Next', () {
    testWidgets('three Nexts reach "4 of 4", the fourth ends the opening, and time never does', (tester) async {
      final rig = _Rig(4);
      await rig.open(tester);
      await rig.at(tester, 120);
      expect(rig.results, isEmpty, reason: 'no time ends it');
      for (var i = 0; i < 3; i++) {
        await rig.phoneNext(tester);
      }
      expect(find.text('4 of 4'), findsOneWidget);
      expect(rig.results, isEmpty);
      await rig.phoneNext(tester);
      await rig.settle(tester);
      expect(rig.results, [OpeningResult.ranToEnd]);
    });

    testWidgets('a Next while the host is hidden is ignored', (tester) async {
      final rig = _Rig(4);
      await rig.open(tester);
      rig.away.value = true;
      await tester.pump();
      await rig.phoneNext(tester);
      expect(find.text('1 of 4'), findsOneWidget);
      rig.away.value = false;
      await tester.pump();
      await rig.phoneNext(tester);
      expect(find.text('2 of 4'), findsOneWidget);
    });

    testWidgets('a Next after the opening ended does nothing', (tester) async {
      final rig = _Rig(4);
      await rig.open(tester);
      await tester.tap(find.byKey(_skipKey));
      await rig.settle(tester);
      await rig.phoneNext(tester);
      expect(rig.results, [OpeningResult.skipped]);
    });
  });

  group('a joined phone\'s Skip', () {
    testWidgets('a phone Skip pops once with skipped, and a second one changes nothing', (tester) async {
      final rig = _Rig(4);
      await rig.open(tester);
      await rig.at(tester, 3);
      await rig.phoneSkip(tester);
      await _expectSkippedOnce(tester, rig);
      await rig.phoneSkip(tester);
      await rig.settle(tester);
      expect(rig.results, [OpeningResult.skipped]);
      expect(find.byKey(const Key('mid')), findsOneWidget);
    });

    testWidgets('a Skip while the host is hidden is ignored, and counts again once shown', (tester) async {
      final rig = _Rig(4);
      await rig.open(tester);
      rig.away.value = true;
      await tester.pump();
      await rig.phoneSkip(tester);
      await rig.settle(tester);
      expect(rig.results, isEmpty);
      expect(find.byKey(_rootKey), findsOneWidget);
      rig.away.value = false;
      await tester.pump();
      await rig.phoneSkip(tester);
      await _expectSkippedOnce(tester, rig);
    });

    testWidgets('a Skip after the opening ended does nothing', (tester) async {
      final rig = _Rig(4);
      await rig.open(tester);
      for (var i = 0; i < 4; i++) {
        await rig.phoneNext(tester);
      }
      await rig.settle(tester);
      expect(rig.results, [OpeningResult.ranToEnd]);
      await rig.phoneSkip(tester);
      await rig.settle(tester);
      expect(rig.results, [OpeningResult.ranToEnd], reason: 'no second pop, and not turned into skipped');
      expect(find.byKey(const Key('mid')), findsOneWidget);
    });
  });

  group('the frame', () {
    testWidgets('the TV says "Host: Skip" top right, and the focus starts on Next beside it', (tester) async {
      final rig = _Rig(4);
      await rig.open(tester);
      expect(find.descendant(of: find.byKey(_skipKey), matching: find.text('Host: Skip')), findsOneWidget);
      expect(find.descendant(of: find.byKey(_nextKey), matching: find.text('Next')), findsOneWidget);
      final frame = tester.getRect(find.byKey(_rootKey));
      final skip = tester.getRect(find.byKey(_skipKey));
      final next = tester.getRect(find.byKey(_nextKey));
      expect(skip.right, greaterThan(frame.right - 60));
      expect(skip.top, lessThan(frame.top + 90));
      expect(next.right, lessThanOrEqualTo(skip.left), reason: 'Next sits beside Skip, to its left');
      expect((next.center.dy - skip.center.dy).abs(), lessThan(4));
      final primary = FocusManager.instance.primaryFocus!;
      expect(
        find.descendant(
          of: find.byKey(_nextKey),
          matching: find.byElementPredicate((element) => identical(element, primary.context)),
        ),
        findsOneWidget,
        reason: 'the focus starts on Next',
      );
    });

    testWidgets('the phone host says "Skip" bottom right, and shows one card', (tester) async {
      final rig = _Rig(1, phone: true);
      await rig.open(tester, size: const Size(852, 393));
      expect(find.descendant(of: find.byKey(_skipKey), matching: find.text('Skip')), findsOneWidget);
      expect(find.text('Host: Skip'), findsNothing);
      final frame = tester.getRect(find.byKey(_rootKey));
      final skip = tester.getRect(find.byKey(_skipKey));
      expect(skip.right, greaterThan(frame.right - 60));
      expect(skip.bottom, greaterThan(frame.bottom - 90));
      expect(_cards, findsNothing, reason: 'no card in beat 1');
      await _nextTimes(tester, 1);
      await tester.pump(const Duration(milliseconds: 3000));
      expect(_cards, findsOneWidget);
      expect(find.descendant(of: _cards, matching: find.text('MW')), findsOneWidget);
      expect(find.descendant(of: _cards, matching: find.text('Cog Hill')), findsOneWidget);
    });

    testWidgets('the TV cards come as the players land, name and district', (tester) async {
      final rig = _Rig(4);
      await rig.open(tester);
      expect(_cards, findsNothing);
      await _nextTimes(tester, 1);
      await tester.pump(const Duration(milliseconds: 3000));
      expect(_cards.evaluate().length, inInclusiveRange(2, 3));
      await tester.pump(const Duration(milliseconds: 2800));
      expect(_cards, findsNWidgets(4));
      expect(find.descendant(of: _cards, matching: find.text('Candy Harbor')), findsOneWidget);
      final frame = tester.getRect(find.byKey(_rootKey));
      for (final rect in [for (final e in _cards.evaluate()) tester.getRect(find.byWidget(e.widget))]) {
        expect(frame.contains(rect.topLeft) && frame.contains(rect.bottomRight), isTrue, reason: '$rect in $frame');
      }
    });
  });

  group('no overflow in beats 1-3', () {
    final cases = [
      (label: '960x540 TV', size: const Size(960, 540), phone: false),
      (label: '852x393 phone host', size: const Size(852, 393), phone: true),
      (label: '640x360 phone host', size: const Size(640, 360), phone: true),
    ];
    for (final c in cases) {
      for (final count in [1, 4, 8]) {
        testWidgets('${c.label}, $count players', (tester) async {
          final rig = _Rig(count, phone: c.phone);
          await rig.open(tester, size: c.size);
          for (final card in [0, 1, 2]) {
            for (final ms in [500, 2000, 3000]) {
              await tester.pump(Duration(milliseconds: ms));
              expect(tester.takeException(), isNull, reason: 'card $card at +$ms ms');
              final frame = tester.getRect(find.byKey(_rootKey));
              for (final key in [_skipKey, _nextKey]) {
                final rect = tester.getRect(find.byKey(key));
                expect(
                  frame.contains(rect.topLeft) && frame.contains(rect.bottomRight),
                  isTrue,
                  reason: '$key in frame',
                );
              }
              final counter = tester.getRect(find.byKey(_counterKey));
              expect(frame.contains(counter.topLeft) && frame.contains(counter.bottomRight), isTrue);
            }
            await _nextTimes(tester, 1);
          }
        });
      }
    }
  });
}
