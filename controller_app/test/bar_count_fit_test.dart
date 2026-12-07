import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:controller/src/providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:puzzle_game/puzzle_game.dart';

import 'support/pump_app.dart';

/// The shipped puzzles, read the way the mirror proofs read them (the piece counts only).
Map<String, Puzzle> loadPuzzles() {
  const dir = '../packages/puzzle_game/puzzles';
  final index = jsonDecode(File('$dir/index.json').readAsStringSync()) as Map<String, Object?>;
  return {
    for (final id in (index['puzzles'] as List).cast<String>())
      id: Puzzle.parse(File('$dir/$id.json').readAsStringSync()),
  };
}

/// Whether a short "5/9" count of the other side's progress fits in the top strip between the player's badge
/// and the floating Pause button, keeping the 8 dp gaps (measurement only). The bar is gone (topbar1): the Pause
/// button is the corner's left button, and the badge is the only thing left on the left.
const _screens = [Size(568, 320), Size(667, 375), Size(800, 360), Size(844, 390), Size(956, 440)];
const _gapDp = 8.0;

class _ShownGame extends GameShownNotifier {
  @override
  bool build() => true;
}

double _textWidth(String text, double size) {
  final p = TextPainter(
    text: TextSpan(
      text: text,
      style: TextStyle(fontSize: size, fontWeight: FontWeight.w700),
    ),
    textDirection: TextDirection.ltr,
  )..layout();
  return p.width;
}

void main() {
  final maxPieces = loadPuzzles().values.map((p) => p.pieces.length).reduce(math.max);
  for (final screen in _screens) {
    for (final withPlayer in [false, true]) {
      testWidgets('count fit at ${screen.width.toInt()}x${screen.height.toInt()} badge $withPlayer', (tester) async {
        final app = await pumpApp(
          tester,
          paired: true,
          screen: screen,
          extra: [gameShownProvider.overrideWith(() => _ShownGame())],
        );
        app.client.emit(withPlayer ? connected.copyWith(player: 1) : connected);
        await settle(tester);
        expect(tester.takeException(), isNull);
        var leftRight = 0.0;
        final badge = find.byKey(const Key('playerBadge'));
        if (badge.evaluate().isNotEmpty) leftRight = math.max(leftRight, tester.getRect(badge).right);
        final start = tester.getRect(find.byKey(const Key('floatingPause')));
        final free = start.left - leftRight;
        final room = free - 2 * _gapDp;
        final short = _textWidth('5/9', 14);
        final wide = _textWidth('$maxPieces/$maxPieces', 14);
        stdout.writeln(
          'BAR ${screen.width.toInt()}x${screen.height.toInt()} badge=$withPlayer free=${free.toStringAsFixed(1)} '
          'room(after 2x8 gaps)=${room.toStringAsFixed(1)} "5/9"@14=${short.toStringAsFixed(1)} fits=${room >= short} '
          '"$maxPieces/$maxPieces"@14=${wide.toStringAsFixed(1)} fits=${room >= wide}',
        );
      });
    }
  }
}
