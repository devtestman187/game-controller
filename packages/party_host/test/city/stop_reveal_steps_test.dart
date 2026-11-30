import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/src/city/art/city_scene.dart';
import 'package:party_host/src/city/board.dart';
import 'package:party_host/src/city/rules.dart';
import 'package:party_host/src/city/stop_cards.dart';
import 'package:party_host/src/city/stop_reveal_steps.dart';

/// Three seats in seat order, each on its own road.
const _roadOf = {'p1': 'r1', 'p2': 'r2', 'p3': 'r3'};

final _rules = CityRules.standard;

/// Three one-tile roads, one per seat: the reveal reads only the tokens and the tile counts.
final _board = Board(
  districts: [
    for (final road in _roadOf.values) District(id: road, road: [Tile('$road/t1'), Plaza('$road/plaza')]),
  ],
);

/// A board with each seat's road at the tile count of [built], keyed by road id.
CitySnapshot _snapshot(Map<String, int> built) => CitySnapshot(
  board: _board,
  rules: _rules,
  tilesBuilt: built,
  tokens: [for (final seat in _roadOf.entries) Token(playerId: seat.key, roadId: seat.value, tilePosition: 0)],
  bolts: null,
  hasRoadworks: false,
);

/// A reveal in which [seat] built [tiles] tiles (and did not save).
StopReveal _builds(String seat, int tiles) =>
    StopReveal(playerId: seat, builds: tiles, saved: tiles == 0, byDefault: false);

void main() {
  test('round-robin: each seat\'s next tile comes in seat order, one tile per step', () {
    final before = _snapshot({'r1': 0, 'r2': 0, 'r3': 0});
    final after = _snapshot({'r1': 2, 'r2': 1, 'r3': 0});
    final steps = revealSteps(
      before: before,
      after: after,
      reveal: [_builds('p1', 2), _builds('p2', 1), _builds('p3', 0)],
    );

    expect(steps.map((step) => step.playerId), ['p1', 'p2', 'p1']);
    expect(steps.map((step) => step.isLast), [false, false, true]);
    expect(steps.map((step) => step.frame.tilesBuilt['r1']), [1, 1, 2]);
    expect(steps.map((step) => step.frame.tilesBuilt['r2']), [0, 1, 1]);
  });

  test('the last step\'s frame is the board after the stop, exactly', () {
    final before = _snapshot({'r1': 0, 'r2': 0, 'r3': 0});
    final after = _snapshot({'r1': 1, 'r2': 0, 'r3': 0});
    final steps = revealSteps(before: before, after: after, reveal: [_builds('p1', 1)]);

    expect(steps, hasLength(1));
    expect(steps.single.isLast, isTrue);
    expect(identical(steps.single.frame, after), isTrue);
  });

  test('an overtake step names the rival whose lead it takes', () {
    final before = _snapshot({'r1': 2, 'r2': 2, 'r3': 0});
    final after = _snapshot({'r1': 3, 'r2': 2, 'r3': 0});
    final steps = revealSteps(before: before, after: after, reveal: [_builds('p1', 1), _builds('p2', 0)]);

    expect(steps.single.playerId, 'p1');
    expect(steps.single.passedId, 'p2');
  });

  test('a build that only ties the rival is no overtake', () {
    // p2 and p3 both stand at 1: the tile lifts p1 to 1, level with them, and passes neither.
    final before = _snapshot({'r1': 0, 'r2': 1, 'r3': 1});
    final after = _snapshot({'r1': 1, 'r2': 1, 'r3': 1});
    final steps = revealSteps(before: before, after: after, reveal: [_builds('p1', 1)]);

    expect(steps.single.passedId, isNull);
  });

  test('a tie at 0 gives no pass: the first tile of a seat that starts level passes nobody', () {
    final before = _snapshot({'r1': 0, 'r2': 0, 'r3': 0});
    final after = _snapshot({'r1': 1, 'r2': 0, 'r3': 0});
    final steps = revealSteps(before: before, after: after, reveal: [_builds('p1', 1)]);

    expect(steps.single.passedId, isNull);
  });

  test('a rival at 1 is passed by a builder going from 1 to 2', () {
    final before = _snapshot({'r1': 1, 'r2': 1, 'r3': 0});
    final after = _snapshot({'r1': 2, 'r2': 1, 'r3': 0});
    final steps = revealSteps(before: before, after: after, reveal: [_builds('p1', 1)]);

    expect(steps.single.passedId, 'p2');
  });

  test('no builds gives no steps', () {
    final before = _snapshot({'r1': 1, 'r2': 0, 'r3': 0});
    final steps = revealSteps(before: before, after: before, reveal: [_builds('p1', 0), _builds('p2', 0)]);

    expect(steps, isEmpty);
    expect(revealHoldFor(steps), revealStartMs + revealSettleMs);
  });

  test('the hold is the start, a step per tile, the extra of each overtake and the settle', () {
    // One tile that passes p2 (level at 1): 400 + 1 * 600 + 1 * 900 + 2000 = 3900 ms.
    final passing = revealSteps(
      before: _snapshot({'r1': 1, 'r2': 1, 'r3': 0}),
      after: _snapshot({'r1': 2, 'r2': 1, 'r3': 0}),
      reveal: [_builds('p1', 1)],
    );
    expect(revealHoldFor(passing), 3900);

    // One tile that passes no one (p2 and p3 at 1): 400 + 1 * 600 + 2000 = 3000 ms.
    final quiet = revealSteps(
      before: _snapshot({'r1': 0, 'r2': 1, 'r3': 1}),
      after: _snapshot({'r1': 1, 'r2': 1, 'r3': 1}),
      reveal: [_builds('p1', 1)],
    );
    expect(revealHoldFor(quiet), 3000);
  });

  test('a long reveal holds for at most the cap', () {
    // 40 tiles by p1 and no pass (p2 level at 0): 400 + 40 * 600 + 2000 = 26400 ms, cut to 20000 ms.
    final steps = revealSteps(
      before: _snapshot({'r1': 0, 'r2': 0, 'r3': 0}),
      after: _snapshot({'r1': 40, 'r2': 0, 'r3': 0}),
      reveal: [_builds('p1', 40)],
    );
    expect(steps, hasLength(40));
    expect(revealHoldFor(steps), 20000);
  });
}
