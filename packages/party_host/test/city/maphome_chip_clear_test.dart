import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart' show Key, SizedBox;
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/party_host.dart';
import 'package:party_host/src/city/art/city_grid.dart' show CityStage;
import 'package:party_host/src/city/art/city_marks.dart' show cityNamePillRects;
import 'package:party_host/src/night/night_settings.dart';
import 'package:party_host/src/ui/map_home_header.dart' show mapHomeDialRect;

import '../support/toy_fonts.dart';
import '../systest/maphome_tv_support.dart';
import '../systest/systest_support.dart' show systestWidgets;

/// The map home's "Last game: double Bolts!" chip (key nightLastRoundBanner) at game 4 of 5 stands clear of the "Cog Hill"
/// name pill (canvas-painted on the map), the timer dial and every player's line, at each TV size below.

/// A rect given in the map view's own px, as it lies on the screen.
Rect _onScreen(RenderBox box, Rect local) =>
    Rect.fromPoints(box.localToGlobal(local.topLeft), box.localToGlobal(local.bottomRight));

void main() {
  setUpAll(loadLookFonts);
  setUpAll(loadMaterialIcons);

  for (final device in const [Size(960, 540), Size(960, 600), Size(1200, 540), Size(1280, 800), Size(1920, 1080)]) {
    for (final players in [4, 8]) {
      systestWidgets('the last-game chip is clear of Cog Hill, the dial and the lines, $players players at '
          '${device.width.toInt()}x${device.height.toInt()}', (tester) async {
        final rig = await openTv(
          tester,
          players,
          picker: NightPicker.shuffle,
          device: device,
          overrides: gameScreenOverrides(),
        );
        rig.container
            .read(nightSettingsProvider.notifier)
            .update(
              const NightSettings(
                picker: NightPicker.shuffle,
                length: NightLength.five,
                cityRush: true,
                pool: {'bumperRound'},
              ),
            );
        await playUpToStop(tester, rig, 4);
        await tester.pump(const Duration(milliseconds: 300));

        final chip = find.byKey(const Key('nightLastRoundBanner'));
        expect(chip, findsOneWidget, reason: 'the last-game chip shows at game 4 of 5');
        final chipRect = tester.getRect(chip);

        final mapFinder = find.byType(CityMapView);
        final box = tester.renderObject<RenderBox>(mapFinder);
        final stage = CityStage.fit(box.size);
        final scale = HostFrameInfo.maybeOf(tester.element(chip))!.scale;
        // Pills: the Plaza's first, then Cog Hill (the first district).
        final cogHill = _onScreen(box, cityNamePillRects(stage, phone: false, pixelRatio: scale)[1]);
        final dial = _onScreen(box, mapHomeDialRect(stage));

        expect(chipRect.overlaps(cogHill), isFalse, reason: 'chip $chipRect covers the Cog Hill pill $cogHill');
        expect(chipRect.overlaps(dial), isFalse, reason: 'chip $chipRect covers the dial $dial');
        final title = tester.getRect(find.byKey(const Key('mapHomeHeader')));
        expect(chipRect.overlaps(title), isFalse, reason: 'chip $chipRect covers the title pill $title');
        var linesFound = 0;
        for (final id in rig.seats) {
          final finder = find.byKey(Key('mapHomeLine-$id'));
          expect(finder, findsOneWidget, reason: 'a player line for $id');
          linesFound++;
          final line = tester.getRect(finder);
          expect(chipRect.overlaps(line), isFalse, reason: 'chip $chipRect covers line $id $line');
        }
        expect(linesFound, players, reason: 'one player line per player');
        await tester.pumpWidget(const SizedBox.shrink());
      });
    }
  }
}
