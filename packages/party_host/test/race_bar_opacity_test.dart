import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/party_host.dart' show raceBarOpacityProvider;
import 'package:party_host/src/providers.dart';
import 'package:party_host/src/ui/rally_game_screen.dart';

import 'support/host_harness.dart';

/// Race bar S3b, the host phone: the bar's see-through amount comes from [raceBarOpacityProvider], which the phone app
/// fills from its setting (party_host never imports the app). A host with no override draws the bar fully opaque.
const _bar = ValueKey('phone-race-bar');

Future<void> _race(WidgetTester tester, {double? opacity}) async {
  await pumpHost(
    tester,
    screen: const RallyGameScreen(laps: 3, timerScale: 0.02),
    size: const Size(844, 390),
    overrides: [
      ownPlayerIdProvider.overrideWithValue('p1'),
      wholeMatchProvider.overrideWithValue(false),
      if (opacity != null) raceBarOpacityProvider.overrideWithValue(opacity),
      hostPadProvider.overrideWithValue((
        pxPerMm: 6.0,
        rects: (Size box) => [
          Rect.fromLTWH(24, 56, 150, box.height - 80),
          Rect.fromLTWH(box.width - 174, 56, 150, box.height - 80),
        ],
        hudRects: (Size box) => [Rect.fromLTWH(box.width - 200, 0, 200, 40)],
      )),
    ],
  );
  await tester.tap(find.byKey(const Key('rallyStart')));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 50));
}

double _alpha(WidgetTester tester) =>
    ((tester.widget<Container>(find.byKey(_bar)).decoration! as BoxDecoration).color!).a;

void main() {
  testWidgets('a phone host draws the race bar at the amount the app chose, 0.8', (tester) async {
    await _race(tester, opacity: 0.8);
    expect(find.byKey(_bar), findsOneWidget, reason: 'racing: the bar is up');
    expect(_alpha(tester), closeTo(0.8, 0.01));
  });

  testWidgets('with no app amount provided the host phone draws the bar fully opaque', (tester) async {
    await _race(tester);
    expect(_alpha(tester), 1.0);
  });
}
