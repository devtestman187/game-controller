import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/src/city/art/city_grid.dart';
import 'package:party_host/src/text/map_home_text.dart';
import 'package:party_host/src/ui/city_face.dart';
import 'package:party_host/src/ui/host_frame.dart';
import 'package:party_host/src/ui/map_home_header.dart';
import 'package:party_host/src/ui/map_home_lines.dart';

import '../support/all_looks.dart';

/// The TV's frame: 960x540 drawn at scale 2.
const _frame = Size(960, 540);

MapHomeLine _line(String id, int number, int rank, {int toGo = 3, int bolts = 2, bool? isLocked}) => (
  standing: (playerId: id, rank: rank, tilesToGo: toGo, bolts: bolts),
  name: 'Name $number',
  number: number,
  character: null,
  isLocked: isLocked,
);

Future<void> _pump(WidgetTester tester, HostLook look, Widget Function(CityStage stage) build) async {
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetDevicePixelRatio);
  final stage = CityStage.fit(_frame);
  await pumpHostLook(
    tester,
    look,
    screen: HostFrameInfo(
      scale: 2,
      frame: _frame,
      child: SizedBox.fromSize(
        size: _frame,
        child: Stack(children: [build(stage)]),
      ),
    ),
  );
  await tester.pump();
}

void main() {
  test(
    'the lines have a room each: inside the stage, none over another, and clear of the dial, for 1 to 8 players',
    () {
      final stage = CityStage.fit(_frame);
      final dial = mapHomeDialRect(stage);
      for (var players = 1; players <= 8; players++) {
        final rects = mapHomeLineRects(players);
        expect(rects, hasLength(players));
        for (var i = 0; i < rects.length; i++) {
          expect(rects[i].left, greaterThanOrEqualTo(0));
          expect(rects[i].right, lessThanOrEqualTo(cityStageWidth));
          expect(rects[i].bottom, lessThanOrEqualTo(cityStageHeight));
          final onScreen = Rect.fromLTWH(
            stage.origin.dx + rects[i].left * stage.unit,
            stage.origin.dy + rects[i].top * stage.unit,
            rects[i].width * stage.unit,
            rects[i].height * stage.unit,
          );
          expect(onScreen.overlaps(dial), isFalse, reason: '$players players: line $i meets the dial');
          for (var j = i + 1; j < rects.length; j++) {
            expect(rects[i].overlaps(rects[j]), isFalse, reason: '$players players: lines $i and $j meet');
          }
        }
      }
    },
  );

  test('four players or fewer stand two by two under the header, five or more in the four corners', () {
    final four = mapHomeLineRects(4);
    expect({for (final r in four) r.top}, hasLength(2), reason: 'two rows');
    expect(four.every((r) => r.top < 400), isTrue);
    final eight = mapHomeLineRects(8);
    expect(eight.where((r) => r.top < 400), hasLength(4), reason: 'two lines in each top corner');
    expect(eight.where((r) => r.top > 700), hasLength(4), reason: 'two lines in each bottom corner');
  });

  test('the rooms go by seat: left column first at four players, the corners top left, bottom left, top right, bottom right', () {
    final four = mapHomeLineRects(4);
    expect(four[0].left, four[1].left, reason: 'seats 1 and 2 in the left column');
    expect(four[0].top, lessThan(four[1].top));
    expect(four[2].left, greaterThan(four[0].left), reason: 'seats 3 and 4 in the right one');
    expect(four[2].top, four[0].top);
    final eight = mapHomeLineRects(8);
    expect([for (final r in eight) r.left < 960], [true, true, true, true, false, false, false, false]);
    expect([for (final r in eight) r.top < 540], [true, true, false, false, true, true, false, false]);
  });

  for (final look in HostLook.values) {
    testWidgets('a line stands in its seat room, whatever its rank, and a note ends the line; $look', (tester) async {
      // Listed best first, as the standings give them: seat 3 leads, but its line is the third in its column.
      final lines = [_line('c', 3, 1), _line('a', 1, 2), _line('b', 2, 3)];
      await _pump(
        tester,
        look,
        (stage) => MapHomeLines(stage: stage, lines: lines, pixelRatio: 2, notes: const {'b': '+2 Bolts'}),
      );
      final a = tester.getTopLeft(find.byKey(const Key('mapHomeLine-a')));
      final b = tester.getTopLeft(find.byKey(const Key('mapHomeLine-b')));
      final c = tester.getTopLeft(find.byKey(const Key('mapHomeLine-c')));
      expect(a.dx, b.dx, reason: 'seats 1 and 2 share a column');
      expect(a.dy, lessThan(b.dy));
      expect(c.dx, greaterThan(a.dx), reason: 'seat 3 in the right column, though it leads');
      expect(tester.widget<Text>(find.byKey(const Key('mapHomeRank-c'))).data, '1');
      expect(
        find.descendant(of: find.byKey(const Key('mapHomeNote-b')), matching: find.text('+2 Bolts')),
        findsOneWidget,
      );
      expect(find.byKey(const Key('mapHomeNote-a')), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('a line says rank, name, tiles to go and Bolts; tied players share a number; no points; $look', (
      tester,
    ) async {
      final lines = [_line('a', 1, 1, toGo: 2), _line('b', 2, 1, toGo: 2), _line('c', 3, 3, toGo: 0, bolts: 7)];
      await _pump(tester, look, (stage) => MapHomeLines(stage: stage, lines: lines, pixelRatio: 2));
      expect(tester.widget<Text>(find.byKey(const Key('mapHomeRank-a'))).data, '1');
      expect(tester.widget<Text>(find.byKey(const Key('mapHomeRank-b'))).data, '1', reason: 'tied: the same number');
      expect(tester.widget<Text>(find.byKey(const Key('mapHomeRank-c'))).data, '3', reason: 'the next rank skips');
      expect(tester.widget<Text>(find.byKey(const Key('mapHomeToGo-a'))).data, '2');
      expect(tester.widget<Text>(find.byKey(const Key('mapHomeToGo-c'))).data, '0');
      expect(tester.widget<Text>(find.byKey(const Key('mapHomeBolts-c'))).data, '7');
      expect(find.text('Name 2'), findsNothing, reason: 'the name is not drawn: a face stands for it');
      expect(find.byKey(const Key('mapHomeName-b')), findsNothing);
      expect(find.bySemanticsLabel('Name 2'), findsOneWidget, reason: 'screen readers still get the name');
      expect(find.textContaining('to go'), findsNothing);
      expect(find.textContaining(RegExp('point', caseSensitive: false)), findsNothing);
      expect(find.byKey(const Key('mapHomeCrown-a')), findsOneWidget, reason: 'first place wears the crown');
      expect(find.byKey(const Key('mapHomeCrown-b')), findsOneWidget, reason: 'and so does a tie for it');
      expect(find.byKey(const Key('mapHomeCrown-c')), findsNothing);
      expect(find.byKey(const Key('mapHomeChoosing-a')), findsNothing, reason: 'no stop, nothing to choose');
      expect(tester.takeException(), isNull);
    });

    testWidgets('while a stop is open a line says Choosing or shows the lock; $look', (tester) async {
      final lines = [_line('a', 1, 1, isLocked: true), _line('b', 2, 2, isLocked: false)];
      await _pump(tester, look, (stage) => MapHomeLines(stage: stage, lines: lines, pixelRatio: 2));
      expect(find.byKey(const Key('mapHomeLocked-a')), findsOneWidget);
      expect(find.byKey(const Key('mapHomeChoosing-a')), findsNothing);
      expect(tester.widget<CityStatusIcon>(find.byKey(const Key('mapHomeLocked-a'))).kind, CityStatusIconKind.check);
      expect(
        tester.widget<CityStatusIcon>(find.byKey(const Key('mapHomeChoosing-b'))).kind,
        CityStatusIconKind.hourglass,
      );
      expect(find.byKey(const Key('mapHomeLocked-b')), findsNothing);
      expect(find.text(MapHomeText.choosing), findsNothing, reason: 'an hourglass, not the word');
    });

    testWidgets('each row shows its own seat face, rows stay in seat order, a tie shows 1, 1, 3; $look', (
      tester,
    ) async {
      // Listed best first (and out of seat order), with seats 1 and 2 tied for first.
      final lines = [_line('b', 2, 1, toGo: 2), _line('a', 1, 1, toGo: 2), _line('c', 3, 3, toGo: 5)];
      await _pump(tester, look, (stage) => MapHomeLines(stage: stage, lines: lines, pixelRatio: 2));
      int seatOf(String id) => tester
          .widget<CityFace>(find.descendant(of: find.byKey(Key('mapHomeLine-$id')), matching: find.byType(CityFace)))
          .seat;
      expect([seatOf('a'), seatOf('b'), seatOf('c')], [0, 1, 2], reason: 'each face is its own seat');
      final a = tester.getTopLeft(find.byKey(const Key('mapHomeLine-a')));
      final b = tester.getTopLeft(find.byKey(const Key('mapHomeLine-b')));
      expect(a.dy, lessThan(b.dy), reason: 'seat order, not rank order');
      expect(
        [
          for (final id in ['a', 'b', 'c']) tester.widget<Text>(find.byKey(Key('mapHomeRank-$id'))).data,
        ],
        ['1', '1', '3'],
      );
      expect(find.text('Name 1'), findsNothing);
    });

    testWidgets('faces and icons meet the icon floor on the TV; the row is narrower than its room; $look', (
      tester,
    ) async {
      final lines = [_line('a', 1, 1, isLocked: true), _line('b', 2, 2, isLocked: false)];
      await _pump(tester, look, (stage) => MapHomeLines(stage: stage, lines: lines, pixelRatio: 2));
      // The frame is 960x540 px at 2 logical px per frame px: a 1920x1080 screen. Floors: face 43.2, icon 27.
      const screen = Size(1920, 1080);
      for (final id in ['a', 'b']) {
        final face = tester.getSize(
          find.descendant(of: find.byKey(Key('mapHomeLine-$id')), matching: find.byType(CityFace)),
        );
        expect(face.width * 2, greaterThanOrEqualTo(cityFaceMinSize(screen)), reason: 'face $id');
        expect(face.height * 2, greaterThanOrEqualTo(43.2), reason: 'face $id');
        final status = tester.getSize(find.byKey(Key(id == 'a' ? 'mapHomeLocked-a' : 'mapHomeChoosing-b')));
        expect(status.width * 2, greaterThanOrEqualTo(cityIconMinSize(screen)), reason: 'status icon $id');
        expect(status.width * 2, greaterThanOrEqualTo(27));
        final star = tester.getSize(
          find.descendant(of: find.byKey(Key('mapHomeLine-$id')), matching: find.byType(CityStatusIcon)).first,
        );
        expect(star.width * 2, greaterThanOrEqualTo(27), reason: 'star $id');
        // A row of 570 stage units would be 285 frame px; the content is narrower.
        expect(tester.getSize(find.byKey(Key('mapHomeLine-$id'))).width, lessThan(570 * 0.5 * 0.8), reason: id);
      }
    });

    testWidgets('a phone row (text under its 14 px floor) draws the seat face, never the name; $look', (tester) async {
      // 0.5 dp per frame px: 34 stage units (17 px at this frame) sit under the 14 dp floor (28 px), so the row is the phone's.
      final lines = [_line('a', 1, 1, toGo: 2), _line('b', 2, 2, toGo: 0, bolts: 7, isLocked: true)];
      await _pump(tester, look, (stage) => MapHomeLines(stage: stage, lines: lines, pixelRatio: 0.5));
      expect(find.byKey(const Key('mapHomeName-b')), findsNothing);
      expect(find.text('Name 2'), findsNothing, reason: 'the name is not drawn: a face stands for it');
      expect(find.bySemanticsLabel('Name 2'), findsOneWidget, reason: 'screen readers still get the name');
      final face = tester.widget<CityFace>(
        find.descendant(of: find.byKey(const Key('mapHomeLine-b')), matching: find.byType(CityFace)),
      );
      expect(face.seat, 1, reason: 'seat 2 wears its own face');
      final size = tester.getSize(
        find.descendant(of: find.byKey(const Key('mapHomeLine-b')), matching: find.byType(CityFace)),
      );
      expect(size.height * 0.5, greaterThanOrEqualTo(28), reason: 'the phone face floor is 28 dp');
      expect(find.byKey(const Key('mapHomeLocked-b')), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('the final map wears the night\'s crown; a long name is cut, not overflowed; $look', (tester) async {
      final lines = [
        (
          standing: (playerId: 'a', rank: 1, tilesToGo: 1, bolts: 4),
          name: 'Bartholomew the Magnificent of Nightshade',
          number: 1,
          character: null,
          isLocked: null,
        ),
      ];
      await _pump(tester, look, (stage) => MapHomeLines(stage: stage, lines: lines, pixelRatio: 2, isFinal: true));
      expect(find.byKey(const Key('nightCrown-a')), findsOneWidget);
      expect(find.byKey(const Key('mapHomeCrown-a')), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('the header holds two lines, and the chip and banner end left of the dial; $look', (tester) async {
      await _pump(
        tester,
        look,
        (stage) => Stack(
          children: [
            MapHomeHeader(
              stage: stage,
              title: MapHomeText.afterGame(4, 5),
              line: MapHomeText.closestLeads,
              lineKey: const Key('mapHomeHeaderLine'),
              pixelRatio: 2,
            ),
            MapHomeChip(stage: stage, isLastRound: true, results: MapHomeText.roundWon(['Sam', 'Leo']), pixelRatio: 2),
          ],
        ),
      );
      final stage = CityStage.fit(_frame);
      expect(tester.widget<Text>(find.byKey(const Key('mapHomeTitle'))).data, 'After game 4 of 5');
      expect(tester.widget<Text>(find.byKey(const Key('mapHomeHeaderLine'))).data, 'Closest to the Plaza leads');
      final dial = mapHomeDialRect(stage);
      expect(tester.getRect(find.byKey(const Key('nightScoreChip'))).right, lessThanOrEqualTo(dial.left));
      expect(tester.getRect(find.byKey(const Key('nightLastRoundBanner'))).right, lessThanOrEqualTo(dial.left));
      expect(tester.getRect(find.byKey(const Key('mapHomeResultsBanner'))).right, lessThanOrEqualTo(dial.left));
      expect(tester.takeException(), isNull);
    });

    // Key events keep the winner's name (lesstext M4): the chip's results line names the winners, not a face.
    testWidgets('the chip shows the winner names in its results line; $look', (tester) async {
      await _pump(
        tester,
        look,
        (stage) => Stack(
          children: [
            MapHomeChip(stage: stage, isLastRound: false, results: MapHomeText.roundWon(['Sam', 'Leo']), pixelRatio: 2),
          ],
        ),
      );
      final banner = find.byKey(const Key('mapHomeResultsBanner'));
      expect(find.descendant(of: banner, matching: find.text('Sam and Leo won this game')), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  test('the words: who won this game, and a distance of none', () {
    expect(MapHomeText.roundWon(['Sam']), 'Sam won this game');
    expect(MapHomeText.roundWon(['Sam', 'Leo']), 'Sam and Leo won this game');
    expect(MapHomeText.roundWon(['Sam', 'Leo', 'Ava']), 'Sam, Leo and Ava won this game');
    expect(MapHomeText.toGo(1), '1 to go');
    expect(MapHomeText.toGo(0), 'At the Plaza');
  });
}
