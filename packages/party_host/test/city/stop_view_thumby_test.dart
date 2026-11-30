import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/src/city/art/city_map_view.dart';
import 'package:party_host/src/city/art/city_scene.dart';
import 'package:party_host/src/city/board.dart';
import 'package:party_host/src/city/rules.dart';
import 'package:party_host/src/city/stop_cards.dart';
import 'package:party_host/src/city/stop_reveal_steps.dart';
import 'package:party_host/src/ui/city_stop_view.dart';
import 'package:party_host/src/ui/host_frame.dart';
import 'package:party_host/src/ui/host_frame_screen.dart';
import 'package:party_host/src/ui/local_shop_panel.dart';
import 'package:party_host/src/ui/stop_reveal_map.dart';

import 'package:protocol/protocol.dart';

import '../support/all_looks.dart';
import 'art/city_art_support.dart';

/// A frame the host draws in, the scale its HostFrame gives it and the Thumby spot it must have (owner, Nov 28):
/// the landscape phone, the tablet and the TV. The device is the frame times the scale.
typedef _Case = ({Size frame, double scale, ThumbySpot spot});

const _cases = <_Case>[
  (frame: Size(1200, 540), scale: 0.667, spot: ThumbySpot.side),
  (frame: Size(960, 600), scale: 1.333, spot: ThumbySpot.corner),
  (frame: Size(960, 540), scale: 2.0, spot: ThumbySpot.corner),
];

/// The device sizes, in logical px, the cases are drawn on (frame times scale, as the owner gave them).
const _devices = <Size>[Size(800, 360), Size(1280, 800), Size(1920, 1080)];

const _eightSeats = 8;

/// The most cards a stop offers (maxCards).
const _maxCards = 6;

/// How far a rect may touch the edge of Thumby's space, in frame px, for the rounding of the scale.
const _edgeTolerancePx = 0.5;

CitySnapshot _snapshot() {
  final board = boardFor(_eightSeats);
  return CitySnapshot(
    board: board,
    rules: CityRules.standard,
    tilesBuilt: const {},
    tokens: [
      for (var i = 0; i < _eightSeats; i++) Token(playerId: 'p$i', roadId: board.districts[i].id, tilePosition: 1),
    ],
    bolts: null,
    hasRoadworks: false,
  );
}

List<StopSeat> _seats(int count) => [
  for (var i = 0; i < count; i++) StopSeat(id: 'p$i', name: 'Name$i', locked: i.isEven),
];

/// The host phone's shop with the stop's full set of cards (maxCards), nothing picked.
Widget _shop() => LocalShopPanel(
  cards: [
    const ChoiceCard(id: 'build', title: 'Build', detail: 'One tile', cost: 3, maxCount: 3),
    const ChoiceCard(id: 'save', title: 'Save +2', detail: 'Keep Bolts'),
    for (var i = 2; i < _maxCards; i++) ChoiceCard(id: 'extra$i', title: 'Extra $i', cost: 1),
  ],
  pickedId: null,
  pickedCount: 1,
  locked: false,
  onPick: (_, _) {},
  onLock: () {},
  onChange: () {},
);

/// The board with [p0] tiles built on p0's road and [p1] on p1's.
CitySnapshot _withTiles(int p0, int p1) {
  final base = _snapshot();
  return CitySnapshot(
    board: base.board,
    rules: base.rules,
    tilesBuilt: {base.board.districts[0].id: p0, base.board.districts[1].id: p1},
    tokens: base.tokens,
    bolts: null,
    hasRoadworks: false,
  );
}

final _before = _withTiles(1, 1);

/// The seats' reveal: p0 and p1 build one tile each; p0's tile passes p1, p1's passes no one.
const _reveal = [
  StopReveal(playerId: 'p0', builds: 1, saved: false, byDefault: false),
  StopReveal(playerId: 'p1', builds: 1, saved: false, byDefault: false),
];

/// Mounts the view with a reveal; the harness pumps fake time while it mounts, so the view is added after it and the
/// reveal's clock starts at the pump that follows.
Future<void> _mountReveal(WidgetTester tester, HostLook look, {required bool hasBefore}) async {
  final shown = ValueNotifier(false);
  addTearDown(shown.dispose);
  await pumpHostLook(
    tester,
    look,
    screen: ValueListenableBuilder<bool>(
      valueListenable: shown,
      builder: (context, isShown, _) => !isShown
          ? const SizedBox.shrink()
          : CityStopView(
              snapshot: _withTiles(2, 2),
              secondsLeft: 0,
              seats: _seats(2),
              reveal: _reveal,
              before: hasBefore ? _before : null,
              revealSteps: revealSteps(before: _before, after: _withTiles(2, 2), reveal: _reveal),
              nameOf: (id) => 'Name$id',
              colorOf: (_) => Colors.red,
            ),
    ),
  );
  shown.value = true;
  await tester.pump();
}

/// The tiles built on the map now: p0's road, then p1's.
List<int> _drawnTiles(WidgetTester tester) {
  final snapshot = tester.widget<CityMapView>(find.byType(CityMapView)).snapshot;
  return [for (final d in snapshot.board.districts.take(2)) snapshot.tilesBuilt[d.id] ?? 0];
}

void main() {
  testWidgets('with a reveal and a before board the stop map plays the reveal tile by tile, with the overtake', (
    tester,
  ) async {
    await forEachLook(tester, (look) async {
      await _mountReveal(tester, look, hasBefore: true);
      expect(find.descendant(of: find.byKey(const Key('stopMap')), matching: find.byType(StopRevealMap)), findsOne);
      expect(_drawnTiles(tester), [1, 1], reason: '$look: the board before the stop shows first');
      expect(find.byKey(const Key('stopOvertake')), findsNothing);

      await tester.pump(const Duration(milliseconds: revealStartMs));
      expect(_drawnTiles(tester), [2, 1], reason: '$look: p0 builds first');
      expect(find.byKey(const Key('stopOvertake')), findsOneWidget, reason: '$look: p0 passes p1');

      await tester.pump(const Duration(milliseconds: revealStepMs + revealOvertakeExtraMs));
      expect(_drawnTiles(tester), [2, 2], reason: '$look: p1 builds next');
      expect(find.byKey(const Key('stopOvertake')), findsNothing, reason: '$look: p1 passes no one');
      expect(find.byKey(const Key('stopSeat-p0')), findsOneWidget, reason: '$look: the seat rows stay');
      await tester.pump(const Duration(milliseconds: revealStepMs));
    });
  });

  testWidgets('without a before board the stop map is the static map even with a reveal', (tester) async {
    await forEachLook(tester, (look) async {
      await _mountReveal(tester, look, hasBefore: false);
      expect(find.byType(StopRevealMap), findsNothing, reason: '$look');
      expect(find.descendant(of: find.byKey(const Key('stopMap')), matching: find.byType(CityMapView)), findsOne);
      expect(_drawnTiles(tester), [2, 2], reason: '$look: the board after the stop');
    });
  });

  testWidgets('the host phone shop, the map, the timer and the seats stay out of the frame space Thumby takes', (
    tester,
  ) async {
    await forEachLook(tester, (look) async {
      for (var i = 0; i < _cases.length; i++) {
        final c = _cases[i];
        await pumpHostLook(
          tester,
          look,
          size: _devices[i],
          framed: true,
          screen: HostFrameScreen(
            title: 'Stop',
            body: CityStopView(snapshot: _snapshot(), secondsLeft: 12, seats: _seats(_eightSeats), localPanel: _shop()),
          ),
        );
        await tester.pump();
        final reason = '$look ${c.frame}';
        final info = HostFrameInfo.of(tester.element(find.byKey(const Key('stopLocalPanel'))));
        expect(info.frame, c.frame, reason: reason);
        expect(info.thumbySpot, c.spot, reason: reason);

        Rect inFrame(Key key) {
          final r = tester.getRect(find.byKey(key));
          return Rect.fromLTRB(r.left / info.scale, r.top / info.scale, r.right / info.scale, r.bottom / info.scale);
        }

        final shown = <String, Rect>{
          'panel': inFrame(const Key('stopLocalPanel')),
          'map': inFrame(const Key('stopMap')),
          'timer': inFrame(const Key('stopTimer')),
          'seat': inFrame(const Key('stopSeat-p0')),
        };
        switch (info.thumbySpot) {
          case ThumbySpot.side:
            // Thumby's side column: the extraW the frame adds on the right, over the full frame height.
            final spaceLeft = info.frame.width - info.extraW;
            for (final e in shown.entries) {
              expect(e.value.right, lessThanOrEqualTo(spaceLeft + _edgeTolerancePx), reason: '$reason ${e.key}');
            }
          case ThumbySpot.strip:
            // Thumby's strip: the extraH the frame adds along the bottom.
            final spaceTop = info.frame.height - info.extraH;
            for (final e in shown.entries) {
              expect(e.value.bottom, lessThanOrEqualTo(spaceTop + _edgeTolerancePx), reason: '$reason ${e.key}');
            }
          case ThumbySpot.corner:
          // The corner has no rect to keep out of: it is the footer's left slot, which the body never touches.
        }
        expect(tester.takeException(), isNull, reason: reason);
      }
    });
  });
}
