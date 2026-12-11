import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/src/city/art/city_grid.dart';
import 'package:party_host/src/text/shop_text.dart';
import 'package:party_host/src/ui/host_frame.dart';
import 'package:party_host/src/ui/map_home_header.dart';
import 'package:party_host/src/ui/map_home_lines.dart';
import 'package:party_host/src/ui/map_home_reveal.dart';

import '../support/all_looks.dart';

/// A phone row with no note: 56 logical px (map_home_lines.dart `_phoneLineLp`, the spec's 56-lp row).
const _rowLp = 56.0;

/// The notes the stage passes once the tiles are down (MapHomeStop.revealNotes): seat 1 saved, seat 2 had the road crew
/// by default, seat 3 picked it. The phone shows none of them.
Map<String, String> _stageNotes() => {
  'p1': '+2 Bolts',
  'p2': ShopText.roadworks + ShopText.byDefault,
  'p3': ShopText.roadworks,
};

/// Slack for the rounding of scaled rects, in px.
const _slack = 0.5;

/// A seat with no stop open (isLocked null), so its note shows.
MapHomeLine _line(int number) => (
  standing: (playerId: 'p$number', rank: number, tilesToGo: 5, bolts: 10 + number),
  name: 'Name $number',
  number: number,
  character: null,
  isLocked: null,
);

String _fmt(Rect r) =>
    '(${r.left.toStringAsFixed(1)}, ${r.top.toStringAsFixed(1)}, ${r.width.toStringAsFixed(1)} x ${r.height.toStringAsFixed(1)})';

/// Whether [r] lies inside [outer], with [_slack].
bool _within(Rect r, Rect outer) =>
    r.left >= outer.left - _slack &&
    r.top >= outer.top - _slack &&
    r.right <= outer.right + _slack &&
    r.bottom <= outer.bottom + _slack;

/// Whether [a] and [b] are the same rect, with [_slack].
bool _same(Rect a, Rect b) =>
    (a.left - b.left).abs() <= _slack &&
    (a.top - b.top).abs() <= _slack &&
    (a.width - b.width).abs() <= _slack &&
    (a.height - b.height).abs() <= _slack;

/// The gate and crew rooms the reveal lays out on a phone (map_home_reveal.dart:179-188): its rows are 56 lp high, and
/// its words rows 50 lp. Crew count 8 gives every room the phone has (crew_line_phone_fit_test.dart:87 asserts two).
({Rect gate, List<Rect> crew}) _revealRooms(CityStage stage, int seats) {
  final rows = mapHomeLineRects(seats, lineHeight: _rowLp / stage.unit);
  return mapHomePhoneRooms(wordsHeight: 50 / stage.unit, rows: rows, crewCount: 8);
}

/// Pumps the phone map home lines on [stage] at [size], one device px per logical px.
Future<void> _pump(
  WidgetTester tester,
  HostLook look,
  Size size,
  CityStage stage,
  List<MapHomeLine> lines,
  Map<String, String> notes,
) async {
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetDevicePixelRatio);
  await pumpHostLook(
    tester,
    look,
    size: size,
    screen: HostFrameInfo(
      scale: 1,
      frame: size,
      child: SizedBox.fromSize(
        size: size,
        child: Stack(
          children: [MapHomeLines(stage: stage, lines: lines, pixelRatio: 1, notes: notes)],
        ),
      ),
    ),
  );
  await tester.pump();
  expect(tester.takeException(), isNull, reason: 'no overflow');
}

/// Each line's row as drawn, by player id.
Map<String, Rect> _drawnRows(WidgetTester tester, List<MapHomeLine> lines) => {
  for (final line in lines)
    line.standing.playerId: tester.getRect(find.byKey(Key('mapHomeLine-${line.standing.playerId}'))),
};

void main() {
  for (final look in HostLook.values) {
    for (final size in const [Size(800, 360), Size(640, 360)]) {
      for (final players in const [4, 8]) {
        final tag = '${size.width.toInt()}x${size.height.toInt()}, $players players, $look';

        testWidgets('notes on, $tag: every row on the screen and clear of the gate and crew rooms', (tester) async {
          final lines = [for (var n = 1; n <= players; n++) _line(n)];
          final stage = CityStage.fit(size);
          await _pump(tester, look, size, stage, lines, _stageNotes());

          final rooms = _revealRooms(stage, players);
          final roomRects = [mapHomePlace(stage, rooms.gate), for (final c in rooms.crew) mapHomePlace(stage, c)];
          expect(roomRects.length, greaterThanOrEqualTo(3), reason: 'the gate room and two crew rooms');
          final drawn = _drawnRows(tester, lines);
          final rowsText = 'rows: ${drawn.values.map(_fmt).join(' ')}';
          final roomsText = 'rooms: ${roomRects.map(_fmt).join(' ')}';
          final screen = Offset.zero & size;

          for (final entry in drawn.entries) {
            final row = entry.value;
            expect(_within(row, screen), isTrue, reason: '${entry.key} row ${_fmt(row)} is off the screen; $rowsText');
            for (final room in roomRects) {
              expect(
                row.overlaps(room),
                isFalse,
                reason: '${entry.key} row ${_fmt(row)} overlaps room ${_fmt(room)}; $rowsText; $roomsText',
              );
            }
          }
        });

        testWidgets('no notes, $tag: every row keeps the 56 lp height, on the screen and clear of each other', (
          tester,
        ) async {
          final lines = [for (var n = 1; n <= players; n++) _line(n)];
          final stage = CityStage.fit(size);
          await _pump(tester, look, size, stage, lines, const {});

          final drawn = _drawnRows(tester, lines);
          final rowsText = 'rows: ${drawn.values.map(_fmt).join(' ')}';
          final screen = Offset.zero & size;
          for (final entry in drawn.entries) {
            final row = entry.value;
            expect(row.height, closeTo(_rowLp, _slack), reason: '${entry.key} row is not 56 lp; $rowsText');
            expect(_within(row, screen), isTrue, reason: '${entry.key} row ${_fmt(row)} is off the screen; $rowsText');
          }
          final ids = drawn.keys.toList();
          for (var i = 0; i < ids.length; i++) {
            for (var j = i + 1; j < ids.length; j++) {
              expect(
                drawn[ids[i]]!.overlaps(drawn[ids[j]]!),
                isFalse,
                reason: '${ids[i]} and ${ids[j]} overlap; $rowsText',
              );
            }
          }
        });

        testWidgets('notes on, $tag: the reveal lays its rooms on the rows the lines draw', (tester) async {
          final lines = [for (var n = 1; n <= players; n++) _line(n)];
          final stage = CityStage.fit(size);
          await _pump(tester, look, size, stage, lines, _stageNotes());

          // The reveal's rows (56 lp on the phone) against the rows the lines draw with the stage's notes passed.
          final revealRows = mapHomeLineRects(players, lineHeight: _rowLp / stage.unit);
          final drawn = _drawnRows(tester, lines);
          for (var i = 0; i < lines.length; i++) {
            final id = lines[i].standing.playerId;
            final expected = mapHomePlace(stage, revealRows[i]);
            final row = drawn[id]!;
            expect(
              _same(row, expected),
              isTrue,
              reason: '$id: the reveal rooms are laid on row ${_fmt(expected)}, the lines draw ${_fmt(row)}',
            );
          }
        });
      }
    }
  }
}
