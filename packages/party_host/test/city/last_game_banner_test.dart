import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/src/ui/night_widgets.dart';

import '../support/all_looks.dart';
import '../support/readability_scenes.dart';
import '../support/toy_fonts.dart';
import '../systest/systest_support.dart' show systestWidgets;

/// Owner's Set E answer (Dec 10): on a City Rush night the last-round line reads "Last game: double Bolts!"; a party
/// night keeps "Last round: double points!". The City Rush map home draws the line in its chip (MapHomeChip).
const _cityWords = 'Last game: double Bolts!';
const _partyWords = 'Last round: double points!';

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
  });
}
