import 'package:flutter/material.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:metrics/metrics.dart';
import 'package:party_host/src/host_device_monitor.dart';
import 'package:party_host/src/providers.dart';
import 'package:party_host/src/ui/rally_game_screen.dart';
import 'package:rally_game/rally_game.dart';

import 'support/host_harness.dart';

/// A monitor whose reading the test changes.
class _Monitor implements HostDeviceMonitor {
  _Monitor(this.now);

  HostDeviceSample? now;

  @override
  Future<HostDeviceSample?> sample() async => now;
}

const _hot = HostDeviceSample(thermal: 'serious');
const _cool = HostDeviceSample(battery: 0.8, thermal: 'nominal');

Future<void> _start(WidgetTester tester, List<Override> overrides) async {
  await pumpHost(tester, screen: const RallyGameScreen(laps: 3), overrides: overrides);
  await tester.tap(find.byKey(const Key('rallyStart')));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 50));
}

RallyDetail _detail(WidgetTester tester) => [
  for (final p in tester.widgetList<CustomPaint>(find.byType(CustomPaint)))
    if (p.painter case final RallyBoardPainter board) board.detail,
].single;

void main() {
  List<Override> phoneHost(_Monitor monitor) => [
    ownPlayerIdProvider.overrideWithValue('p-own'),
    wholeMatchProvider.overrideWithValue(false),
    hostDeviceMonitorProvider.overrideWithValue(monitor),
  ];

  testWidgets('a hot host phone that plays here draws the low detail', (tester) async {
    await _start(tester, phoneHost(_Monitor(_hot)));
    await tester.pump(const Duration(milliseconds: 100));
    expect(_detail(tester), RallyDetail.low);
  });

  testWidgets('a cool host phone keeps the normal detail', (tester) async {
    await _start(tester, phoneHost(_Monitor(_cool)));
    await tester.pump(const Duration(milliseconds: 100));
    expect(_detail(tester), RallyDetail.normal);
  });

  testWidgets('a hot tablet host stays normal', (tester) async {
    await _start(tester, [
      ownPlayerIdProvider.overrideWithValue('p-own'),
      wholeMatchProvider.overrideWithValue(true),
      hostDeviceMonitorProvider.overrideWithValue(_Monitor(_hot)),
    ]);
    await tester.pump(const Duration(milliseconds: 100));
    expect(_detail(tester), RallyDetail.normal);
  });

  testWidgets('a hot host that only watches (joined phones play) stays normal', (tester) async {
    await _start(tester, [
      wholeMatchProvider.overrideWithValue(false),
      hostDeviceMonitorProvider.overrideWithValue(_Monitor(_hot)),
    ]);
    await tester.pump(const Duration(milliseconds: 100));
    expect(_detail(tester), RallyDetail.normal);
  });

  testWidgets('after the heat passes, the host phone goes back to normal only after 30 s calm', (tester) async {
    final monitor = _Monitor(_hot);
    await _start(tester, phoneHost(monitor));
    await tester.pump(const Duration(milliseconds: 100));
    expect(_detail(tester), RallyDetail.low);
    monitor.now = _cool;
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(seconds: 1));
    }
    expect(_detail(tester), RallyDetail.low, reason: 'about 20 s calm');
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(seconds: 1));
    }
    expect(_detail(tester), RallyDetail.normal, reason: 'over 30 s calm');
  });
}
