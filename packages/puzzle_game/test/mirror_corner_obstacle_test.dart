import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:puzzle_game/puzzle_game.dart';

import 'support/mirror_helpers.dart';

/// One phone screen with the rects the controller passes the game as it lays them out (topbar1): the left pad's
/// [pad], and the right hand's [hud], which ends with the floating corner (Pause and the dots, 106 by 50, top 4,
/// right 8). The numbers are `leftPadRects` and `rightPadRects` at 160 dpi.
typedef Screen = ({String name, Size box, List<Rect> pad, List<Rect> hud});

const corner956 = Rect.fromLTRB(842, 4, 948, 54);
const corner667 = Rect.fromLTRB(553, 4, 659, 54);

final screens = <Screen>[
  (
    name: '956x440 sticks',
    box: const Size(956, 440),
    pad: const [
      Rect.fromLTRB(16, 118.6, 200.1, 302.7),
      Rect.fromLTRB(290, 310.7, 332.6, 373.4),
      Rect.fromLTRB(290, 373.4, 332.6, 436),
      Rect.fromLTRB(248.7, 352.1, 311.3, 394.7),
      Rect.fromLTRB(311.3, 352.1, 374, 394.7),
    ],
    hud: const [Rect.fromLTRB(706.5, 118.6, 940, 352.1), Rect.fromLTRB(582, 288.7, 729.3, 436), corner956],
  ),
  (
    name: '956x440 dpad',
    box: const Size(956, 440),
    pad: const [
      Rect.fromLTRB(138.9, 82.6, 255, 253.3),
      Rect.fromLTRB(138.9, 253.3, 255, 424),
      Rect.fromLTRB(26.3, 195.3, 197, 311.4),
      Rect.fromLTRB(197, 195.3, 367.7, 311.4),
    ],
    hud: const [Rect.fromLTRB(588.3, 82.6, 929.7, 424), corner956],
  ),
  (
    name: '667x375 sticks',
    box: const Size(667, 375),
    pad: const [
      Rect.fromLTRB(16, 56, 167.3, 207.3),
      Rect.fromLTRB(182.9, 246.7, 225.2, 308.9),
      Rect.fromLTRB(182.9, 308.9, 225.2, 371),
      Rect.fromLTRB(141.9, 287.7, 204, 330),
      Rect.fromLTRB(204, 287.7, 266.2, 330),
    ],
    hud: const [Rect.fromLTRB(496.1, 56, 651, 210.9), Rect.fromLTRB(400.8, 250, 521.9, 371), corner667],
  ),
  (
    name: '667x375 dpad',
    box: const Size(667, 375),
    pad: const [
      Rect.fromLTRB(98.7, 75.1, 175.8, 188.3),
      Rect.fromLTRB(98.7, 188.3, 175.8, 301.6),
      Rect.fromLTRB(24, 149.8, 137.3, 226.8),
      Rect.fromLTRB(137.3, 149.8, 250.5, 226.8),
    ],
    hud: const [Rect.fromLTRB(416.5, 75.1, 643, 301.6), corner667],
  ),
];

/// The shipped puzzles, in their index's order.
Map<String, Puzzle> shipped() {
  final index = jsonDecode(File('puzzles/index.json').readAsStringSync()) as Map<String, Object?>;
  return {for (final id in (index['puzzles'] as List).cast<String>()) id: load(id)};
}

void main() {
  final puzzles = shipped();

  group('the mirror keeps out of the floating corner (topbar1)', () {
    for (final screen in screens) {
      test('${screen.name}: a placed mirror has ${PuzzleCamera.mirrorGapPx} px of air from the corner', () {
        final corner = screen.hud.last;
        for (final MapEntry(key: id, value: puzzle) in puzzles.entries) {
          final layout = SplitLayout.of(puzzle, 1, target: LayoutTarget.phones);
          final mirror = PuzzleCamera.mirrorPlace(
            puzzle,
            layout,
            sideLeft,
            screen.box,
            split: true,
            text: raceText(puzzle),
            padRects: screen.pad,
            hudRects: screen.hud,
          );
          if (mirror == null) continue;
          expect(
            mirror.rect.overlaps(corner.inflate(PuzzleCamera.mirrorGapPx)),
            isFalse,
            reason: '$id: mirror ${mirror.rect} meets the corner $corner',
          );
        }
      });
    }
  });
}
