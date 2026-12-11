import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/src/city/art/city_grid.dart';
import 'package:party_host/src/text/shop_text.dart';
import 'package:party_host/src/ui/city_face.dart';
import 'package:party_host/src/ui/host_frame.dart';
import 'package:party_host/src/ui/map_home_lines.dart';

import '../support/all_looks.dart';

/// The phone's player text floor in logical px (docs/kid-readability.md: phone player text 14).
const _textFloor = 14.0;

/// The phone's face and status icon floors in logical px (docs/kid-readability.md: face 28, status icon 18).
const _faceFloor = 28.0;
const _iconFloor = 18.0;

/// The crew note as the lib draws it at the reveal with the default pick (MapHomeStop.revealNotes).
const _crewNote = ShopText.roadworks + ShopText.byDefault;

/// A seat with no stop open (isLocked null), so its note shows.
MapHomeLine _openLine(int number) => (
  standing: (playerId: 'p$number', rank: number, tilesToGo: 5, bolts: 10 + number),
  name: 'Name $number',
  number: number,
  character: null,
  isLocked: null,
);

Finder _icon(Finder row, CityStatusIconKind kind) =>
    find.descendant(of: row, matching: find.byWidgetPredicate((w) => w is CityStatusIcon && w.kind == kind));

/// The shorter side of a widget's rendered rect, FittedBox scale included.
double _shortSide(WidgetTester tester, Finder finder) => tester.getRect(finder).shortestSide;

void main() {
  for (final look in HostLook.values) {
    for (final size in const [Size(800, 360), Size(640, 360)]) {
      for (final players in const [4, 8]) {
        testWidgets('the phone row note at ${size.width.toInt()}x${size.height.toInt()}, $players players: '
            'drawn at the phone floor, inside its row, no overflow; $look', (tester) async {
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.resetDevicePixelRatio);
          final lines = [for (var n = 1; n <= players; n++) _openLine(n)];
          final notes = {for (final line in lines) line.standing.playerId: _crewNote};
          final stage = CityStage.fit(size);
          await pumpHostLook(
            tester,
            look,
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

          final rows = <String, Rect>{};
          for (final line in lines) {
            final id = line.standing.playerId;
            final rowFinder = find.byKey(Key('mapHomeLine-$id'));
            final noteFinder = find.byKey(Key('mapHomeNote-$id'));
            expect(noteFinder, findsOneWidget, reason: '$id: note shown');
            final row = tester.getRect(rowFinder);
            rows[id] = row;
            final note = tester.getRect(noteFinder);
            expect(
              row.inflate(0.5).contains(note.topLeft) && row.inflate(0.5).contains(note.bottomRight),
              isTrue,
              reason: '$id: note inside the row',
            );
            final size0 = '${size.width.toInt()}x${size.height.toInt()}';

            // Face and icons in the same noted row, rendered size (FittedBox scale included).
            final face = find.descendant(of: rowFinder, matching: find.byType(CityFace));
            expect(face, findsOneWidget, reason: '$id: one face');
            final faceH = tester.getRect(face).height;
            final star = _icon(rowFinder, CityStatusIconKind.star);
            final bolt = _icon(rowFinder, CityStatusIconKind.bolt);
            expect(star, findsOneWidget, reason: '$id: star');
            expect(bolt, findsOneWidget, reason: '$id: bolt');
            final starS = _shortSide(tester, star);
            final boltS = _shortSide(tester, bolt);
            // Any other status icon in the row (check or hourglass); a noted row has none, so the count is printed.
            final status = find.descendant(
              of: rowFinder,
              matching: find.byWidgetPredicate(
                (w) => w is CityStatusIcon && w.kind != CityStatusIconKind.star && w.kind != CityStatusIconKind.bolt,
              ),
            );
            final statusCount = status.evaluate().length;
            final statusSides = [for (var i = 0; i < statusCount; i++) _shortSide(tester, status.at(i))];

            // The note text: not cut. Its paragraph did not exceed one line, and its natural width (no width limit)
            // fits the width it was given.
            final textFinder = find.descendant(of: noteFinder, matching: find.byType(Text));
            final text = tester.widget<Text>(textFinder);
            expect(text.data, _crewNote, reason: '$id: the crew note text');
            final paragraph = tester.renderObject<RenderParagraph>(textFinder);
            final noteTextW = paragraph.size.width;
            final painter = TextPainter(
              text: TextSpan(text: _crewNote, style: text.style),
              textDirection: TextDirection.ltr,
              textScaler: MediaQuery.textScalerOf(tester.element(textFinder)),
            )..layout();
            final naturalW = painter.width;
            painter.dispose();

            // A scaling ancestor (FittedBox) scales the note's rendered height against its layout height.
            final scale = note.height / tester.getSize(noteFinder).height;
            final drawnPx = text.style!.fontSize! * scale;
            final measured =
                '$id $size0 players=$players face=${faceH.toStringAsFixed(1)} star=${starS.toStringAsFixed(1)} '
                'bolt=${boltS.toStringAsFixed(1)} status=$statusCount${statusSides.map((s) => ' ${s.toStringAsFixed(1)}').join()} '
                'note=${drawnPx.toStringAsFixed(2)}px natural=${naturalW.toStringAsFixed(1)} '
                'shown=${noteTextW.toStringAsFixed(1)} row=${row.height.toStringAsFixed(1)}';
            debugPrint('mapHomeNote $measured');

            expect(faceH, greaterThanOrEqualTo(_faceFloor), reason: 'face floor: $measured');
            expect(starS, greaterThanOrEqualTo(_iconFloor), reason: 'star floor: $measured');
            expect(boltS, greaterThanOrEqualTo(_iconFloor), reason: 'bolt floor: $measured');
            for (final s in statusSides) {
              expect(s, greaterThanOrEqualTo(_iconFloor), reason: 'status icon floor: $measured');
            }
            // At most two lines, and the whole text is drawn: laid out at the shown width it needs no more than two lines.
            expect(paragraph.didExceedMaxLines, isFalse, reason: 'note cut by its line limit: $measured');
            final wrapped = TextPainter(
              text: TextSpan(text: _crewNote, style: text.style),
              textDirection: TextDirection.ltr,
              textScaler: MediaQuery.textScalerOf(tester.element(textFinder)),
              maxLines: 2,
            )..layout(maxWidth: noteTextW + 0.5);
            final wrappedCut = wrapped.didExceedMaxLines;
            final wrappedLines = wrapped.computeLineMetrics().length;
            wrapped.dispose();
            expect(wrappedCut, isFalse, reason: 'note needs more than two lines: $measured');
            expect(wrappedLines, lessThanOrEqualTo(2), reason: 'note lines: $measured');
            expect(
              paragraph.size.height,
              lessThanOrEqualTo(note.height + 0.5),
              reason: 'note text taller than its pill',
            );
            expect(
              drawnPx,
              greaterThanOrEqualTo(_textFloor),
              reason:
                  '$id at $size0, $players players: note drawn at ${drawnPx.toStringAsFixed(2)} px, floor $_textFloor',
            );
          }
          final ids = rows.keys.toList();
          for (var i = 0; i < ids.length; i++) {
            for (var j = i + 1; j < ids.length; j++) {
              expect(rows[ids[i]]!.overlaps(rows[ids[j]]!), isFalse, reason: '${ids[i]} and ${ids[j]} overlap');
            }
          }
        });
      }
    }
  }
}
