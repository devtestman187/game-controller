import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/src/city/art/city_grid.dart';
import 'package:party_host/src/text/shop_text.dart';
import 'package:party_host/src/ui/city_face.dart';
import 'package:party_host/src/ui/city_sentence.dart';
import 'package:party_host/src/ui/map_home_header.dart';
import 'package:party_host/src/ui/map_home_lines.dart';
import 'package:party_host/src/ui/map_home_reveal.dart';
import 'package:party_host/src/ui/map_home_reveal_art.dart';

import '../support/all_looks.dart';

// The gate line and the road crew's lines on a phone host (Me5, Mg1): the rooms come from mapHomePhoneRooms in
// map_home_reveal.dart, the rows from mapHomeLineRects. A phone's words row is 50 logical px high (two lines of 14 px
// words); the floors are 14 px words and 28 px faces (docs/kid-readability.md). The name is a face, so a sentence reads
// the same for every name.

const _crewColor = Color(0xFFFFE8A3);
const _crewDot = Color(0xFFE08A00);
const _gateColor = Color(0xFFDFF5E0);
const _gateDot = Color(0xFF2E9E4F);
const _wordsFloor = 14.0;
const _faceFloor = 28.0;

/// Whether [inner] lies inside [outer].
bool _inside(Rect inner, Rect outer) =>
    inner.left >= outer.left && inner.right <= outer.right && inner.top >= outer.top && inner.bottom <= outer.bottom;

Widget _pill(CityStage stage, Rect room, Key key, Color color, Color dot, List<SentencePart> parts) =>
    Positioned.fromRect(
      rect: mapHomePlace(stage, room),
      child: MapHomeRevealPill(
        pillKey: key,
        stage: stage,
        color: color,
        fontPx: _wordsFloor,
        wraps: true,
        parts: parts,
        faceSize: _faceFloor,
        dot: dot,
      ),
    );

/// The number of lines the words of [pill] take, the face's placeholder left out.
int _lineCount(WidgetTester tester, Finder pill) {
  final words = find.descendant(
    of: find.descendant(of: pill, matching: find.byType(CitySentence)),
    matching: find.byType(RichText),
  );
  final para = tester.renderObject<RenderParagraph>(words);
  final plain = para.text.toPlainText();
  final ats = [
    for (var i = 0; i < plain.length; i++)
      if (plain[i] == '￼') i,
  ];
  expect(ats, isNotEmpty, reason: 'a face sits inside the sentence');
  final boxes = <TextBox>[];
  var from = 0;
  for (final at in [...ats, plain.length]) {
    if (at > from) boxes.addAll(para.getBoxesForSelection(TextSelection(baseOffset: from, extentOffset: at)));
    from = at + 1;
  }
  final tops = [for (final b in boxes) b.top]..sort();
  var lines = 0;
  double? lineTop;
  for (final t in tops) {
    if (lineTop == null || t - lineTop > _wordsFloor / 2) {
      lines++;
      lineTop = t;
    }
  }
  expect(para.didExceedMaxLines, isFalse, reason: 'the words fit in the 2 lines allowed');
  return lines;
}

void main() {
  for (final size in const [Size(640, 360), Size(800, 360)]) {
    for (final seats in const [4, 8]) {
      final tag = '${size.width.toInt()}x${size.height.toInt()} with $seats players';
      testWidgets('the gate line and the road crew lines on a $tag fit in 2 lines, clear of the rows', (tester) async {
        final stage = CityStage.fit(size);
        final wordsHeight = 50 / stage.unit;
        final rows = mapHomeLineRects(seats, lineHeight: 56 / stage.unit);
        final rooms = mapHomePhoneRooms(wordsHeight: wordsHeight, rows: rows, crewCount: 8);
        expect(rooms.crew.length, greaterThanOrEqualTo(2), reason: 'at least two crew lines have a room');

        final crew = sentenceParts([const SentenceName('Ann', 0)], (n) => ShopText.roadCrewBanner(n[0]));
        final gate = sentenceParts([
          const SentenceName('Ann', 0),
          const SentenceName('Bob', 1),
        ], (n) => ShopText.gatePutOn(n[0], n[1]));
        final keys = [const Key('gateLine'), for (var i = 0; i < rooms.crew.length; i++) Key('crewLine$i')];

        await pumpHostLook(
          tester,
          HostLook.menu,
          size: size,
          screen: SizedBox.fromSize(
            size: size,
            child: Stack(
              children: [
                _pill(stage, rooms.gate, keys[0], _gateColor, _gateDot, gate),
                for (var i = 0; i < rooms.crew.length; i++)
                  _pill(stage, rooms.crew[i], keys[i + 1], _crewColor, _crewDot, crew),
              ],
            ),
          ),
        );

        final pills = <Rect>[];
        for (final key in keys) {
          final pill = find.byKey(key);
          expect(pill, findsOneWidget);
          expect(_lineCount(tester, pill), lessThanOrEqualTo(2), reason: '$key takes at most 2 lines');
          final face = find.descendant(of: pill, matching: find.byType(CityFace));
          expect(face, findsWidgets);
          for (var k = 0; k < face.evaluate().length; k++) {
            final faceRect = tester.getRect(face.at(k));
            expect(faceRect.width, greaterThanOrEqualTo(_faceFloor), reason: 'a face is at least 28 px');
            expect(_inside(faceRect, tester.getRect(pill)), isTrue, reason: '$key face $faceRect is inside the pill');
          }
          final words = find.descendant(of: pill, matching: find.byType(CitySentence));
          expect(
            _inside(tester.getRect(words), tester.getRect(pill)),
            isTrue,
            reason: '$key words are inside the pill',
          );
          pills.add(tester.getRect(pill));
        }

        for (var i = 0; i < pills.length; i++) {
          expect(_inside(pills[i], Offset.zero & size), isTrue, reason: 'pill $i is on the screen: ${pills[i]}');
          for (final row in rows) {
            expect(
              pills[i].overlaps(mapHomePlace(stage, row)),
              isFalse,
              reason: 'pill $i ${pills[i]} is clear of $row',
            );
          }
          for (var j = i + 1; j < pills.length; j++) {
            expect(pills[i].overlaps(pills[j]), isFalse, reason: 'pill $i and $j do not overlap');
          }
        }
        expect(tester.takeException(), isNull);
      });
    }
  }
}
