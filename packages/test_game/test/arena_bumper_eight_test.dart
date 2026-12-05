import 'package:flutter_test/flutter_test.dart';
import 'package:test_game/test_game.dart';

import 'support/bumper.dart';
import 'support/maps.dart';

/// Bumper Round at 5 to 8 players (seating58): the map gives 4 start spots and the field hands them out by
/// `slot % starts.length`, so players 5-8 share the spots of players 1-4. These tests pin that sharing and that a full
/// 8-marble round runs to its end.
void main() {
  const ids = ['a', 'b', 'c', 'd', 'e', 'f', 'g', 'h'];

  group('Bumper Round with 8 players', () {
    test('players 5-8 start on the spots of players 1-4', () {
      final g = bumper(ids: ids);

      for (var n = 0; n < 8; n++) {
        final spot = g.pixelOf(fourStarts[n % fourStarts.length]);
        expect(g.player(ids[n])!.position, spot, reason: 'player ${n + 1} starts on spot ${n % 4 + 1}');
      }
      expect(g.player('e')!.position, g.player('a')!.position);
      expect(g.player('h')!.position, g.player('d')!.position);
    });

    test('all 8 marbles play the round to its end, with finite positions', () {
      final g = bumper(ids: ids);

      run(g, 60.1, right);

      expect(g.phase, ArenaPhase.over, reason: 'the clock ends the round');
      expect(g.players, hasLength(8));
      for (final p in g.players) {
        expect(p.position.dx.isFinite && p.position.dy.isFinite, isTrue, reason: '${p.id} has a real position');
      }
      expect(g.roundResult!.lines.keys, unorderedEquals(ids), reason: 'every player has a result line');
    });

    test('eight marbles and three coins still fit the snapshot frame', () {
      final g = bumper(ids: ids);
      step(g, 1 / 60);

      expect(g.snapshot().encode().length, lessThan(arenaSnapshotBudgetBytes));
    });
  });
}
