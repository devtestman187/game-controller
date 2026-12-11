import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/src/city/art/city_grid.dart';
import 'package:party_host/src/text/shop_text.dart';
import 'package:party_host/src/ui/city_face.dart';
import 'package:party_host/src/ui/host_frame.dart';
import 'package:party_host/src/ui/map_home_lines.dart';

import '../support/all_looks.dart';
import '../support/readability_scenes.dart';
import '../support/toy_fonts.dart';
import '../systest/systest_support.dart' show systestWidgets;

// Owner, Dec 11: on the phone host's map home no row note shows ("+2 Bolts", "Road crew", "Road crew (no pick)"), and
// every phone row is 56 logical px high. The TV and the tablet keep their notes.

/// The phone's face and status icon floors in logical px (docs/kid-readability.md: face 28, status icon 18).
const _faceFloor = 28.0;
const _iconFloor = 18.0;

/// A phone row's height in logical px (the spec's row without a note).
const _rowLp = 56.0;

const _saverNote = '+2 Bolts';
const _crewDefaultNote = ShopText.roadworks + ShopText.byDefault;
const _crewPickedNote = ShopText.roadworks;

/// A seat with no stop open (isLocked null), the case in which a note used to show.
MapHomeLine _openLine(int number) => (
  standing: (playerId: 'p$number', rank: number, tilesToGo: 5, bolts: 10 + number),
  name: 'Name $number',
  number: number,
  character: null,
  isLocked: null,
);

/// The notes the stage passes once the tiles are down: seat 1 saved, seat 2 had the road crew by default, seat 3 picked
/// the road crew.
Map<String, String> _notes() => {'p1': _saverNote, 'p2': _crewDefaultNote, 'p3': _crewPickedNote};

Finder _icon(Finder row, CityStatusIconKind kind) =>
    find.descendant(of: row, matching: find.byWidgetPredicate((w) => w is CityStatusIcon && w.kind == kind));

Future<void> _pump(WidgetTester tester, HostLook look, Size size, List<MapHomeLine> lines) async {
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetDevicePixelRatio);
  await pumpHostLook(
    tester,
    look,
    screen: HostFrameInfo(
      scale: 1,
      frame: size,
      child: SizedBox.fromSize(
        size: size,
        child: Stack(
          children: [MapHomeLines(stage: CityStage.fit(size), lines: lines, pixelRatio: 1, notes: _notes())],
        ),
      ),
    ),
  );
  await tester.pump();
  expect(tester.takeException(), isNull, reason: 'no overflow');
}

void main() {
  setUpAll(loadLookFonts);
  setUpAll(loadMaterialIcons);

  for (final look in HostLook.values) {
    for (final size in const [Size(800, 360), Size(640, 360)]) {
      for (final players in const [4, 8]) {
        final tag = '${size.width.toInt()}x${size.height.toInt()}, $players players, $look';
        testWidgets('on the phone, $tag: no row note shows, every row is 56 lp, face 28 and icons 18', (tester) async {
          final lines = [for (var n = 1; n <= players; n++) _openLine(n)];
          await _pump(tester, look, size, lines);

          expect(find.byWidgetPredicate((w) => w.key.toString().contains('mapHomeNote-')), findsNothing);
          for (final note in [_saverNote, _crewDefaultNote, _crewPickedNote]) {
            expect(find.text(note), findsNothing, reason: 'the note "$note" is not drawn on the phone');
          }
          final heights = <String>[];
          for (final line in lines) {
            final id = line.standing.playerId;
            final row = find.byKey(Key('mapHomeLine-$id'));
            final rect = tester.getRect(row);
            heights.add('$id=${rect.height.toStringAsFixed(1)}');
            expect(rect.height, closeTo(_rowLp, 0.5), reason: '$id row $rect is not 56 lp; rows ${heights.join(' ')}');
            final face = tester.getRect(find.descendant(of: row, matching: find.byType(CityFace)));
            expect(face.height, greaterThanOrEqualTo(_faceFloor), reason: '$id face $face');
            for (final kind in [CityStatusIconKind.star, CityStatusIconKind.bolt]) {
              final icon = _icon(row, kind);
              expect(icon, findsOneWidget, reason: '$id $kind');
              expect(
                tester.getRect(icon).shortestSide,
                greaterThanOrEqualTo(_iconFloor),
                reason: '$id $kind ${tester.getRect(icon)}',
              );
            }
          }
        });
      }
    }
  }

  testWidgets('on the tablet the notes still show', (tester) async {
    const size = Size(1280, 720);
    final lines = [for (var n = 1; n <= 4; n++) _openLine(n)];
    await _pump(tester, HostLook.menu, size, lines);
    expect(find.text(_saverNote), findsOneWidget);
    expect(find.text(_crewDefaultNote), findsOneWidget);
    expect(find.text(_crewPickedNote), findsOneWidget);
    expect(find.byKey(const Key('mapHomeNote-p1')), findsOneWidget);
  });

  // The reveal lays its gate line under (four players or fewer) or between (five or more) the rows. It must stand on the
  // rows the lines draw: a row taller than the reveal thinks would reach under the gate line.
  for (final (scene, players) in [('reveal-gate-opened-4', 4), ('reveal-gate-closed-8', 8)]) {
    systestWidgets('on the phone the reveal lays its gate line on the rows the lines draw, $players players', (
      tester,
    ) async {
      const device = Size(844, 390);
      final finish = await mountReadabilityScene(scene, tester, device);
      await tester.pump();
      final rows = [for (var n = 1; n <= players; n++) tester.getRect(find.byKey(Key('mapHomeLine-p$n')))];
      final unit = rows.first.width / 570;
      final gate = tester.getRect(find.byKey(const Key('mapHomeGateLine')));
      final rowsText = rows.map((r) => r.toString()).join(' ');
      expect(rows.first.height, closeTo(_rowLp, 0.5), reason: 'row is 56 lp; rows $rowsText');
      final screenMid = (rows.first.top + rows.last.bottom) / 2;
      if (players <= 4) {
        final lowest = rows.map((r) => r.bottom).reduce((a, b) => a > b ? a : b);
        expect(gate.top, closeTo(lowest + 24 * unit, 0.5), reason: 'gate $gate under the rows $rowsText');
      } else {
        final bottomTop = rows.where((r) => r.top > screenMid).map((r) => r.top).reduce((a, b) => a < b ? a : b);
        expect(gate.top, closeTo(bottomTop + 10 * unit, 1), reason: 'gate $gate under the band; rows $rowsText');
      }
      await finish();
      tester.takeException();
    });
  }
}
