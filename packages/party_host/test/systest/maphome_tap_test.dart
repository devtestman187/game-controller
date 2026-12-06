import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/party_host.dart' show CityMapView;
import 'package:party_host/src/city/art/city_grid.dart' show cityCellCentreUnits, cityRoadCells, cityTileUnits;

import 'city_rig.dart';
import 'systest_support.dart';

/// Why the case is skipped: the host phone's map comes with A4 and the tap card with A6. Taken off in A6.
const _skip = true; // until A6

Finder _k(String key) => find.byKey(Key(key));

/// map-home Part A, MH3 on the host phone (docs/test/system-test-plan.md): the same tap card as on a joined phone, found by
/// the keys `mapTapCard` and `mapTapClose`, in the zoomed map only. The joined phone's half is controller_app's
/// maphome_tap_test.dart.
void main() {
  systestWidgets(
    'MH3: on the host phone a tap on the own token opens the card, a tap on nothing and any tap on the whole city do not',
    skip: _skip,
    (tester) async {
      final rig = await CityRig.open(tester, remotePhones: 3, mount: true);
      final local = rig.localId!;
      final night = rig.night;
      await rig.play(rig.solo({for (final (i, id) in rig.seats.indexed) id: rig.seats.length - i}));
      await tester.pump();
      final token = night.tokenOf(local)!;
      final bolts = night.bolts(local);
      final toGo = night.rules.roadLength - 1 - token.tilePosition;

      CityMapView map() => tester.widget<CityMapView>(find.byType(CityMapView));
      Offset head() {
        final camera = map().camera!;
        final unit = camera.tileWidth / cityTileUnits;
        final foot =
            camera.at + (cityCellCentreUnits(cityRoadCells[token.roadId]![token.tilePosition]) - camera.focus) * unit;
        return foot - Offset(0, math.max(30 * unit, 12.0) * 1.2);
      }

      expect(map().camera, isNotNull, reason: 'the host map is the shared, camera-placed view');
      expect(_k('mapTapCard'), findsNothing);
      await tester.tapAt(head());
      await tester.pump();
      expect(_k('mapTapCard'), findsOneWidget);
      expect(find.descendant(of: _k('mapTapCard'), matching: find.textContaining('$toGo to go')), findsOneWidget);
      expect(find.descendant(of: _k('mapTapCard'), matching: find.textContaining('$bolts')), findsWidgets);
      expect(tester.getRect(_k('mapTapClose')).shortestSide, greaterThanOrEqualTo(48));
      await tester.tap(_k('mapTapClose'));
      await tester.pump();
      expect(_k('mapTapCard'), findsNothing);

      await tester.tapAt(const Offset(40, 480));
      await tester.pump();
      expect(_k('mapTapCard'), findsNothing, reason: 'a tap on nothing does nothing');

      await tester.tap(_k('mapZoomToggle'));
      await tester.pump();
      await tester.tapAt(head());
      await tester.pump();
      expect(_k('mapTapCard'), findsNothing, reason: 'whole-city taps are ignored');
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );
}
