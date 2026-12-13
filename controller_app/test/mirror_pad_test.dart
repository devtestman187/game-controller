import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:controller/src/gyro.dart';
import 'package:controller/src/host/host_start_sheet.dart';
import 'package:controller/src/layout.dart';
import 'package:controller/src/layout_corner.dart';
import 'package:controller/src/sticks.dart';
import 'package:controller/src/ui/joined_view.dart';
import 'package:controller/src/ui/pad_widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/party_host.dart' as party;
import 'package:puzzle_game/puzzle_game.dart' hide phonePxPerMm;

import 'support/host_app.dart';
import 'support/joined.dart';
import 'support/mirror_boards.dart';

/// The three phone sizes the layout is tested at (m12-phone-layout §0.2): the
/// owner's iPhone, the iPhone 15 and the smallest 16:9 phone.
const iphone = Size(852, 393);
const phone15 = Size(734, 370);
const phone169 = Size(667, 375);

/// Every puzzle the library ships, by ID, in its index's order.
Map<String, Puzzle> loadPuzzles() {
  const dir = '../packages/puzzle_game/puzzles';
  final index = jsonDecode(File('$dir/index.json').readAsStringSync()) as Map<String, Object?>;
  return {
    for (final id in (index['puzzles'] as List).cast<String>())
      id: Puzzle.parse(File('$dir/$id.json').readAsStringSync()),
  };
}

/// The camera a phone plays the left side with.
const sideLeft = PuzzleCamera.side(PuzzleSide.left);

/// A race's HUD on a phone with nothing placed, as the game measures it.
({String score, List<String> short}) raceText(Puzzle puzzle) {
  final n = puzzle.pieces.length;
  return (score: 'You 0/$n · Right 0/$n', short: ['You 0/$n', 'Right 0/$n']);
}

/// The mirror [box] draws for [puzzle]'s race with [pad] over the game, or
/// null.
MirrorPlacement? mirrorWith(Puzzle puzzle, Size box, List<Rect> pad, {List<Rect> hud = const []}) {
  final layout = SplitLayout.of(puzzle, 1, target: LayoutTarget.phones);
  return PuzzleCamera.mirrorPlace(
    puzzle,
    layout,
    sideLeft,
    box,
    split: true,
    text: raceText(puzzle),
    padRects: pad,
    hudRects: hud,
  );
}

/// The mirror [box] draws for [puzzle]'s race with the app's [mode] pad on the
/// screen, or null.
MirrorPlacement? mirrorOf(Puzzle puzzle, Size box, PadMode mode) =>
    mirrorWith(puzzle, box, leftPadRects(box, mode: mode, mm: phonePxPerMm));

/// The mirror as the app really asks for it (JoinedView): the left pad as
/// [mirrorOf] has it, and the right hand's controls with the floating corner as
/// the game's [FrameView.hudRects]. [mirrorOf] models the game with no right
/// hand's controls, which is where the placement rules above are checked.
MirrorPlacement? mirrorInApp(Puzzle puzzle, Size box, PadMode mode) => mirrorWith(
  puzzle,
  box,
  leftPadRects(box, mode: mode, mm: phonePxPerMm),
  hud: rightPadRects(box, mode: mode, mm: phonePxPerMm),
);

/// [rect] of [layout]'s own world as [box] draws it, in the box's px.
Rect onScreen(SplitLayout layout, Size box, Rect rect) {
  final place = PuzzleCamera.place(layout, sideLeft, box, PuzzleSide.left);
  return Rect.fromLTWH(
    place.origin.dx + rect.left * place.scale,
    place.origin.dy + rect.top * place.scale,
    rect.width * place.scale,
    rect.height * place.scale,
  );
}

/// The left hand's controls as the app draws them in [box], in the shapes
/// [ControlShape] measures overlap with: the same geometry [leftPadRects]
/// reports, worked out here from the layouts instead, so the two check each
/// other. The pad is laid out in the whole screen, clear of the floating corner.
List<ControlShape> drawnLeft(Size box, PadMode mode) {
  List<ControlShape> arms(Rect dpad) => [
    for (final (_, arm) in dpadArms(dpad.width)) ControlShape.rect(arm.shift(dpad.topLeft)),
  ];
  switch (mode) {
    case PadMode.dpad:
      return arms(padLayoutClear(box).dpad);
    case PadMode.sticks:
      final layout = stickLayoutClear(box);
      return [ControlShape.circle(layout.leftStick), ...arms(layout.dpad)];
    case PadMode.gyro:
    case PadMode.halves:
      return [ControlShape.rect(padLayoutClear(box).leftArea)];
  }
}

void main() {
  final puzzles = loadPuzzles();

  group('the pad the app passes the game', () {
    test('is where the left hand\'s controls are drawn, per mode, in the whole screen', () {
      // D-pad mode: the D-pad's four arms, inside its square at the screen's
      // bottom left.
      final dpad = padLayoutClear(iphone).dpad;
      expect(leftPadRects(iphone, mode: PadMode.dpad, mm: phonePxPerMm), [
        for (final (_, arm) in dpadArms(dpad.width)) arm.shift(dpad.topLeft),
      ], reason: 'the drawn arms alone: the square\'s corners are empty');
      // Stick mode: the left stick's disc (its square holds it) and the D-pad's
      // arms below it; a floating stick may start anywhere in its zone.
      final sticks = stickLayoutClear(iphone);
      expect(leftPadRects(iphone, mode: PadMode.sticks, mm: phonePxPerMm), [
        sticks.leftStick,
        for (final (_, arm) in dpadArms(sticks.dpad.width)) arm.shift(sticks.dpad.topLeft),
      ]);
      expect(
        leftPadRects(iphone, mode: PadMode.sticks, mm: phonePxPerMm, sticks: const StickSettings(floating: true)).first,
        sticks.leftZone,
        reason: 'a floating stick may be anywhere in its zone',
      );
      // Gyro mode: the area the tilt view fills.
      expect(leftPadRects(iphone, mode: PadMode.gyro, mm: phonePxPerMm), [padLayoutClear(iphone).leftArea]);
      // A screen with no height has no pad to keep clear of (the bar's 52 px
      // are gone, so "too short for a body" is now no room at all).
      expect(leftPadRects(const Size(852, 0), mode: PadMode.dpad, mm: phonePxPerMm), isEmpty);
    });

    testWidgets('puts the D-pad exactly where the app says it is, clear of the corner', (tester) async {
      // A joined phone at 852 x 393: the same size the test's layout uses.
      await joined(tester);
      final dpad = tester.getRect(find.byKey(const Key('dpad')));
      final rects = leftPadRects(iphone, mode: PadMode.dpad, mm: phonePxPerMm);
      expect(rects.map((r) => r.left).reduce(min), dpad.left);
      expect(rects.map((r) => r.top).reduce(min), dpad.top);
      expect(rects.map((r) => r.right).reduce(max), dpad.right);
      expect(rects.map((r) => r.bottom).reduce(max), dpad.bottom);
      expect(
        dpad.top,
        greaterThanOrEqualTo(cornerRect(iphone).bottom),
        reason: 'the floating corner is the game\'s, not the pad\'s',
      );
    });
  });

  group('the mirror and the pad (m12-opponent-mirror rule 3, code-health N4)', () {
    test('the mirror never meets a control the app draws, in any mode or phone size', () {
      for (final box in const [iphone, phone15, phone169]) {
        for (final mode in PadMode.values) {
          final shapes = drawnLeft(box, mode);
          final pad = leftPadRects(box, mode: mode, mm: phonePxPerMm);
          for (final MapEntry(key: id, value: puzzle) in puzzles.entries) {
            final where = '$id, $mode, $box';
            final mirror = mirrorOf(puzzle, box, mode);
            if (mirror == null) continue;
            for (final rect in pad) {
              expect(rect.overlaps(mirror.rect), isFalse, reason: where);
            }
            for (final shape in shapes) {
              expect(
                shape.distanceTo(ControlShape.rect(mirror.rect)),
                greaterThan(0),
                reason: '$where: the mirror is clear of the control drawn at ${shape.bounds}',
              );
            }
          }
        }
      }
    });

    test('the corner with the D-pad, the gap with the stick, the tilt view over both', () {
      // Rule 8's one placement rule: the box's top left first, then the gap
      // under the clock between the pad and the board. The D-pad leaves the
      // corner free; the left stick's disc takes it, so the stick's mirror is
      // under the clock, which stays where the phone without a mirror draws it;
      // the tilt view fills the left area from the corner to the board, so no
      // place is clear of it (question 2 in the report).
      for (final box in const [iphone, phone15, phone169]) {
        for (final MapEntry(key: id, value: puzzle) in puzzles.entries) {
          final layout = SplitLayout.of(puzzle, 1, target: LayoutTarget.phones);
          final where = '$id at $box';
          final board = onScreen(layout, box, layout.left.board);
          final tray = onScreen(layout, box, layout.left.tray);
          final corner = mirrorOf(puzzle, box, PadMode.dpad);
          if (corner != null) {
            expect(corner.rect.left, PuzzleCamera.hudMarginPx, reason: where);
            expect(corner.rect.top, closeTo(box.height * PuzzleCamera.hudTopFraction, 1e-9), reason: where);
            // The clock area keeps today's corner picture: the short form to
            // the mirror's right (rule 5), clear of the world.
            expect(corner.hud.form, HudForm.short, reason: where);
            expect(corner.hud.rect.left, closeTo(corner.rect.right + PuzzleCamera.mirrorGapPx, 1e-9), reason: where);
          }
          final stick = mirrorOf(puzzle, box, PadMode.sticks);
          final stickInCorner =
              stick != null &&
              stick.rect.left == PuzzleCamera.hudMarginPx &&
              (stick.rect.top - box.height * PuzzleCamera.hudTopFraction).abs() < 1e-9;
          if (stickInCorner) {
            // The corner comes first (rule 8): a mirror small enough to read
            // above the stick's disc (the redrawn sun's) takes it, with the
            // clock area beside it as with the D-pad.
            final disc = leftPadRects(box, mode: PadMode.sticks, mm: phonePxPerMm).first;
            expect(stick.rect.overlaps(disc), isFalse, reason: '$where: the corner mirror is clear of the disc');
            expect(stick.hud.form, HudForm.short, reason: where);
            expect(stick.hud.rect.left, closeTo(stick.rect.right + PuzzleCamera.mirrorGapPx, 1e-9), reason: where);
          } else if (stick != null) {
            final disc = leftPadRects(box, mode: PadMode.sticks, mm: phonePxPerMm).first;
            final alone = PuzzleCamera.hudPlace(layout, sideLeft, box, raceText(puzzle));
            // Under the clock, where the box without a mirror puts it, and to
            // the right of the disc: the gap between the pad and the board.
            expect(stick.hud, alone, reason: where);
            expect(stick.rect.top, closeTo(alone.rect.bottom + PuzzleCamera.mirrorGapPx, 1e-9), reason: where);
            expect(stick.rect.left, greaterThanOrEqualTo(disc.right + PuzzleCamera.mirrorGapPx - 1e-9), reason: where);
          }
          for (final mirror in [corner, stick]) {
            if (mirror == null) continue;
            expect(mirror.rect.overlaps(board), isFalse, reason: where);
            expect(mirror.rect.overlaps(tray), isFalse, reason: where);
            expect(mirror.rect.overlaps(mirror.hud.rect), isFalse, reason: where);
            expect(mirror.rect.right, lessThanOrEqualTo(box.width + 1e-9), reason: where);
            expect(mirror.rect.bottom, lessThanOrEqualTo(box.height + 1e-9), reason: where);
          }
          expect(mirrorOf(puzzle, box, PadMode.gyro), isNull, reason: '$where: the tilt view covers both places');
        }
      }
    });

    test('which puzzles keep the mirror, phone by phone and mode by mode', () {
      // The table s11 pinned is for the first four puzzles; the ones added
      // since (s17) are held to the rules above, not to a table.
      const pinned = ['house', 'rocket', 'tree', 'boat'];
      List<String> kept(Size box, PadMode mode) => [
        for (final id in pinned)
          if (mirrorInApp(puzzles[id]!, box, mode) != null) id,
      ];
      // Asked as the app asks it (mirrorInApp): the right hand's controls and the
      // floating corner are passed too, and the owner's rule (Dec 6) is "Move it,
      // never drop it". The pinned four keep their mirror on every phone in the
      // D-pad and stick modes: under the corner where the old spots are taken,
      // so the table is the pre-topbar1 one or better (the 16:9 phone kept only
      // the house and the tree with the D-pad, and not the boat with the stick).
      expect(kept(iphone, PadMode.dpad), ['house', 'rocket', 'tree', 'boat']);
      expect(kept(phone15, PadMode.dpad), ['house', 'rocket', 'tree', 'boat']);
      expect(kept(phone169, PadMode.dpad), ['house', 'rocket', 'tree', 'boat']);
      expect(kept(iphone, PadMode.sticks), ['house', 'rocket', 'tree', 'boat']);
      expect(kept(phone15, PadMode.sticks), ['house', 'rocket', 'tree', 'boat']);
      expect(kept(phone169, PadMode.sticks), ['house', 'rocket', 'tree', 'boat']);
      // The tilt view fills the left area, corner and gap alike.
      // With no right hand's controls passed (mirrorOf), no place is clear of it.
      for (final box in const [iphone, phone15, phone169]) {
        expect(
          [
            for (final id in pinned)
              if (mirrorOf(puzzles[id]!, box, PadMode.gyro) != null) id,
          ],
          isEmpty,
          reason: 'the tilt view covers both places at $box',
        );
        // As the app asks, the strip under the floating corner is right of the tilt view: nothing is dropped.
        expect(kept(box, PadMode.gyro), pinned, reason: 'the strip under the corner is clear of the tilt view at $box');
      }
    });

    test('no puzzle loses its mirror in the app, on any phone or mode (Move it, never drop it)', () {
      for (final box in const [iphone, phone15, phone169]) {
        for (final mode in PadMode.values) {
          for (final MapEntry(key: id, value: puzzle) in puzzles.entries) {
            expect(mirrorInApp(puzzle, box, mode), isNotNull, reason: '$id, $mode, $box');
          }
        }
      }
    });

    test('the D-pad moves no mirror, and none loses one on this phone (the car and butterfly kept theirs at the 1.5 mm floor)', () {
      // The D-pad is below both places, so the mirror it leaves is the one the
      // game draws with no pad at all. A picture whose bigger pieces (Medium's
      // redone car and butterfly, B-012b) leave no readable room beside it may
      // lose the mirror instead (rule 7: absent or clear), but it never gets
      // another place: the list below is exact, so another picture that lost
      // its mirror would fail here (b013).
      const lost = <String>[]; // the 1.5 mm floor (option a) keeps the car's and the butterfly's mirror here
      final without = [
        for (final MapEntry(key: id, value: puzzle) in puzzles.entries)
          if (mirrorOf(puzzle, iphone, PadMode.dpad) == null) id,
      ];
      expect(without, lost, reason: 'the pictures the D-pad leaves no mirror for, and no others');
      for (final MapEntry(key: id, value: puzzle) in puzzles.entries) {
        final withDpad = mirrorOf(puzzle, iphone, PadMode.dpad);
        if (withDpad == null) continue;
        final padless = mirrorWith(puzzle, iphone, const []);
        if (const ['car', 'butterfly'].contains(id)) {
          // Their 2.2 mm mirror fits no place with the D-pad, so the 1.5 mm floor shrinks it (option a).
          expect(withDpad.scale, lessThanOrEqualTo(padless!.scale + 1e-9), reason: id);
          continue;
        }
        expect(withDpad, padless, reason: '$id: the mirror stays where the padless game puts it');
      }
    });

    test('over boards of every shape and piece size, on every phone and mode: absent or clear, and readable', () {
      // Rule 7: the mirror is sized from the board's shape and its pieces, so
      // every made-up board must either keep it clear of everything or have
      // none, and a board that only fits a smaller one gets the smaller one.
      // Boards from half as wide as they are tall to twice as wide, pieces from
      // comfortably big down to just under the floor (at these boards' scales
      // 10 units square is 2.5 mm at the mirror's, 8 is under 2 mm).
      var mirrors = 0;
      var smaller = 0;
      for (final box in const [iphone, phone15, phone169]) {
        for (final mode in PadMode.values) {
          final pad = leftPadRects(box, mode: mode, mm: phonePxPerMm);
          for (final aspect in const [0.5, 1.0, 1.5, 2.0]) {
            for (final side in const [24.0, 16.0, 10.0, 8.0]) {
              final puzzle = madeUpPuzzle(aspect: aspect, side: side);
              final layout = SplitLayout.of(puzzle, 1, target: LayoutTarget.phones);
              final where = 'aspect $aspect, side $side, $mode, $box';
              final mirror = mirrorWith(puzzle, box, pad);
              if (mirror == null) continue;
              mirrors++;
              final board = onScreen(layout, box, layout.left.board);
              final tray = onScreen(layout, box, layout.left.tray);
              for (final rect in [...pad, board, tray, mirror.hud.rect]) {
                expect(rect.overlaps(mirror.rect), isFalse, reason: where);
              }
              // Every piece the mirror draws, and the dot, is at the floor...
              final smallest = puzzle.pieces.map((p) => p.shape.size).reduce(min);
              expect(
                mirror.scale * smallest / phonePxPerMm,
                greaterThanOrEqualTo(mirrorFloorPieceMm - 1e-9),
                reason: where,
              );
              final dot = 2 * mirrorDotRadius(puzzle) * mirror.scale / phonePxPerMm;
              expect(dot, greaterThanOrEqualTo(mirrorFloorPieceMm - 1e-9), reason: where);
              // ...and it is no bigger than the board fraction allows.
              final maxScale =
                  PuzzleCamera.place(layout, sideLeft, box, PuzzleSide.left).scale * PuzzleCamera.mirrorFraction;
              expect(mirror.scale, lessThanOrEqualTo(maxScale + 1e-9), reason: where);
              if (mirror.scale < maxScale - 1e-9) smaller++;
            }
          }
        }
      }
      expect(mirrors, greaterThan(0));
      expect(smaller, greaterThan(0), reason: 'a board that only fits smaller gets a smaller mirror, not none');
    });
  });

  group('the host phone\'s own round', () {
    setUpAll(loadPuzzles);

    testWidgets('gets this phone\'s pad rects and density, as a joined phone does', (tester) async {
      // "Play on this phone": the round shows on this phone under its pad, so
      // the game is told where the pad is (m12-opponent-mirror rule 3).
      await pumpHostApp(tester);
      final host = await soloRound(tester);
      final view = tester.widget<MatchView>(find.byType(MatchView));
      final box = tester.getSize(find.byType(MatchView));
      // The host's screens are drawn in a frame of scale s, so the game's box
      // is in frame px: the pad's device figures are divided by s.
      final s = party.HostFrameInfo.of(tester.element(find.byType(MatchView))).scale;
      expect(view.pxPerMm, closeTo(phonePxPerMm / s, 1e-9));
      // There is no bar strip: the board's box is the whole frame, in device
      // px, and `leftPadRects` lays the pad out for it (M16 phonehost3 f1).
      final device = leftPadRects(Size(box.width * s, box.height * s), mode: PadMode.dpad, mm: phonePxPerMm);
      expect(view.padRects.length, device.length);
      for (var i = 0; i < device.length; i++) {
        expect(view.padRects[i].left, closeTo(device[i].left / s, 1e-6));
        expect(view.padRects[i].top, closeTo(device[i].top / s, 1e-6));
        expect(view.padRects[i].right, closeTo(device[i].right / s, 1e-6));
        expect(view.padRects[i].bottom, closeTo(device[i].bottom / s, 1e-6));
      }
      await tester.runAsync(host.dispose);
    });

    testWidgets('"Show on this device" draws no pad over its game, so it passes none', (tester) async {
      await pumpHostApp(tester);
      final host = await enterHostMode(tester, choice: HostChoice.onDevice);
      final pad = hostContainer(tester).read(party.hostPadProvider);
      expect(pad.rects(iphone), isEmpty);
      expect(pad.pxPerMm, phonePxPerMm);
      await tester.runAsync(host.dispose);
    });
  });
}
