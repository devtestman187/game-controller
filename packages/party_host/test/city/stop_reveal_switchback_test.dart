import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/src/city/art/city_map_view.dart';
import 'package:party_host/src/city/art/city_scene.dart';
import 'package:party_host/src/city/board.dart';
import 'package:party_host/src/city/rules.dart';
import 'package:party_host/src/city/stop_cards.dart';
import 'package:party_host/src/city/stop_reveal_steps.dart';
import 'package:party_host/src/ui/city_stop_view.dart';
import 'package:party_host/src/ui/stop_reveal_map.dart';

import '../support/all_looks.dart';
import 'art/city_art_support.dart';

const _eightSeats = 8;

/// Where the switch-back test's view is: not mounted yet, playing its reveal, or with the reveal set back to null.
enum _Stage { hidden, revealing, ended }

CitySnapshot _snapshot() {
  final board = boardFor(_eightSeats);
  return CitySnapshot(
    board: board,
    rules: CityRules.standard,
    tilesBuilt: const <String, int>{},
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

/// The view with [revealing] set: the reveal's [before] and steps stay set either way, so only the reveal being null
/// may switch the map back to the static board.
CityStopView _view({required bool revealing}) => CityStopView(
  snapshot: _withTiles(2, 2),
  secondsLeft: 0,
  seats: _seats(2),
  reveal: revealing ? _reveal : null,
  before: _before,
  revealSteps: revealSteps(before: _before, after: _withTiles(2, 2), reveal: _reveal),
  nameOf: (id) => 'Name$id',
  colorOf: (_) => Colors.red,
);

/// The tiles built on the map now: p0's road, then p1's.
List<int> _drawnTiles(WidgetTester tester) {
  final snapshot = tester.widget<CityMapView>(find.byType(CityMapView)).snapshot;
  return [for (final d in snapshot.board.districts.take(2)) snapshot.tilesBuilt[d.id] ?? 0];
}

void main() {
  testWidgets(
    'when the reveal is set back to null the stop map is the static map again (teardown fails on a pending timer)',
    (tester) async {
      await forEachLook(tester, (look) async {
        final stage = ValueNotifier(_Stage.hidden);
        addTearDown(stage.dispose);
        await pumpHostLook(
          tester,
          look,
          screen: ValueListenableBuilder<_Stage>(
            valueListenable: stage,
            builder: (context, now, _) => switch (now) {
              _Stage.hidden => const SizedBox.shrink(),
              _Stage.revealing => _view(revealing: true),
              _Stage.ended => _view(revealing: false),
            },
          ),
        );

        stage.value = _Stage.revealing;
        await tester.pump();
        expect(
          find.descendant(of: find.byKey(const Key('stopMap')), matching: find.byType(StopRevealMap)),
          findsOne,
          reason: '$look: the reveal plays on the map',
        );
        expect(_drawnTiles(tester), [1, 1], reason: '$look: the board before the stop shows first');

        await tester.pump(const Duration(milliseconds: revealStartMs));
        expect(_drawnTiles(tester), [2, 1], reason: '$look: p0 builds first');

        stage.value = _Stage.ended;
        await tester.pump();
        expect(find.byType(StopRevealMap), findsNothing, reason: '$look: the reveal map is gone');
        expect(
          find.descendant(of: find.byKey(const Key('stopMap')), matching: find.byType(CityMapView)),
          findsOne,
          reason: '$look: the static map is back',
        );
        expect(_drawnTiles(tester), [2, 2], reason: '$look: the board after the stop');
      });
    },
  );
}
