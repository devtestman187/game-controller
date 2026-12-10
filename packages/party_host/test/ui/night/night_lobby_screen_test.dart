import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/party_host.dart';
import 'package:party_host/src/city/art/city_character.dart' show cityHeadRaiseShare, cityRingRadiusShare;
import 'package:party_host/src/city/art/city_grid.dart';
import 'package:party_host/src/city/art/city_layout.dart';
import 'package:party_host/src/city/art/city_map_view.dart' show cityMinTokenDiameterDp;
import 'package:party_host/src/city/art/city_overlay_painter.dart' show cityTokenHeadUnits;
import 'package:party_host/testing.dart';

import '../../support/host_harness.dart';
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

  // C6c (owner decision "Badges only"): when the name chips do not fit on one line in the row, the row shows only the
  // numbered badges, one line; otherwise it is unchanged.
  const longNames = [
    'Alexandria',
    'Nightshade',
    'Bartholome',
    'Maximilian',
    'Dragonfire',
    'Strawberry',
    'Bellflower',
    'Moonstones',
  ];

  /// Opens the lobby with the city life switch on and [names] joined (one phone each), at [size]. Life never settles, so
  /// the lobby opens with fixed pumps.
  Future<void> openCrowdedLobby(WidgetTester tester, Size size, List<String> names) async {
    final fake = await pumpLobby(
      tester,
      players: 0,
      size: size,
      open: false,
      overrides: [cityLifeProvider.overrideWithValue(true)],
    );
    for (var i = 0; i < names.length; i++) {
      fake.state = withController(fake.state, phoneInfo('p${i + 1}', i + 1, name: names[i]));
    }
    fake.emit();
    await neutral(tester, fake, [for (var i = 0; i < names.length; i++) 'p${i + 1}']);
    await tapVisible(tester, find.byKey(const Key('openPlay')));
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  /// The map's vertical drift now, in px: the translation of the Transform above the map.
  double driftY(WidgetTester tester) {
    final transform = find.ancestor(of: find.byKey(const Key('lobbyMap')), matching: find.byType(Transform)).first;
    return tester.widget<Transform>(transform).transform.getTranslation().y;
  }

  /// Pumps in 100 ms steps until the drift is at [sign] times its full extreme (0.05 of the height).
  Future<void> pumpToDriftExtreme(WidgetTester tester, double sign, double height) async {
    for (var i = 0; i < 400 && sign * driftY(tester) < 0.05 * height - 0.1; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(sign * driftY(tester), greaterThanOrEqualTo(0.05 * height - 0.1), reason: 'the drift reached its extreme');
  }

  /// The last (Plaza) tile of every road and the ring of every token's head, on the screen.
  ({List<Rect> plaza, List<Rect> heads}) plazaAndHeads(WidgetTester tester) {
    final map = find.byKey(const Key('lobbyMap'));
    final view = tester.widget<CityMapView>(map);
    final box = tester.renderObject<RenderBox>(map);
    final layout = CityLayout.compute(
      size: box.size,
      board: view.snapshot.board,
      rules: view.snapshot.rules,
      camera: view.camera,
    );
    Rect global(Rect local) => Rect.fromPoints(box.localToGlobal(local.topLeft), box.localToGlobal(local.bottomRight));
    final frameScale = box.getTransformTo(null).getMaxScaleOnAxis();
    final radius = math.max(cityTokenHeadUnits * layout.stage.unit, cityMinTokenDiameterDp / frameScale / 2);
    final last = view.snapshot.rules.roadLength - 1;
    final plaza = <Rect>[];
    final heads = <Rect>[];
    for (final road in cityRoadIds) {
      plaza.add(global(layout.tileRect(road, last)));
      final head = layout.tileCenter(road, last) - Offset(0, radius * cityHeadRaiseShare);
      heads.add(global(Rect.fromCircle(center: head, radius: radius * cityRingRadiusShare)));
    }
    return (plaza: plaza, heads: heads);
  }

  testWidgets(
    '8 players with the longest names at 844x390: the row is one line and clears the Plaza and the heads at both drift extremes',
    (tester) async {
      await openCrowdedLobby(tester, const Size(844, 390), longNames);
      final row = find.byKey(lobbyPlayersKey);
      for (final sign in const [1.0, -1.0]) {
        await pumpToDriftExtreme(tester, sign, 390);
        final rect = tester.getRect(row);
        // One line is at most one name chip tall (31 px at this size, the 3-player row's height).
        expect(rect.height, lessThanOrEqualTo(31.5), reason: 'one line at drift $sign: $rect');
        final found = plazaAndHeads(tester);
        expect(found.plaza, hasLength(cityRoadIds.length));
        for (final tile in found.plaza) {
          expect(rect.overlaps(tile), isFalse, reason: 'row $rect covers the Plaza tile $tile at drift $sign');
        }
        for (final head in found.heads) {
          expect(rect.overlaps(head), isFalse, reason: 'row $rect covers the head $head at drift $sign');
        }
      }
    },
  );

  for (final size in const [Size(844, 390), Size(1280, 800)]) {
    for (final count in const [1, 3]) {
      testWidgets('with $count players at ${size.width.toInt()}x${size.height.toInt()} the names still show', (
        tester,
      ) async {
        await pumpLobby(tester, players: count, size: size);
        await tester.pump(const Duration(seconds: 1));
        for (var n = 1; n <= count; n++) {
          expect(find.text('Phone $n'), findsOneWidget);
        }
        final chip = tester.getSize(find.descendant(of: find.byKey(lobbyPlayersKey), matching: find.byType(Row)).first);
        expect(tester.getSize(find.byKey(lobbyPlayersKey)).height, closeTo(chip.height, 0.5));
        if (size == const Size(844, 390) && count == 3) {
          final rect = tester.getRect(find.byKey(lobbyPlayersKey));
          const expected = Rect.fromLTRB(294.6, 89.8, 812.0, 120.8);
          expect(rect.left, closeTo(expected.left, 0.1));
          expect(rect.top, closeTo(expected.top, 0.1));
          expect(rect.right, closeTo(expected.right, 0.1));
          expect(rect.bottom, closeTo(expected.bottom, 0.1));
        }
      });
    }
  }

  testWidgets('a badge-only chip carries the player name in its semantics', (tester) async {
    final semantics = tester.ensureSemantics();
    await openCrowdedLobby(tester, const Size(844, 390), longNames);
    for (final name in longNames) {
      expect(find.text(name), findsNothing, reason: 'badges only: no name text for $name');
      // The lobby's body merges its labels into one node, so the name is looked for inside the node's label.
      expect(find.bySemanticsLabel(RegExp(name)), findsOneWidget, reason: name);
    }
    semantics.dispose();
  });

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
