import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/party_host.dart';
import 'package:rally_game/rally_game.dart';
import 'package:tvtest/src/ui/home/home_screen.dart';
import 'package:tvtest/src/ui/rally_bench_scene.dart';

import 'support/pump_app.dart';

void main() {
  // The RALLY_BENCH define (rallyBenchEnabled) swaps the app's home for the rally
  // benchmark. A test run has no --dart-define, so only the default is pinned for
  // the entry; the RALLY_BENCH=true case is checked by a debug build on a device.
  testWidgets('without RALLY_BENCH the app still opens on the home screen', (tester) async {
    expect(rallyBenchEnabled, isFalse, reason: 'a test run has no --dart-define');
    await pumpApp(tester);
    expect(find.byType(HomeScreen), findsOneWidget);
    expect(find.byType(RallyBenchScene), findsNothing);
  });

  testWidgets('the scene races eight cars on the real viewer and moves them', (tester) async {
    tester.view.physicalSize = const Size(960, 540);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: ToyLookScope(
          look: ToyLook.build(palette: ToyPalette.sunny, tv: true),
          child: const RallyBenchScene(),
        ),
      ),
    );
    RallyBoard board() => tester.widget<RallyBoard>(find.byType(RallyBoard));
    expect(board().frame.view.track.id, RallyTrack.loopA.id);
    expect(board().frame.view.cars.length, 8);
    for (var i = 0; i < 90; i++) {
      await tester.pump(const Duration(milliseconds: 33));
    }
    final view = board().frame.view;
    expect(view.phase, RallyPhase.racing);
    expect(view.time, greaterThan(2));
    expect(view.cars.where((c) => c.speed > 1).length, 8);
    // Remove the scene so its ticker and timer are gone before the test ends.
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('the bench pins the night board, even under a day scope', (tester) async {
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: ToyBoardTime(
          time: ToyTime.day,
          child: ToyLookScope(
            look: ToyLook.build(palette: ToyPalette.sunny, tv: true),
            child: const RallyBenchScene(),
          ),
        ),
      ),
    );
    // The nearest ToyBoardTime above the viewer's board decides the day or night board it draws.
    expect(ToyBoardTime.maybeOf(tester.element(find.byType(RallyBoard))), ToyTime.night);
    // Remove the scene so its ticker and timer are gone before the test ends.
    await tester.pumpWidget(const SizedBox());
  });

  test('the stats line carries the path, cars and the frame numbers', () {
    const stats = FrameStats(
      count: 600,
      average: Duration(microseconds: 8250),
      p95: Duration(microseconds: 12500),
      dropped: 3,
    );
    expect(
      rallyBenchLine(
        stats,
        buildP95: const Duration(microseconds: 4000),
        rasterP95: const Duration(microseconds: 9000),
        maxFrame: const Duration(microseconds: 30000),
      ),
      'RALLY_BENCH path=real cars=8 count=600 avg_ms=8.25 p95_ms=12.50 dropped=3 build_p95_ms=4.00 '
      'raster_p95_ms=9.00 max_ms=30.00',
    );
  });
}
