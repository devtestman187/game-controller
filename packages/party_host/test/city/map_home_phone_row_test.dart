import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/src/city/art/city_grid.dart';
import 'package:party_host/src/ui/city_face.dart';
import 'package:party_host/src/ui/host_frame.dart';
import 'package:party_host/src/ui/map_home_lines.dart';

import '../support/all_looks.dart';

/// The phone host's floors in logical px (docs/kid-readability.md): face 28, status icon 18. A frame of 1 frame px per
/// logical px, so the sizes below are read straight off the tree.
const _faceFloor = 28.0;
const _iconFloor = 18.0;

/// Seats 1 to 8: a check, an hourglass, or no status (null) in turn.
const _locks = <bool?>[true, false, null, true, false, null, true, false];

MapHomeLine _line(int number) => (
  standing: (playerId: 'p$number', rank: number, tilesToGo: number == 1 ? 12 : 5, bolts: 10 + number),
  name: 'Name $number',
  number: number,
  character: null,
  isLocked: _locks[number - 1],
);

Finder _icon(Finder row, CityStatusIconKind kind) =>
    find.descendant(of: row, matching: find.byWidgetPredicate((w) => w is CityStatusIcon && w.kind == kind));

void main() {
  for (final look in HostLook.values) {
    for (final size in const [Size(800, 360), Size(640, 360)]) {
      for (final players in const [4, 8]) {
        testWidgets('the phone row at ${size.width.toInt()}x${size.height.toInt()}, $players players: '
            'icons for to-go, Bolts and status, no words, floors met; $look', (tester) async {
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.resetDevicePixelRatio);
          final lines = [for (var n = 1; n <= players; n++) _line(n)];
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
                  children: [MapHomeLines(stage: stage, lines: lines, pixelRatio: 1)],
                ),
              ),
            ),
          );
          await tester.pump();
          expect(tester.takeException(), isNull, reason: 'no overflow');
          expect(find.textContaining('to go'), findsNothing);
          expect(find.textContaining('Picking'), findsNothing);
          expect(find.textContaining('Choosing'), findsNothing);
          expect(find.textContaining('At the Plaza'), findsNothing);

          for (final line in lines) {
            final id = line.standing.playerId;
            final rowFinder = find.byKey(Key('mapHomeLine-$id'));
            final row = tester.getRect(rowFinder);
            bool inside(Rect r) => row.inflate(0.5).contains(r.topLeft) && row.inflate(0.5).contains(r.bottomRight);

            final face = find.descendant(of: rowFinder, matching: find.byType(CityFace));
            expect(face, findsOneWidget, reason: '$id: one face');
            expect(tester.getSize(face).height, greaterThanOrEqualTo(_faceFloor), reason: '$id: face floor');
            expect(inside(tester.getRect(face)), isTrue, reason: '$id: face inside the row');

            final star = _icon(rowFinder, CityStatusIconKind.star);
            final bolt = _icon(rowFinder, CityStatusIconKind.bolt);
            expect(star, findsOneWidget, reason: '$id: star');
            expect(bolt, findsOneWidget, reason: '$id: bolt');
            expect(tester.getSize(star).width, greaterThanOrEqualTo(_iconFloor), reason: '$id: star floor');
            expect(tester.getSize(bolt).width, greaterThanOrEqualTo(_iconFloor), reason: '$id: bolt floor');
            expect(inside(tester.getRect(star)), isTrue, reason: '$id: star inside the row');
            expect(inside(tester.getRect(bolt)), isTrue, reason: '$id: bolt inside the row');

            final toGo = tester.widget<Text>(find.byKey(Key('mapHomeToGo-$id')));
            expect(toGo.data, '${line.standing.tilesToGo}', reason: '$id: just the number');
            expect(tester.widget<Text>(find.byKey(Key('mapHomeBolts-$id'))).data, '${line.standing.bolts}');

            final locked = line.isLocked;
            final check = _icon(rowFinder, CityStatusIconKind.check);
            final glass = _icon(rowFinder, CityStatusIconKind.hourglass);
            expect(check, locked == true ? findsOneWidget : findsNothing, reason: '$id: check');
            expect(glass, locked == false ? findsOneWidget : findsNothing, reason: '$id: hourglass');
            if (locked != null) {
              final status = locked ? check : glass;
              expect(tester.getSize(status).width, greaterThanOrEqualTo(_iconFloor), reason: '$id: status floor');
              expect(inside(tester.getRect(status)), isTrue, reason: '$id: status inside the row');
            }
          }
        });
      }
    }
  }
}
