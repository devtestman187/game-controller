import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/src/city/art/city_grid.dart';
import 'package:party_host/src/text/shop_text.dart';
import 'package:party_host/src/ui/host_frame.dart';
import 'package:party_host/src/ui/map_home_lines.dart';

import '../support/all_looks.dart';

/// The phone's player text floor in logical px (docs/kid-readability.md: phone player text 14).
const _textFloor = 14.0;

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

            final text = tester.widget<Text>(find.descendant(of: noteFinder, matching: find.byType(Text)));
            expect(text.data, _crewNote, reason: '$id: the crew note text');
            // A scaling ancestor (FittedBox) scales the note's rendered height against its layout height.
            final scale = note.height / tester.getSize(noteFinder).height;
            final drawnPx = text.style!.fontSize! * scale;
            debugPrint(
              'mapHomeNote $id ${size.width.toInt()}x${size.height.toInt()} players=$players '
              'drawn=${drawnPx.toStringAsFixed(2)}px row=${row.height.toStringAsFixed(1)}',
            );
            expect(
              drawnPx,
              greaterThanOrEqualTo(_textFloor),
              reason:
                  '$id at ${size.width.toInt()}x${size.height.toInt()}, $players players: '
                  'note drawn at ${drawnPx.toStringAsFixed(2)} px, floor $_textFloor',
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
