import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/src/city/art/city_scene.dart';
import 'package:party_host/src/city/board.dart';
import 'package:party_host/src/city/rules.dart';
import 'package:party_host/src/ui/city_stop_view.dart';
import 'package:party_host/src/ui/host_frame.dart';
import 'package:party_host/src/ui/host_frame_screen.dart';
import 'package:party_host/src/ui/local_shop_panel.dart';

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

void main() {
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
