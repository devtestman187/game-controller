import 'package:flutter_test/flutter_test.dart';
import 'package:rally_game/rally_game.dart';

RallySim makeSim(int round) => RallySim(track: RallyTrack.loopA, playerIds: const ['a', 'b'], round: round);

void main() {
  test('the stable hash matches the published FNV-1a 32-bit test vectors', () {
    expect(rallyHash('a'), 3826002220);
    expect(rallyHash('foobar'), 3214735720);
  });

  test('seed is pinned for a fixed track id and round', () {
    expect(makeSim(1).seed, 3727621506);
    expect(makeSim(2).seed, 3710843887);
  });

  test('same track and round give the same seed and the same random stream', () {
    final a = makeSim(3);
    final b = makeSim(3);
    expect(a.seed, b.seed);
    expect([for (var i = 0; i < 5; i++) a.rng.nextInt(1000000)], [for (var i = 0; i < 5; i++) b.rng.nextInt(1000000)]);
  });

  test('a different round gives a different seed', () {
    expect(makeSim(1).seed, isNot(makeSim(2).seed));
  });

  test('same seed and same scripted inputs give identical views over 600 steps', () {
    List<RallyView> record() {
      final sim = makeSim(4);
      final views = <RallyView>[];
      for (var i = 0; i < 600; i++) {
        final s = (i ~/ 40).isEven
            ? Steer.right
            : (i ~/ 40) % 3 == 1
            ? Steer.left
            : Steer.none;
        sim.step(1 / 60, {'a': s, 'b': i % 120 < 60 ? Steer.left : Steer.none});
        views.add(sim.view);
      }
      return views;
    }

    final one = record();
    final two = record();
    for (var i = 0; i < one.length; i++) {
      expect(one[i], two[i], reason: 'step $i');
    }
    // The run actually moved things.
    expect(one.last.cars[0].x, isNot(one.first.cars[0].x));
  });
}
