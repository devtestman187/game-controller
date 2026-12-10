import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/src/city/city_night.dart';
import 'package:party_host/src/city/city_snapshot.dart';
import 'package:party_host/src/host_presence.dart';
import 'package:party_host/src/night/opening_plan.dart';
import 'package:party_host/src/night/variant.dart';
import 'package:party_host/src/ui/opening_screen.dart';

import 'support/all_looks.dart';
import 'support/toy_fonts.dart';

const _nextKey = Key('openingNext');
const _counterKey = Key('openingCounter');
const _names = ['MW', 'Sam', 'Ava', 'Leo', 'Zoe', 'Max', 'Ivy', 'Ben'];

/// A home route with one button that pushes the opening over it, so the opening is a real route as in the app.
class _Launcher extends StatelessWidget {
  const _Launcher({required this.screen});

  final Widget Function() screen;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Center(
      child: TextButton(
        key: const Key('go'),
        onPressed: () => Navigator.of(context).push<Object?>(MaterialPageRoute<Object?>(builder: (_) => screen())),
        child: const Text('go'),
      ),
    ),
  );
}

/// A long opening with four players on the TV look, at 960 x 540, pushed by a tap on the launcher's button.
class _Rig {
  _Rig(this.players);

  final int players;
  final away = ValueNotifier<bool>(false);
  final nexts = StreamController<String>.broadcast();

  late final night = CityNight.start(playerIds: [for (var i = 1; i <= players; i++) 'p$i']);

  OpeningPlan get plan => OpeningPlan.from(night: night, kids: false, long: true, gameOne: VariantGame.shapeRace);

  Future<void> open(WidgetTester tester) async {
    await pumpHostLook(
      tester,
      HostLook.tv,
      framed: true,
      overrides: [hostAwayProvider.overrideWithValue(away)],
      screen: _Launcher(
        screen: () => OpeningScreen(
          plan: plan,
          snapshot: citySnapshot(night),
          nameOf: (id) => _names[int.parse(id.substring(1)) - 1],
          nexts: nexts.stream,
        ),
      ),
    );
    await tester.tap(find.byKey(const Key('go')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
  }

  /// A Next arrives from a joined phone, as the sending controller's id; the frame it caused is drawn.
  Future<void> phoneNext(WidgetTester tester) async {
    nexts.add('p2');
    await tester.pump();
    await tester.pump();
  }
}

/// The text the counter pill shows, read from the openingCounter key's own Text.
String _counterText(WidgetTester tester) {
  final texts = tester
      .widgetList<Text>(find.descendant(of: find.byKey(_counterKey), matching: find.byType(Text)))
      .toList();
  expect(texts, hasLength(1), reason: 'the counter has one Text');
  return texts.single.data ?? '';
}

/// Starts on "1 of 4", applies [press] once and expects exactly "2 of 4", then once more for "3 of 4". A press that
/// moved two cards would show "3 of 4" after the first press and fail the first check.
Future<void> _checkOnePressEachTime(
  WidgetTester tester,
  Future<void> Function(WidgetTester tester, _Rig rig) press,
) async {
  final rig = _Rig(4);
  await rig.open(tester);
  expect(_counterText(tester), '1 of 4', reason: 'the opening starts on card 1');
  await press(tester, rig);
  expect(_counterText(tester), '2 of 4', reason: 'one press moves exactly one card');
  await press(tester, rig);
  expect(_counterText(tester), '3 of 4', reason: 'a second press moves exactly one more card');
  expect(find.text('4 of 4'), findsNothing);
}

void main() {
  setUpAll(loadLookFonts);

  group('one press advances one card', () {
    testWidgets('one tap on the Next button moves one card', (tester) async {
      await _checkOnePressEachTime(tester, (t, _) async {
        await t.tap(find.byKey(_nextKey));
        await t.pump();
      });
    });

    testWidgets('one Enter with Next autofocused moves one card', (tester) async {
      await _checkOnePressEachTime(tester, (t, _) async {
        await t.sendKeyEvent(LogicalKeyboardKey.enter);
        await t.pump();
      });
    });

    testWidgets('one Space on the focused Next moves one card', (tester) async {
      await _checkOnePressEachTime(tester, (t, _) async {
        await t.sendKeyEvent(LogicalKeyboardKey.space);
        await t.pump();
      });
    });

    testWidgets('one tap on the card background moves one card', (tester) async {
      await _checkOnePressEachTime(tester, (t, _) async {
        final frame = t.getRect(find.byKey(const Key('openingScreen')));
        await t.tapAt(frame.center);
        await t.pump();
      });
    });

    testWidgets('one phone Next moves one card', (tester) async {
      await _checkOnePressEachTime(tester, (t, rig) => rig.phoneNext(t));
    });
  });

  group('guide card footer', () {
    testWidgets('Next and Skip sit 16 px apart', (tester) async {
      await _Rig(4).open(tester);
      final next = tester.getRect(find.byKey(_nextKey));
      final skip = tester.getRect(find.byKey(const Key('openingSkip')));
      expect(skip.left - next.right, 16.0, reason: 'the gap between Next and Skip is space16');
    });
  });
}
