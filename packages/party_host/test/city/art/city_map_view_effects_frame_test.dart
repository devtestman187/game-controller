// The map clock under HostFrame: its nested ToyLookScope (host_frame.dart, _frameLook) must not hide the Effects change
// from the map. Effects is turned off after the map has mounted, and the clock stops.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/party_host.dart' show cityLifeProvider;
import 'package:party_host/src/city/art/city_life_painter.dart';
import 'package:party_host/src/city/art/city_map_view.dart';
import 'package:party_host/src/look_providers.dart' show lookSettingsProvider;
import 'package:party_host/src/ui/host_frame.dart';

import '../../support/all_looks.dart';
import 'city_look_support.dart';

/// The ref of the framed map's screen, so the test can change Effects after the map has mounted.
late WidgetRef _ref;

CityLifePainter _lifePainter(WidgetTester tester) => tester
    .widgetList<CustomPaint>(find.descendant(of: find.byType(CityMapView), matching: find.byType(CustomPaint)))
    .map((paint) => paint.painter)
    .whereType<CityLifePainter>()
    .single;

void main() {
  testWidgets('a map under HostFrame stops its clock when Effects is turned off after it mounted', (tester) async {
    await pumpHostLook(
      tester,
      HostLook.menu,
      stillSky: false, // a live ticker never settles, so the harness must not pumpAndSettle
      overrides: [cityLifeProvider.overrideWithValue(true)],
      screen: Consumer(
        builder: (context, ref, _) {
          _ref = ref;
          return HostFrame(
            child: Center(
              child: SizedBox(
                width: 480,
                height: 300,
                child: CityMapView(snapshot: denseLookSnapshot(), slotOf: denseLookSlotOf),
              ),
            ),
          );
        },
      ),
    );
    await tester.pump();

    // Control: Effects on (the saved default) under the frame, so the clock runs and its time moves.
    final clock = _lifePainter(tester).clock;
    expect(clock, isNotNull, reason: 'control: Effects on under HostFrame runs the map clock');
    final before = clock!.value;
    await tester.pump(const Duration(seconds: 1));
    expect(clock.value, greaterThan(before), reason: 'control: the clock moves');

    // Effects off after mount: the map's clock must stop.
    _ref.read(lookSettingsProvider.notifier).setEffects(false);
    await tester.pump();
    expect(_lifePainter(tester).clock, isNull, reason: 'Effects off under HostFrame stops the map clock');
    await tester.pump(const Duration(seconds: 1));
    expect(_lifePainter(tester).clock, isNull, reason: 'the map stays still at a later time');
  });
}
