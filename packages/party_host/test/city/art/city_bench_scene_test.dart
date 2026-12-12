import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/src/city/art/city_bench_scene.dart';
import 'package:party_host/src/city/art/frame_stats.dart';

import '../../support/all_looks.dart';

/// The benchmark scene (map redesign 1b): off in normal builds, old and new paint paths, and one probe line.

const _tv = Size(1920, 1080);

Future<void> _pump(WidgetTester tester) async {
  await pumpHostLook(tester, HostLook.tv, stillSky: false, size: _tv, screen: const CityBenchScene());
  tester.view.physicalSize = _tv;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pump();
}

Future<void> _frames(WidgetTester tester) async {
  for (var i = 0; i < 4; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  test('the bench is off unless a define turns it on', () {
    expect(cityBenchEnabled, isFalse);
    expect(cityBenchNew, isFalse);
  });

  testWidgets('both paths build and the toggle flips between them', (tester) async {
    await _pump(tester);
    await _frames(tester);
    expect(tester.takeException(), isNull);
    expect(find.text('path: old'), findsOneWidget);
    expect(find.byKey(cityBenchLayerKey), findsNothing);

    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 200)));
    await tester.tap(find.byKey(cityBenchToggleKey));
    await tester.pump();
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 500)));
    await _frames(tester);
    expect(tester.takeException(), isNull);
    expect(find.text('path: new'), findsOneWidget);
    expect(find.byKey(cityBenchLayerKey), findsOneWidget);

    await tester.tap(find.byKey(cityBenchToggleKey));
    await _frames(tester);
    expect(find.text('path: old'), findsOneWidget);
    expect(find.byKey(cityBenchLayerKey), findsNothing);
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox.shrink());
  });

  test('the probe line has one fixed format', () {
    const stats = FrameStats(
      count: 42,
      average: Duration(microseconds: 12500),
      p95: Duration(microseconds: 25000),
      dropped: 3,
    );
    expect(cityBenchLine('new', stats), 'CITY_BENCH path=new count=42 avg_ms=12.50 p95_ms=25.00 dropped=3');
  });
}
