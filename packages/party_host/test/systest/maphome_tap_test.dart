import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/party_host.dart' show CityMapView;
import 'package:party_host/src/city/art/city_grid.dart' show cityCellCentreUnits, cityRoadCells, cityTileUnits;

import 'city_rig.dart';
import 'systest_support.dart';

Finder _k(String key) => find.byKey(Key(key));

/// map-home Part A, MH3 on the host phone (docs/test/system-test-plan.md): the same tap card as on a joined phone, found by
/// the keys `mapTapCard` and `mapTapClose`, in the zoomed map only. The joined phone's half is controller_app's
/// maphome_tap_test.dart.
void main() {
  systestWidgets(
    'MH3: on the host phone a tap on the own token opens the card, a tap on nothing and any tap on the whole city do not',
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
        // The camera is in the map's own pixels; the host's map is laid out in device pixels and drawn scaled by the frame.
        final local = foot - Offset(0, math.max(30 * unit, 12.0) * 1.2);
        return tester.renderObject<RenderBox>(find.byType(CityMapView)).localToGlobal(local);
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
