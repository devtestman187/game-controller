import 'package:flutter_test/flutter_test.dart';
import 'package:game_kit/game_kit.dart' show RoundResult;
import 'package:party_host/src/city/city_snapshot.dart';
import 'package:party_host/src/city/structures.dart';

import 'city_rig.dart';
import 'systest_support.dart';

/// S-winner-structure (docs/test/system-test-plan.md): a City Rush night with three seats. A Shape Race win gives its
/// winner a structure of the shape they built, a Bumper Round win a trophy kiosk, and the map's snapshot lists both.
void main() {
  systestWidgets('S-winner-structure: a Shape Race win and a Bumper win each put a structure in the snapshot', (
    tester,
  ) async {
    final rig = await CityRig.open(tester);
    final [first, second, third] = rig.seats;

    expect(citySnapshot(rig.night).structures, isEmpty, reason: 'no game is played yet');

    // Game 1: Shape Race. The second seat wins and finished the picture with a hexagon.
    await rig.play(
      RoundResult(
        game: 'puzzle',
        winners: {second},
        isTeam: true,
        points: {first: 0, second: 10, third: 0},
        stats: {
          second: {'snaps': 4, 'shape': 6},
        },
      ),
    );
    final afterRace = citySnapshot(rig.night).structures;
    expect(afterRace, hasLength(1));
    expect(afterRace.single.ownerId, second);
    expect(afterRace.single.kind, StructureKind.shapeHexagon);
    expect(afterRace.single.round, 1);
    await rig.finishStop(1);

    // Game 2: a Bumper Round. The third seat wins; its structure is the trophy kiosk, on another tile.
    await rig.play(RoundResult(game: 'arena', winners: {third}, points: {first: 0, second: 0, third: 8}));
    final afterBumper = citySnapshot(rig.night).structures;
    expect(afterBumper, hasLength(2));
    expect(afterBumper.last.ownerId, third);
    expect(afterBumper.last.kind, StructureKind.trophyKiosk);
    expect(afterBumper.last.round, 2);
    expect(afterBumper.last.cell, isNot(afterBumper.first.cell));
    expect(afterBumper.first.kind, StructureKind.shapeHexagon, reason: 'the first structure stays as it was');
    expect(tester.takeException(), isNull);
  });
}
