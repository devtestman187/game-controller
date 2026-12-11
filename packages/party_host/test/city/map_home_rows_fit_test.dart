import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/src/city/art/city_grid.dart';
import 'package:party_host/src/ui/city_face.dart';
import 'package:party_host/src/ui/host_frame.dart';
import 'package:party_host/src/ui/map_home_lines.dart';

import '../support/all_looks.dart';

/// The 1280x720 TV: a 640x360 frame drawn at scale 2. Its text floor is 4 percent of the screen's height, 28.8 logical px.
const _frame = Size(640, 360);
const _tvFloorLp = 28.8;

/// Eight players: seats 1 to 8 with a check, an hourglass, or no status (null) in turn.
const _locks = <bool?>[true, false, null, true, false, null, true, false];

MapHomeLine _line(int number) => (
  standing: (playerId: 'p$number', rank: number, tilesToGo: 5, bolts: 10 + number),
  name: 'Name $number',
  number: number,
  character: null,
  isLocked: _locks[number - 1],
);

/// Whether [r] lies inside [row] (half a px of slack for the rounding of the scaled text).
bool _inside(Rect r, Rect row) => row.inflate(0.5).contains(r.topLeft) && row.inflate(0.5).contains(r.bottomRight);

void main() {
  for (final look in HostLook.values) {
    testWidgets(
      '8 seats on the 1280x720 TV: nothing overflows, and each row holds its face, stars, bolts and status; $look',
      (tester) async {
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetDevicePixelRatio);
        final lines = [for (var n = 1; n <= 8; n++) _line(n)];
        final stage = CityStage.fit(_frame);
        await pumpHostLook(
          tester,
          look,
          screen: HostFrameInfo(
            scale: 2,
            frame: _frame,
            child: SizedBox.fromSize(
              size: _frame,
              child: Stack(
                children: [MapHomeLines(stage: stage, lines: lines, pixelRatio: 2, tvFloorLp: _tvFloorLp)],
              ),
            ),
          ),
        );
        await tester.pump();
        expect(tester.takeException(), isNull, reason: 'nothing clips or overflows');

        for (final line in lines) {
          final id = line.standing.playerId;
          final rowFinder = find.byKey(Key('mapHomeLine-$id'));
          expect(rowFinder, findsOneWidget, reason: 'a row for $id');
          final row = tester.getRect(rowFinder);

          final parts = <String, Finder>{
            'face': find.descendant(of: rowFinder, matching: find.byType(CityFace)),
            'star': find.descendant(
              of: rowFinder,
              matching: find.byWidgetPredicate((w) => w is CityStatusIcon && w.kind == CityStatusIconKind.star),
            ),
            'to-go count': find.byKey(Key('mapHomeToGo-$id')),
            'bolt icon': find.descendant(
              of: rowFinder,
              matching: find.byWidgetPredicate((w) => w is CityStatusIcon && w.kind == CityStatusIconKind.bolt),
            ),
            'bolt count': find.byKey(Key('mapHomeBolts-$id')),
          };
          for (final entry in parts.entries) {
            expect(entry.value, findsOneWidget, reason: '$id: its ${entry.key}');
            final r = tester.getRect(entry.value);
            expect(_inside(r, row), isTrue, reason: '$id: its ${entry.key} $r is outside the row $row');
          }

          final status = find.descendant(
            of: rowFinder,
            matching: find.byWidgetPredicate(
              (w) =>
                  w is CityStatusIcon && (w.kind == CityStatusIconKind.check || w.kind == CityStatusIconKind.hourglass),
            ),
          );
          if (line.isLocked == null) {
            expect(status, findsNothing, reason: '$id: no stop open, so no check or hourglass');
          } else {
            expect(status, findsOneWidget, reason: '$id: its check or hourglass');
            final r = tester.getRect(status);
            expect(_inside(r, row), isTrue, reason: '$id: its status $r is outside the row $row');
          }
        }
      },
    );
  }
}
