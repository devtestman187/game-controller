import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/src/city/art/city_grid.dart';
import 'package:party_host/src/city/city_night.dart';
import 'package:party_host/src/city/city_snapshot.dart';
import 'package:party_host/src/ui/city_face.dart';
import 'package:party_host/src/ui/host_frame.dart';
import 'package:party_host/src/ui/map_home_lines.dart';

import '../support/all_looks.dart';

/// The 1280x720 TV: a 640x360 frame drawn at scale 2 (the same screen as map_home_rows_fit_test).
const _frame = Size(640, 360);
const _tvFloorLp = 28.8;

/// Pumps one row per player: [numbers] are the players' numbers, in the order the night seats them (slot order).
/// Returns each player's id and the seat their token stands on, from the night's own snapshot.
Future<Map<String, int>> _pumpRows(WidgetTester tester, List<int> numbers) async {
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetDevicePixelRatio);
  final ids = [for (var i = 0; i < numbers.length; i++) 'p$i'];
  final night = CityNight.start(playerIds: ids);
  final tokenSeat = {for (final token in citySnapshot(night).tokens) token.playerId: citySeatOf(token.roadId)};
  final lines = <MapHomeLine>[
    for (var i = 0; i < ids.length; i++)
      (
        standing: (playerId: ids[i], rank: i + 1, tilesToGo: 5, bolts: 1),
        name: 'Name ${numbers[i]}',
        number: numbers[i],
        character: null,
        isLocked: null,
      ),
  ];
  await pumpHostLook(
    tester,
    HostLook.values.first,
    screen: HostFrameInfo(
      scale: 2,
      frame: _frame,
      child: SizedBox.fromSize(
        size: _frame,
        child: Stack(
          children: [
            MapHomeLines(
              stage: CityStage.fit(_frame),
              lines: lines,
              pixelRatio: 2,
              tvFloorLp: _tvFloorLp,
              seats: tokenSeat,
            ),
          ],
        ),
      ),
    ),
  );
  await tester.pump();
  expect(tester.takeException(), isNull, reason: 'nothing clips or overflows');
  return tokenSeat;
}

/// The seat of the face drawn on [id]'s row.
int _rowFaceSeat(WidgetTester tester, String id) {
  final face = find.descendant(of: find.byKey(Key('mapHomeLine-$id')), matching: find.byType(CityFace));
  expect(face, findsOneWidget, reason: 'a face on the row for $id');
  return tester.widget<CityFace>(face).seat;
}

void main() {
  testWidgets('8 players, numbers 1 to 8 in seat order: the row face seat is the seat of the token on the map', (
    tester,
  ) async {
    final numbers = [for (var n = 1; n <= 8; n++) n];
    final tokenSeat = await _pumpRows(tester, numbers);
    for (var i = 0; i < numbers.length; i++) {
      final id = 'p$i';
      // The tap card draws its face from the same token seat, so one check covers the row and the card.
      expect(_rowFaceSeat(tester, id), tokenSeat[id], reason: '$id (number ${numbers[i]}): row face vs token seat');
    }
  });

  testWidgets('5 players with gaps in the numbers (1, 2, 4, 5, 7): the row face seat is the seat of the token', (
    tester,
  ) async {
    final numbers = [1, 2, 4, 5, 7];
    final tokenSeat = await _pumpRows(tester, numbers);
    for (var i = 0; i < numbers.length; i++) {
      final id = 'p$i';
      expect(_rowFaceSeat(tester, id), tokenSeat[id], reason: '$id (number ${numbers[i]}): row face vs token seat');
    }
  });

  testWidgets('a CityFace with seat -1 (a player the roster does not know) paints without throwing', (tester) async {
    await pumpHostLook(
      tester,
      HostLook.values.first,
      screen: const Center(child: CityFace(seat: -1, name: 'Unknown', size: 120)),
    );
    await tester.pump();
    expect(tester.takeException(), isNull, reason: 'seat -1 paints');
    expect(find.byType(CityFace), findsOneWidget);
  });
}
