import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart' show Key, SizedBox;
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/party_host.dart';
import 'package:party_host/src/city/art/city_gate.dart' show cityGateSignPoints;
import 'package:party_host/src/city/art/city_grid.dart' show CityStage;
import 'package:party_host/src/night/night_settings.dart';

import '../support/toy_fonts.dart';
import '../systest/maphome_tv_support.dart';
import '../systest/systest_support.dart' show systestWidgets;

/// The closed gate's red x badge, after game 4 of 5 with the stop running, stands clear of every player's line on
/// the map home, at each size and player count below. The closed bridge has no tag; its sign is the red x badge.

/// A rect given in the map view's own px, as it lies on the screen.
Rect _onScreen(RenderBox box, Rect local) =>
    Rect.fromPoints(box.localToGlobal(local.topLeft), box.localToGlobal(local.bottomRight));

void main() {
  setUpAll(loadLookFonts);
  setUpAll(loadMaterialIcons);

  for (final device in const [Size(1280, 800), Size(1920, 1080)]) {
    for (final players in [4, 8]) {
      systestWidgets('the red x badge is clear of every player line, $players players at '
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

        final mapFinder = find.byType(CityMapView);
        final board = tester.widget<CityMapView>(mapFinder).snapshot.board;
        final gate = board.gate;
        expect(gate, isNotNull, reason: 'a gate stands on the map after game 4');
        expect(board.gateOpen, isFalse, reason: 'the bridge is closed');

        final box = tester.renderObject<RenderBox>(mapFinder);
        final stage = CityStage.fit(box.size);
        // The sign's triangle has its two base corners at the pole top, 14 stage units either side of it. The red x
        // badge sits 14 units above that top, with a half extent of 13 units and an ink edge 9 units wide, so its
        // painted reach is 13 + 4.5 = 17.5 units from its center on each axis.
        final points = cityGateSignPoints(stage, roadId: gate!.roadId, tileIndex: gate.tileIndex);
        final top = Offset.lerp(points[4], points[5], 0.5)!;
        final center = top - Offset(0, 14 * stage.unit);
        final reach = 17.5 * stage.unit;
        final badge = _onScreen(box, Rect.fromCenter(center: center, width: 2 * reach, height: 2 * reach));

        var linesFound = 0;
        for (final id in rig.seats) {
          final finder = find.byKey(Key('mapHomeLine-$id'));
          expect(finder, findsOneWidget, reason: 'a player line for $id');
          linesFound++;
          final line = tester.getRect(finder);
          expect(
            badge.overlaps(line),
            isFalse,
            reason: 'red x badge $badge (${gate.roadId} ${gate.tileIndex}) covers line $id $line',
          );
        }
        expect(linesFound, players, reason: 'one player line per player');
        await tester.pumpWidget(const SizedBox.shrink());
      });
    }
  }
}
