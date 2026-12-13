import 'package:flutter_test/flutter_test.dart';
import 'package:rally_game/rally_game.dart';

const double dt = 1 / 60;

// The same loop with a road so wide that no test car touches a wall.
final RallyTrack wide = RallyTrack(
  id: 'wide',
  waypoints: RallyTrack.loopA.waypoints,
  items: const [],
  corners: const [],
  rabbitProgress: 0,
  roadWidth: 100,
);

void main() {
  group('SteerBuffer', () {
    test('a lift shorter than 60 ms keeps the last steer', () {
      final b = SteerBuffer();
      expect(b.apply(Steer.right, 0.02), Steer.right);
      expect(b.apply(Steer.none, 0.02), Steer.right); // 20 ms released
      expect(b.apply(Steer.none, 0.02), Steer.right); // 40 ms released
    });

    test('a release of 80 ms ends the steer', () {
      final b = SteerBuffer();
      b.apply(Steer.left, 0.02);
      expect(b.apply(Steer.none, 0.02), Steer.left); // 20 ms
      expect(b.apply(Steer.none, 0.02), Steer.left); // 40 ms
      expect(b.apply(Steer.none, 0.02), Steer.none); // 80 ms: over the hold
      expect(b.apply(Steer.none, 0.02), Steer.none);
    });

    test('a direct left to right is not buffered', () {
      final b = SteerBuffer();
      b.apply(Steer.left, dt);
      expect(b.apply(Steer.right, dt), Steer.right);
    });

    test('a direct right to left is not buffered', () {
      final b = SteerBuffer();
      b.apply(Steer.right, dt);
      expect(b.apply(Steer.left, dt), Steer.left);
    });

    test('pressing the other side during the hold applies at once', () {
      final b = SteerBuffer();
      b.apply(Steer.right, 0.02);
      b.apply(Steer.none, 0.02);
      expect(b.apply(Steer.left, 0.02), Steer.left);
    });

    test('no steer is held when there was no steer before', () {
      final b = SteerBuffer();
      expect(b.apply(Steer.none, dt), Steer.none);
    });
  });

  group('through the car', () {
    // Drives [c] with the buffered steer until the drift reaches [tier].
    void driftTo(RallyCar c, SteerBuffer b, int tier) {
      var guard = 0;
      while (c.driftTier < tier && guard++ < 600) {
        c.step(dt, b.apply(Steer.right, dt), wide);
      }
      expect(c.driftTier, tier);
    }

    test('a short lift keeps a drift alive', () {
      final c = RallyCar(id: 'p', x: 5.5, y: 2.5, heading: 0);
      final b = SteerBuffer();
      driftTo(c, b, 1);
      for (var i = 0; i < 2; i++) {
        c.step(dt, b.apply(Steer.none, dt), wide); // about 33 ms of lift
      }
      expect(c.drifting, isTrue);
      c.step(dt, b.apply(Steer.right, dt), wide);
      expect(c.drifting, isTrue);
    });

    test('a release longer than 60 ms ends the drift', () {
      final c = RallyCar(id: 'p', x: 5.5, y: 2.5, heading: 0);
      final b = SteerBuffer();
      driftTo(c, b, 1);
      for (var i = 0; i < 6; i++) {
        c.step(dt, b.apply(Steer.none, dt), wide); // 100 ms of lift
      }
      expect(c.drifting, isFalse);
    });

    test('the release boost fires at most 60 ms (plus one step) after the release', () {
      final c = RallyCar(id: 'p', x: 5.5, y: 2.5, heading: 0);
      final b = SteerBuffer();
      driftTo(c, b, 1);
      // The first step that reads no steer is step 0 of the release.
      var fired = -1;
      for (var k = 0; k < 20 && fired < 0; k++) {
        final ev = c.step(dt, b.apply(Steer.none, dt), wide);
        if (ev.contains(RallyCarEvent.releaseBoost)) fired = k;
      }
      expect(fired, greaterThanOrEqualTo(0));
      // Time from the first released read to the end of the step that fires.
      final lateSeconds = (fired + 1) * dt;
      expect(lateSeconds, lessThanOrEqualTo(0.06 + dt + 1e-9));
    });
  });
}
