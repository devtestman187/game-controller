import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/src/city/art/city_grid.dart';
import 'package:party_host/src/text/map_home_text.dart';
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

  for (final look in HostLook.values) {
    testWidgets('a line says rank, name, tiles to go and Bolts; tied players share a number; no points; $look', (
      tester,
    ) async {
      final lines = [_line('a', 1, 1, toGo: 2), _line('b', 2, 1, toGo: 2), _line('c', 3, 3, toGo: 0, bolts: 7)];
      await _pump(tester, look, (stage) => MapHomeLines(stage: stage, lines: lines, pixelRatio: 2));
      expect(tester.widget<Text>(find.byKey(const Key('mapHomeRank-a'))).data, '1');
      expect(tester.widget<Text>(find.byKey(const Key('mapHomeRank-b'))).data, '1', reason: 'tied: the same number');
      expect(tester.widget<Text>(find.byKey(const Key('mapHomeRank-c'))).data, '3', reason: 'the next rank skips');
      expect(tester.widget<Text>(find.byKey(const Key('mapHomeToGo-a'))).data, MapHomeText.toGo(2));
      expect(tester.widget<Text>(find.byKey(const Key('mapHomeToGo-c'))).data, 'At the Plaza');
      expect(tester.widget<Text>(find.byKey(const Key('mapHomeBolts-c'))).data, '7');
      expect(tester.widget<Text>(find.byKey(const Key('mapHomeName-b'))).data, 'Name 2');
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
      expect(tester.widget<Text>(find.byKey(const Key('mapHomeChoosing-b'))).data, MapHomeText.choosing);
      expect(find.byKey(const Key('mapHomeLocked-b')), findsNothing);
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
  }

  test('the words: who won the round, and a distance of none', () {
    expect(MapHomeText.roundWon(['Sam']), 'Sam won the round');
    expect(MapHomeText.roundWon(['Sam', 'Leo']), 'Sam and Leo won the round');
    expect(MapHomeText.roundWon(['Sam', 'Leo', 'Ava']), 'Sam, Leo and Ava won the round');
    expect(MapHomeText.toGo(1), '1 to go');
    expect(MapHomeText.toGo(0), 'At the Plaza');
  });
}
