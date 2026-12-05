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
  _Rig(this.players, {this.phone = false});

  final int players;
  final bool phone;
  final results = <Object?>[];
  final away = ValueNotifier<bool>(false);
  int _ms = 0;

  late final night = CityNight.start(playerIds: [for (var i = 1; i <= players; i++) 'p$i']);

  OpeningPlan get plan => OpeningPlan.from(night: night, kids: false, long: true, gameOne: VariantGame.shapeRace);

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

double _barFactor(WidgetTester tester) =>
    tester.widget<FractionallySizedBox>(find.byKey(const Key('openingTimeFill'))).widthFactor!;

Finder get _cards => find.byWidgetPredicate((w) {
  final key = w.key;
  return key is ValueKey<String> && key.value.startsWith('openingCard-');
});

void main() {
  setUpAll(loadLookFonts);

  group('beats and the time bar', () {
    testWidgets('the beat title changes at 4, 10 and 15 s', (tester) async {
      final rig = _Rig(4);
      await rig.open(tester);
      expect(find.text('Meet the city'), findsOneWidget);
      await rig.at(tester, 3.9);
      expect(find.text('Meet the city'), findsOneWidget);
      await rig.at(tester, 4.0);
      expect(find.text('Find your spot'), findsOneWidget);
      expect(find.text('Meet the city'), findsNothing);
      await rig.at(tester, 9.9);
      expect(find.text('Find your spot'), findsOneWidget);
      await rig.at(tester, 10.0);
      expect(find.text('The goal'), findsOneWidget);
      await rig.at(tester, 14.9);
      expect(find.text('The goal'), findsOneWidget);
      await rig.at(tester, 15.0);
      expect(find.text('How Bolts work'), findsOneWidget);
      expect(rig.results, isEmpty);
      await rig.at(tester, 19.9);
      expect(find.byKey(_rootKey), findsOneWidget, reason: 'the opening runs all 20 s');
    });

    testWidgets('the captions are the mockup words, solo and party', (tester) async {
      final rig = _Rig(4);
      await rig.open(tester);
      expect(find.text('Four corners. One Center Plaza in the middle.'), findsOneWidget);
      await rig.at(tester, 11);
      expect(find.text('Build your road.'), findsOneWidget);
      expect(find.text('Closest to the Plaza after 5 games wins.'), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
      final solo = _Rig(1);
      await solo.open(tester);
      await solo.at(tester, 11);
      expect(find.text('Build your road.'), findsOneWidget);
      expect(find.text('Reach the Plaza in 5 games.'), findsOneWidget);
      expect(find.textContaining('Closest'), findsNothing);
    });

    testWidgets('the time bar grows with the clock', (tester) async {
      final rig = _Rig(4);
      await rig.open(tester);
      final start = _barFactor(tester);
      await rig.at(tester, 10);
      expect(_barFactor(tester), closeTo(0.5, 0.01));
      expect(_barFactor(tester), greaterThan(start));
      await rig.at(tester, 15);
      expect(_barFactor(tester), closeTo(0.75, 0.01));
    });

    testWidgets('tokens land one by one in beat 2, and every one has landed from beat 3', (tester) async {
      final rig = _Rig(4);
      await rig.open(tester);
      expect(_map(tester).opening!.landing, isEmpty, reason: 'beat 1: nobody has landed');
      await rig.at(tester, 4.5);
      final early = _map(tester).opening!.landing;
      expect(early['p1'], greaterThan(0));
      expect(early.containsKey('p4'), isFalse, reason: 'the last player has not started to land');
      await rig.at(tester, 7);
      final mid = _map(tester).opening!.landing;
      expect(mid.length, inInclusiveRange(2, 3));
      await rig.at(tester, 9.9);
      expect(_map(tester).opening!.landing.values, [1.0, 1.0, 1.0, 1.0]);
      await rig.at(tester, 10);
      final goal = _map(tester).opening!;
      expect(goal.landing.length, 4);
      expect(goal.landing.values.every((v) => v == 1.0), isTrue, reason: 'beat 3 passes landing 1.0 for everyone');
      expect(goal.litProgress, 0);
      await rig.at(tester, 12);
      expect(_map(tester).opening!.litProgress, inExclusiveRange(0, 1));
      await rig.at(tester, 14);
      expect(_map(tester).opening!.litProgress, 1);
    });

    testWidgets('a hidden host freezes the beat, the bar and the map until it is shown again', (tester) async {
      final rig = _Rig(4);
      await rig.open(tester);
      await rig.at(tester, 3);
      final bar = _barFactor(tester);
      rig.away.value = true;
      await tester.pump();
      await tester.pump(const Duration(seconds: 30));
      expect(find.text('Meet the city'), findsOneWidget, reason: 'still beat 1 after 30 s hidden');
      expect(_barFactor(tester), bar);
      expect(rig.results, isEmpty);
      rig.away.value = false;
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 1100));
      expect(find.text('Find your spot'), findsOneWidget, reason: 'it resumes from the frozen point');
    });
  });

  group('skip and the end', () {
    testWidgets('a tap on Skip pops once with skipped', (tester) async {
      final rig = _Rig(4);
      await rig.open(tester);
      await rig.at(tester, 2);
      await tester.tap(find.byKey(_skipKey));
      await _expectSkippedOnce(tester, rig);
    });

    testWidgets('Enter presses the autofocused Skip', (tester) async {
      final rig = _Rig(4);
      await rig.open(tester);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await _expectSkippedOnce(tester, rig);
    });

    testWidgets('Select (the remote) presses Skip too', (tester) async {
      final rig = _Rig(4);
      await rig.open(tester);
      await tester.sendKeyEvent(LogicalKeyboardKey.select);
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

    testWidgets('running to 20 s pops once with ranToEnd, and Skip after that does nothing', (tester) async {
      final rig = _Rig(4);
      await rig.open(tester);
      await rig.at(tester, 20.5);
      await rig.settle(tester);
      expect(rig.results, [OpeningResult.ranToEnd]);
      expect(find.byKey(_rootKey), findsNothing);
      expect(find.byKey(const Key('mid')), findsOneWidget, reason: 'one pop only');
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

  group('the frame', () {
    testWidgets('the TV says "Host: Skip" top right and the autofocused button is the only focus', (tester) async {
      final rig = _Rig(4);
      await rig.open(tester);
      expect(find.descendant(of: find.byKey(_skipKey), matching: find.text('Host: Skip')), findsOneWidget);
      final frame = tester.getRect(find.byKey(_rootKey));
      final skip = tester.getRect(find.byKey(_skipKey));
      expect(skip.right, greaterThan(frame.right - 60));
      expect(skip.top, lessThan(frame.top + 90));
      final primary = FocusManager.instance.primaryFocus!;
      expect(
        find.descendant(
          of: find.byKey(_skipKey),
          matching: find.byElementPredicate((element) => identical(element, primary.context)),
        ),
        findsOneWidget,
        reason: 'the focus starts on Skip',
      );
      final all = find.descendant(of: find.byKey(_rootKey), matching: find.byType(Focus)).evaluate();
      final inSkip = find.descendant(of: find.byKey(_skipKey), matching: find.byType(Focus)).evaluate().toSet();
      for (final element in all.where((e) => !inSkip.contains(e))) {
        final focus = element.widget as Focus;
        expect(focus.canRequestFocus && (focus.focusNode?.canRequestFocus ?? true), isFalse, reason: 'no other focus');
      }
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
      await rig.at(tester, 7);
      expect(_cards, findsOneWidget);
      expect(find.descendant(of: _cards, matching: find.text('MW')), findsOneWidget);
      expect(find.descendant(of: _cards, matching: find.text('Cog Hill')), findsOneWidget);
    });

    testWidgets('the TV cards come as the players land, name and district', (tester) async {
      final rig = _Rig(4);
      await rig.open(tester);
      expect(_cards, findsNothing);
      await rig.at(tester, 7);
      expect(_cards.evaluate().length, inInclusiveRange(2, 3));
      await rig.at(tester, 9.9);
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
          for (final second in [2.0, 5.0, 7.0, 9.9, 11.0, 14.0]) {
            await rig.at(tester, second);
            expect(tester.takeException(), isNull, reason: 'at $second s');
            final frame = tester.getRect(find.byKey(_rootKey));
            final skip = tester.getRect(find.byKey(_skipKey));
            expect(frame.contains(skip.topLeft) && frame.contains(skip.bottomRight), isTrue, reason: 'Skip in frame');
          }
        });
      }
    }
  });
}
