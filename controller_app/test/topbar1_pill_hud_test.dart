import 'dart:convert';
import 'dart:io';

import 'package:controller/src/gyro.dart';
import 'package:controller/src/layout.dart';
import 'package:controller/src/pill_layout.dart';
import 'package:controller/src/ui/joined_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game_kit/game_kit.dart';
import 'package:party_host/party_host.dart' as party;
import 'package:puzzle_game/puzzle_game.dart' hide phonePxPerMm;

import 'support/host_app.dart';
import 'support/host_stop.dart';
import 'support/joined.dart';
import 'support/pump_app.dart';
import 'support/test_font.dart';

/// topbar1 pill slice, TB7b for the pill: the status pill over a drawn game is an obstruction like the corner buttons, so
/// a game's HUD at the top center keeps out of it, on the joined path (FrameView.hudRects) and on the host path
/// (hostPadProvider's hudRects). Written before the wiring. Next to topbar1_corner_test.dart's TB7b.

Finder _k(String key) => find.byKey(Key(key));

bool _holds(List<Rect> rects, Rect inner) =>
    rects.any((r) => r.left <= inner.left && r.right >= inner.right && r.top <= inner.top && r.bottom >= inner.bottom);

/// Every puzzle the library ships.
Map<String, Puzzle> _puzzles() {
  const dir = '../packages/puzzle_game/puzzles';
  final index = jsonDecode(File('$dir/index.json').readAsStringSync()) as Map<String, Object?>;
  return {
    for (final id in (index['puzzles'] as List).cast<String>())
      id: Puzzle.parse(File('$dir/$id.json').readAsStringSync()),
  };
}

void main() {
  setUpAll(loadHostFonts);
  setUpAll(loadPuzzles);
  setUpAll(loadIconFont);

  group('TB7b the pill: a game\'s HUD keeps out of it', () {
    testWidgets('joined phone: the pill over the drawn game is inside one of the FrameView\'s HUD rects', (
      tester,
    ) async {
      final app = await joined(tester);
      // The host names this phone player 1: the badge, and so the pill, shows over the game.
      app.client.emit(connected.copyWith(player: 1));
      await settle(tester);
      final pill = tester.getRect(_k('statusPill'));
      final hud = tester.widget<FrameView>(find.byType(FrameView)).hudRects;
      expect(_holds(hud, pill), isTrue, reason: 'pill $pill is not held by $hud');
    });

    testWidgets('host phone: the HUD rects hold the pill while it shows over the round', (tester) async {
      await pumpHostApp(tester);
      final host = await soloRound(tester);
      final pill = tester.getRect(_k('statusPill'));
      final pad = hostContainer(tester).read(party.hostPadProvider);
      final hud = pad.hudRects(const Size(852, 393));
      expect(_holds(hud, pill), isTrue, reason: 'pill $pill is not held by $hud');
      await tester.runAsync(host.dispose);
    });
  });

  group('TB7b the pill: the puzzle HUD has room beside it', () {
    final puzzles = _puzzles();
    for (final screen in const [Size(852, 393), Size(667, 375), Size(956, 440)]) {
      for (final mode in const [PadMode.dpad, PadMode.sticks]) {
        test(
          '${screen.width.toInt()}x${screen.height.toInt()} ${mode.name}: every mirror and HUD place clears the pill',
          () {
            final pill = Rect.fromLTWH((screen.width - pillBadgeOnlyPx) / 2, 4, pillBadgeOnlyPx, pillHeightPx);
            final hudRects = [...rightPadRects(screen, mode: mode, mm: phonePxPerMm), pill];
            for (final MapEntry(key: id, value: puzzle) in puzzles.entries) {
              final layout = SplitLayout.of(puzzle, 1, target: LayoutTarget.phones);
              final n = puzzle.pieces.length;
              final place = PuzzleCamera.mirrorPlace(
                puzzle,
                layout,
                const PuzzleCamera.side(PuzzleSide.left),
                screen,
                split: true,
                text: (score: 'You 0/$n · Right 0/$n', short: ['You 0/$n', 'Right 0/$n']),
                padRects: leftPadRects(screen, mode: mode, mm: phonePxPerMm),
                hudRects: hudRects,
              );
              expect(place, isNotNull, reason: '$id: no room left for the mirror');
              expect(place!.rect.overlaps(pill), isFalse, reason: '$id: the mirror ${place.rect} meets the pill');
              expect(place.hud.rect.overlaps(pill), isFalse, reason: '$id: the HUD ${place.hud.rect} meets the pill');
            }
          },
        );
      }
    }
  });
}
