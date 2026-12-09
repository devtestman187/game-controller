import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/party_host.dart';
import 'package:party_host/src/city/art/city_grid.dart';
import 'package:party_host/src/night/night_flow_controller.dart';
import 'package:party_host/src/ui/map_home_way_on.dart';

// The how-to stage as the host's next-game card: a title card (game name large, "Round N" smaller, wait bar under it),
// with today's timing and no Ready gate.

final _tvLook = ToyLook.build(palette: ToyPalette.sunny, tv: true);

/// Pumps the TV's way on for round [round] on a 960 x 540 stage; [started] counts the Start game presses.
Future<void> _pump(WidgetTester tester, {required Duration wait, required void Function() started}) async {
  tester.view.physicalSize = const Size(960, 540);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final stage = CityStage.fit(const Size(960, 540));
  await tester.pumpWidget(
    ProviderScope(
      child: ToyLookScope(
        look: _tvLook,
        child: MaterialApp(
          home: Scaffold(
            body: Stack(
              children: [
                MapHomeWayOn(
                  stage: stage,
                  pixelRatio: 1,
                  wait: wait,
                  round: 3,
                  nextText: 'Next: Shape Race',
                  onStart: started,
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pump();
}

void main() {
  testWidgets('the next game is a title card with its name and the round line', (tester) async {
    await _pump(tester, wait: const NightPacing().howTo, started: () {});
    expect(find.byKey(const Key('howToTitleCard')), findsOneWidget);
    expect(
      find.descendant(of: find.byKey(const Key('howToTitleCard')), matching: find.text('Round 3')),
      findsOneWidget,
    );
    expect(find.byKey(const Key('mapHomeNext')), findsOneWidget);
    expect(find.byKey(const Key('mapHomeStartGame')), findsOneWidget);
  });

  testWidgets('the wait is the pacing\'s how-to wait, 6 s, and Start game still starts at once', (tester) async {
    var starts = 0;
    final wait = const NightPacing().howTo;
    expect(wait, const Duration(seconds: 6));
    await _pump(tester, wait: wait, started: () => starts++);
    expect(tester.widget<MapHomeWaitBar>(find.byType(MapHomeWaitBar)).wait, const Duration(seconds: 6));
    await tester.tap(find.byKey(const Key('mapHomeStartGame')));
    expect(starts, 1);
  });

  testWidgets('there is no Ready gate', (tester) async {
    await _pump(tester, wait: const NightPacing().howTo, started: () {});
    expect(find.textContaining(RegExp('ready', caseSensitive: false)), findsNothing);
    final keyed = find.byWidgetPredicate((w) => w.key.toString().toLowerCase().contains('ready'));
    expect(keyed, findsNothing);
  });
}
