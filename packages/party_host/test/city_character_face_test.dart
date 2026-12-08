import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/party_host.dart' show cityLifeProvider;
import 'package:party_host/src/city/art/city_character_look.dart';
import 'package:party_host/src/city/art/city_layout.dart';
import 'package:party_host/src/city/art/city_map_view.dart';
import 'package:party_host/src/city/art/city_overlay_painter.dart';
import 'package:party_host/src/city/art/city_painter.dart';
import 'package:party_host/src/city/art/city_scene.dart';
import 'package:party_host/src/city/board.dart';
import 'package:party_host/src/city/rules.dart';
import 'package:toy_look/toy_look.dart';

import 'city/art/city_art_support.dart';
import 'support/all_looks.dart';

final _look = ToyLook.build(palette: ToyPalette.sunny, tv: true);

/// The faces and bob of the map's characters (maplife M3): what a character shows from the map clock.
void main() {
  group('cityCharacterLook', () {
    test('an absent player has shut eyes and a flat mouth, and no bob', () {
      for (final t in [0.0, 1.3, 7.7]) {
        final look = cityCharacterLook(t: t, seat: 2, absent: true);
        expect(look.face, ToyFace.oops);
        expect(look.bob, 0);
      }
    });

    test('with the clock off a character smiles, still, and never blinks', () {
      final look = cityCharacterLook(t: null, seat: 3, absent: false);
      expect(look.face, ToyFace.smile);
      expect(look.bob, 0);
    });

    test('a character is happy for one second after happySince, then smiles again', () {
      expect(cityCharacterLook(t: 10, seat: 0, absent: false, happySince: 10).face, ToyFace.happy);
      expect(cityCharacterLook(t: 10.9, seat: 0, absent: false, happySince: 10).face, ToyFace.happy);
      // 11.5 s is clear of the seat-0 blink window (0 to 0.15 s of each 3.5 s).
      expect(cityCharacterLook(t: 11.5, seat: 0, absent: false, happySince: 10).face, ToyFace.smile);
    });

    test('an absent player stays oops even right after a happy moment', () {
      expect(cityCharacterLook(t: 10.2, seat: 1, absent: true, happySince: 10).face, ToyFace.oops);
    });

    test('a blink is short, comes every few seconds, and is not on all the time', () {
      var blinkMs = 0;
      var smileMs = 0;
      for (var ms = 0; ms < 7000; ms += 10) {
        final face = cityCharacterLook(t: ms / 1000, seat: 0, absent: false).face;
        expect([ToyFace.smile, ToyFace.blink], contains(face));
        if (face == ToyFace.blink) blinkMs += 10;
        if (face == ToyFace.smile) smileMs += 10;
      }
      // Two blinks of 150 ms in 7 s.
      expect(blinkMs, inInclusiveRange(280, 320));
      expect(smileMs, greaterThan(6500));
      // Seat 0's first blink opens the period: shut at 0.05 s, open at 0.2 s and at 3.4 s, shut again at 3.55 s.
      expect(cityCharacterLook(t: 0.05, seat: 0, absent: false).face, ToyFace.blink);
      expect(cityCharacterLook(t: 0.2, seat: 0, absent: false).face, ToyFace.smile);
      expect(cityCharacterLook(t: 3.55, seat: 0, absent: false).face, ToyFace.blink);
    });

    test('two seats blink at different times', () {
      // Seat 0 is blinking at 0.05 s; seat 1 is shifted 0.7 s along, so it is not.
      expect(cityCharacterLook(t: 0.05, seat: 0, absent: false).face, ToyFace.blink);
      expect(cityCharacterLook(t: 0.05, seat: 1, absent: false).face, ToyFace.smile);
      // Seat 1 blinks when 0.7 s later counts: t + 0.7 = 3.5 -> t = 2.8 s.
      expect(cityCharacterLook(t: 2.85, seat: 1, absent: false).face, ToyFace.blink);
      expect(cityCharacterLook(t: 2.85, seat: 0, absent: false).face, ToyFace.smile);
    });

    test('the bob moves, stays within a few percent of the head, and differs by seat', () {
      var low = 0.0;
      var high = 0.0;
      for (var ms = 0; ms < 8000; ms += 25) {
        final bob = cityCharacterLook(t: ms / 1000, seat: 4, absent: false).bob;
        low = math.min(low, bob);
        high = math.max(high, bob);
      }
      expect(high, greaterThan(0.02));
      expect(low, lessThan(-0.02));
      expect(high, lessThanOrEqualTo(0.06));
      expect(low, greaterThanOrEqualTo(-0.06));
      expect(
        cityCharacterLook(t: 0.4, seat: 0, absent: false).bob,
        isNot(cityCharacterLook(t: 0.4, seat: 1, absent: false).bob),
      );
    });
  });

  group('CityOverlayPainter with a clock', () {
    final layout = CityLayout.compute(size: const Size(960, 540), board: standardBoard(), rules: CityRules.standard);
    CityScene sceneAt(int tile) => CityScene(
      roads: const [],
      tokens: [
        CityTokenScene(
          playerId: 'p1',
          seat: 0,
          roadId: standardBoard().districts.first.id,
          tilePosition: tile,
          absent: false,
        ),
      ],
      gate: null,
      hasRoadworksCone: false,
      strip: const [],
    );

    test('it repaints from the clock', () {
      final clock = ValueNotifier<double>(0);
      final painter = CityOverlayPainter(layout: layout, scene: sceneAt(0), look: _look, clock: clock);
      var repaints = 0;
      painter.addListener(() => repaints++);
      clock.value = 0.05;
      clock.value = 0.1;
      expect(repaints, 2);
    });

    test('a new clock or happy moment asks for a repaint, the same ones do not', () {
      final clock = ValueNotifier<double>(0);
      final scene = sceneAt(0);
      CityOverlayPainter make({ValueNotifier<double>? c, Map<String, double> happy = const {}}) =>
          CityOverlayPainter(layout: layout, scene: scene, look: _look, clock: c, happySince: happy);
      final base = make(c: clock);
      expect(make(c: clock).shouldRepaint(base), isFalse);
      expect(make(c: ValueNotifier<double>(0)).shouldRepaint(base), isTrue);
      expect(make(c: clock, happy: {'p1': 2}).shouldRepaint(base), isTrue);
      expect(make(c: clock, happy: {'p1': 2}).shouldRepaint(make(c: clock, happy: {'p1': 2})), isFalse);
    });

    test('a token whose tile rose is happy for a second of the clock', () {
      final clock = ValueNotifier<double>(5.2);
      final painter = CityOverlayPainter(
        layout: layout,
        scene: sceneAt(2),
        look: _look,
        clock: clock,
        happySince: const {'p1': 5.0},
      );
      expect(painter.lookOf(painter.scene.tokens.single).face, ToyFace.happy);
      clock.value = 6.5;
      expect(painter.lookOf(painter.scene.tokens.single).face, isNot(ToyFace.happy));
    });

    test('without a clock the look is the still smile', () {
      final painter = CityOverlayPainter(layout: layout, scene: sceneAt(2), look: _look);
      final look = painter.lookOf(painter.scene.tokens.single);
      expect(look.face, ToyFace.smile);
      expect(look.bob, 0);
    });
  });

  group('CityMapView map life', () {
    CitySnapshot snapshotAt(int tile) {
      final board = standardBoard();
      return CitySnapshot(
        board: board,
        rules: CityRules.standard,
        tilesBuilt: {for (final district in board.districts) district.id: 1},
        tokens: [Token(playerId: 'p1', roadId: board.districts.first.id, tilePosition: tile)],
        bolts: const Bolts({}),
        hasRoadworks: false,
      );
    }

    Future<ValueNotifier<CitySnapshot>> pump(WidgetTester tester, {required bool life}) async {
      final snapshot = ValueNotifier(snapshotAt(1));
      addTearDown(snapshot.dispose);
      await pumpHostLook(
        tester,
        HostLook.tv,
        size: tvSize,
        stillSky: !life,
        overrides: [cityLifeProvider.overrideWithValue(life)],
        screen: ValueListenableBuilder<CitySnapshot>(
          valueListenable: snapshot,
          builder: (context, value, _) => CityMapView(snapshot: value),
        ),
      );
      final mapPainter = tester
          .widgetList<CustomPaint>(find.byType(CustomPaint))
          .map((paint) => paint.painter)
          .whereType<CityPainter>()
          .first;
      await untilBuilt(tester, mapPainter.cache, tvSize, () {});
      await tester.pump();
      return snapshot;
    }

    CityOverlayPainter overlay(WidgetTester tester) => tester
        .widgetList<CustomPaint>(find.byType(CustomPaint))
        .map((paint) => paint.painter)
        .whereType<CityOverlayPainter>()
        .single;

    testWidgets('life on: the overlay repaints from the clock and a rising token is happy', (tester) async {
      final snapshot = await pump(tester, life: true);
      final painter = overlay(tester);
      expect(painter.clock, isNotNull);
      var repaints = 0;
      painter.addListener(() => repaints++);
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      // The clock announces at most every cityLifeMinNotifyGap (about 20 Hz): a second gives at least 8.
      expect(repaints, greaterThanOrEqualTo(8));
      final token = painter.scene.tokens.single;
      expect(painter.lookOf(token).face, isNot(ToyFace.happy));

      snapshot.value = snapshotAt(2);
      await tester.pump(const Duration(milliseconds: 100));
      final cheering = overlay(tester);
      expect(cheering.happySince, contains('p1'));
      expect(cheering.lookOf(cheering.scene.tokens.single).face, ToyFace.happy);

      // A second and a bit later the cheer is over.
      for (var i = 0; i < 13; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      final later = overlay(tester);
      expect(later.lookOf(later.scene.tokens.single).face, isNot(ToyFace.happy));
    });

    testWidgets('life on: a token that stays put is never happy', (tester) async {
      final snapshot = await pump(tester, life: true);
      snapshot.value = snapshotAt(1);
      await tester.pump(const Duration(milliseconds: 100));
      expect(overlay(tester).happySince, isEmpty);
    });

    testWidgets('life off: no clock, no ticker, and the harness settles', (tester) async {
      final snapshot = await pump(tester, life: false);
      expect(overlay(tester).clock, isNull);
      snapshot.value = snapshotAt(2);
      await tester.pumpAndSettle();
      final painter = overlay(tester);
      expect(painter.happySince, isEmpty);
      final look = painter.lookOf(painter.scene.tokens.single);
      expect(look.face, ToyFace.smile);
      expect(look.bob, 0);
      expect(tester.binding.transientCallbackCount, 0);
    });
  });
}
