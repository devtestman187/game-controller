import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/party_host.dart';
import 'package:party_host/src/city/art/city_grid.dart';
import 'package:party_host/src/city/art/city_layout.dart';

import '../../support/lobby_harness.dart';

/// startseq slice 4b, part A: nothing the lobby lays over the map (the code pill, the players' row, the footer) may
/// cover the Plaza, at a phone size and at a laptop size, with 3 and with 8 players. The code pill may cover no road
/// tile at either size; the players' row and footer may cover road tiles only on the phone size (see the loop).
void main() {
  /// Every road tile of the board, on the screen: the map's own layout carried to the page by the map's transform.
  List<Rect> roadTiles(WidgetTester tester) {
    final map = find.byKey(const Key('lobbyMap'));
    final view = tester.widget<CityMapView>(map);
    final box = tester.renderObject<RenderBox>(map);
    final layout = CityLayout.compute(
      size: box.size,
      board: view.snapshot.board,
      rules: view.snapshot.rules,
      camera: view.camera,
    );
    final tiles = <Rect>[];
    for (final road in cityRoadIds) {
      for (var i = 0; i < view.snapshot.rules.roadLength; i++) {
        final local = layout.tileRect(road, i);
        tiles.add(Rect.fromPoints(box.localToGlobal(local.topLeft), box.localToGlobal(local.bottomRight)));
      }
    }
    return tiles;
  }

  for (final size in const [Size(844, 390), Size(1280, 800)]) {
    for (final count in const [3, 8]) {
      testWidgets(
        'nothing covers the Plaza, and no road tile except the players row and footer on the phone strip, at ${size.width.toInt()}x${size.height.toInt()} with $count',
        (tester) async {
          await pumpLobby(tester, players: count, size: size);
          await tester.pump(const Duration(seconds: 1));
          final tiles = roadTiles(tester);
          expect(tiles, hasLength(cityRoadIds.length * 6), reason: 'eight roads of six tiles');
          final overlays = {
            'code pill': find.byKey(const Key('nightStartCode')),
            'players row': find.byKey(lobbyPlayersKey),
            'footer': find.byKey(const Key('hostFrameFooterBand')),
          };
          for (final MapEntry(key: name, value: finder) in overlays.entries) {
            expect(finder, findsOneWidget, reason: name);
            // Owner chose the full-bleed lobby on every size on Dec 10 and accepted the players row and footer over road tiles on short screens, never over the Plaza.
            final rect = tester.getRect(finder);
            final shortScreenOverRoads = size == const Size(844, 390) && name != 'code pill';
            for (var i = 0; i < tiles.length; i++) {
              final isPlaza = i % 6 == 5;
              if (shortScreenOverRoads && !isPlaza) continue;
              expect(rect.overlaps(tiles[i]), isFalse, reason: '$name $rect covers the road tile ${tiles[i]}');
            }
          }
        },
      );
    }
  }

  // startseq slice 4b fix: the owner has no QR this round, so the join code is large in the strip, at least 1.6 times the
  // height of a player chip (the chip's row is its tallest part, measured as the first Row under the players' row).
  for (final size in const [Size(844, 390), Size(1280, 800)]) {
    testWidgets(
      'the code pill is at least 1.6 times a player chip tall at ${size.width.toInt()}x${size.height.toInt()}',
      (tester) async {
        await pumpLobby(tester, size: size);
        await tester.pump(const Duration(seconds: 1));
        final pill = tester.getSize(find.byKey(const Key('nightStartCode')));
        final chip = tester.getSize(find.descendant(of: find.byKey(lobbyPlayersKey), matching: find.byType(Row)).first);
        expect(pill.height, greaterThanOrEqualTo(1.6 * chip.height), reason: 'pill ${pill.height} chip ${chip.height}');
      },
    );
  }
}
