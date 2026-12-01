import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/src/city/art/city_scene.dart';
import 'package:party_host/src/city/board.dart';
import 'package:party_host/src/city/rules.dart';
import 'package:party_host/src/city/stop_cards.dart';
import 'package:party_host/src/text/shop_text.dart';
import 'package:party_host/src/ui/city_stop_view.dart';
import 'package:party_host/src/ui/host_frame.dart';
import 'package:party_host/src/ui/host_frame_screen.dart';
import 'package:party_host/src/ui/local_shop_panel.dart';
import 'package:protocol/protocol.dart';

import '../support/all_looks.dart';
import 'art/city_art_support.dart';

typedef _Frame = ({Size frame, double scale});

/// The frames the view is drawn in (owner, Nov 28): the landscape phone at 800x360 and at 640x360 (a 960x540 frame
/// at 0.667), the tablet and the TV.
const _frames = <_Frame>[
  (frame: Size(1200, 540), scale: 0.667),
  (frame: Size(960, 540), scale: 0.667),
  (frame: Size(960, 600), scale: 1.333),
  (frame: Size(960, 540), scale: 2.0),
];

/// The 640x360 phone host's frame, where the long-name test runs.
const _phone640 = (frame: Size(960, 540), scale: 0.667);

const _fewestSeats = 4;
const _eightSeats = 8;

/// The most cards a stop offers (maxCards).
const _maxCards = 6;

/// A rival's name too long for one row of the seat list at any of the frames.
const _longName = 'Bartholomew-Maximilian-Wolfeschlegelsteinhausen';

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

/// One reveal per seat, all Saves, so the seat rows are the same with and without gate lines.
List<StopReveal> _reveals(int count) => [
  for (var i = 0; i < count; i++) StopReveal(playerId: 'p$i', builds: 0, saved: true, byDefault: false),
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

Future<void> _pump(
  WidgetTester tester,
  HostLook look,
  _Frame f, {
  required int seats,
  required bool withPanel,
  List<String> gateLines = const [],
}) async {
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetDevicePixelRatio);
  final screen = HostFrameInfo(
    scale: f.scale,
    frame: f.frame,
    child: SizedBox.fromSize(
      size: f.frame,
      child: HostFrameScreen(
        title: 'Stop',
        body: CityStopView(
          snapshot: _snapshot(),
          secondsLeft: 12,
          seats: _seats(seats),
          reveal: _reveals(seats),
          localPanel: withPanel ? _shop() : null,
          gateLines: gateLines,
        ),
      ),
    ),
  );
  await pumpHostLook(tester, look, screen: screen, size: f.frame);
  await tester.pump();
}

/// The lines of the seat list's gate block, top to bottom; empty when there is none.
List<String?> _blockLines(WidgetTester tester) => [
  for (final t in tester.widgetList<Text>(
    find.descendant(of: find.byKey(const Key('stopGateReveal')), matching: find.byType(Text)),
  ))
    t.data,
];

void main() {
  test('the gate reveal lines name where the gate went, that it was opened, or that none was picked', () {
    expect(ShopText.gateRevealLine(picker: 'Mia', target: 'Kim', isOpened: false), ["Mia put a gate on Kim's road"]);
    expect(ShopText.gateRevealLine(picker: 'Mia', target: 'Kim', isOpened: true), [
      "Mia put a gate on Kim's road",
      'Kim opened the gate',
    ]);
    expect(ShopText.gateRevealLine(picker: 'Mia', target: null, isOpened: false), ['No gate this time']);
  });

  testWidgets(
    'the gate lines stand in the seat list above the rows, with 4 and 8 seats, with and without a shop panel',
    (tester) async {
      final lines = ShopText.gateRevealLine(picker: 'Name0', target: 'Name1', isOpened: true);
      await forEachLook(tester, (look) async {
        for (final f in _frames) {
          for (final seats in [_fewestSeats, _eightSeats]) {
            for (final withPanel in [false, true]) {
              final why = '$look $f seats=$seats panel=$withPanel';
              await _pump(tester, look, f, seats: seats, withPanel: withPanel, gateLines: lines);
              expect(_blockLines(tester), lines, reason: why);
              final block = tester.getRect(find.byKey(const Key('stopGateReveal')));
              final firstRow = tester.getRect(find.byKey(const Key('stopSeat-p0')));
              expect(block.bottom, lessThanOrEqualTo(firstRow.top), reason: why);
              expect(tester.takeException(), isNull, reason: '$why: no overflow');
            }
          }
        }
      });
    },
  );

  testWidgets('the map keeps its size when gate lines are added, with and without a shop panel', (tester) async {
    final lines = ShopText.gateRevealLine(picker: 'Name0', target: 'Name1', isOpened: true);
    await forEachLook(tester, (look) async {
      for (final f in _frames) {
        for (final seats in [_fewestSeats, _eightSeats]) {
          for (final withPanel in [false, true]) {
            final why = '$look $f seats=$seats panel=$withPanel';
            await _pump(tester, look, f, seats: seats, withPanel: withPanel);
            expect(find.byKey(const Key('stopGateReveal')), findsNothing, reason: why);
            final map = tester.getSize(find.byKey(const Key('stopMap')));
            await _pump(tester, look, f, seats: seats, withPanel: withPanel, gateLines: lines);
            expect(tester.getSize(find.byKey(const Key('stopMap'))), map, reason: why);
          }
        }
      }
    });
  });

  testWidgets('a long name in a gate line ends in an ellipsis on one row at the 640x360 phone host', (tester) async {
    final line = ShopText.gatePutOn('Name0', _longName);
    await forEachLook(tester, (look) async {
      for (final withPanel in [false, true]) {
        final why = '$look panel=$withPanel';
        await _pump(tester, look, _phone640, seats: _fewestSeats, withPanel: withPanel, gateLines: [line]);
        final text = find.text(line);
        expect(tester.widget<Text>(text).maxLines, 1, reason: why);
        expect(tester.renderObject<RenderParagraph>(text).didExceedMaxLines, isTrue, reason: '$why ellipsis');
        expect(tester.takeException(), isNull, reason: '$why no overflow');
      }
    });
  });
}
