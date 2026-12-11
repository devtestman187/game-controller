import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/src/ui/city_face.dart';
import 'package:party_host/src/ui/night_widgets.dart';

import '../support/all_looks.dart';
import '../support/readability_scenes.dart';
import '../support/toy_fonts.dart';
import '../systest/systest_support.dart' show systestWidgets;

/// Less text (lesstext M4, Dec 10): on a City Rush night the last-game chip reads "Last game!" with a bolt and "x2";
/// a party night keeps "Last round: double points!". The City Rush map home draws the chip (MapHomeChip).
const _cityWords = 'Last game!';
const _cityMultiplier = 'x2';
const _partyWords = 'Last round: double points!';

/// The bolt icon in the chip (a painted [CityStatusIcon], not a text glyph).
bool _isBolt(Widget widget) => widget is CityStatusIcon && widget.kind == CityStatusIconKind.bolt;

void main() {
  setUpAll(loadLookFonts);
  setUpAll(loadMaterialIcons);

  for (final device in const [Size(1280, 800), Size(1920, 1080)]) {
    final label = '${device.width.toInt()}x${device.height.toInt()}';
    systestWidgets('City Rush map home at the last game says "$_cityWords" at $label', (tester) async {
      final finish = await mountReadabilityScene('stop-last-round-banner', tester, device);
      await tester.pump();
      final banner = find.byKey(const Key('nightLastRoundBanner'));
      expect(banner, findsOneWidget);
      expect(find.descendant(of: banner, matching: find.text(_cityWords)), findsOneWidget);
      expect(find.descendant(of: banner, matching: find.text(_cityMultiplier)), findsOneWidget);
      expect(find.descendant(of: banner, matching: find.byWidgetPredicate(_isBolt)), findsOneWidget);
      expect(
        find.descendant(of: banner, matching: find.byIcon(Icons.star)),
        findsNothing,
        reason: 'City Rush drops the decorative stars: ★ means tiles to go',
      );
      expect(find.text(_partyWords), findsNothing, reason: 'no party words on a City Rush night');
      await finish();
      tester.takeException();
    });
  }

  testWidgets('a party night keeps "$_partyWords"', (tester) async {
    await pumpHostLook(tester, HostLook.menu, screen: const Center(child: NightLastRoundBanner()));
    await tester.pump();
    expect(find.text(_partyWords), findsOneWidget);
    expect(find.text(_cityWords), findsNothing, reason: 'no City Rush words on a party night');
    expect(find.byIcon(Icons.star), findsNWidgets(2), reason: 'a party night keeps a star at each end');
  });
}
