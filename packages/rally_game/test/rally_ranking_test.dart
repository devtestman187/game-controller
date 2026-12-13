import 'package:flutter_test/flutter_test.dart';
import 'package:rally_game/rally_game.dart';

import 'rally_test_util.dart';

List<String> ids(List<RallyPlace> places) => [for (final p in places) p.id];

void main() {
  group('rankCars', () {
    test('finished cars come first, by finish tick', () {
      final places = rankCars(const [
        RankInput(id: 'a', slot: 0, distance: 50, bolts: 0),
        RankInput(id: 'b', slot: 1, distance: 180, bolts: 0, finishedTick: 4000),
        RankInput(id: 'c', slot: 2, distance: 180, bolts: 0, finishedTick: 3900),
      ]);
      expect(ids(places), ['c', 'b', 'a']);
      expect([for (final p in places) p.place], [1, 2, 3]);
      expect(places.first.finishedTick, 3900);
      expect(places.last.finishedTick, isNull);
    });

    test('unfinished cars rank by distance, more first', () {
      final places = rankCars(const [
        RankInput(id: 'a', slot: 0, distance: 10, bolts: 9),
        RankInput(id: 'b', slot: 1, distance: 30, bolts: 0),
        RankInput(id: 'c', slot: 2, distance: 20, bolts: 0),
      ]);
      expect(ids(places), ['b', 'c', 'a']);
    });

    test('a same-tick finish is broken by bolts, then slot order', () {
      final byBolts = rankCars(const [
        RankInput(id: 'a', slot: 0, distance: 180, bolts: 2, finishedTick: 100),
        RankInput(id: 'b', slot: 1, distance: 180, bolts: 5, finishedTick: 100),
      ]);
      expect(ids(byBolts), ['b', 'a']);
      final bySlot = rankCars(const [
        RankInput(id: 'a', slot: 3, distance: 180, bolts: 4, finishedTick: 100),
        RankInput(id: 'b', slot: 1, distance: 180, bolts: 4, finishedTick: 100),
        RankInput(id: 'c', slot: 2, distance: 180, bolts: 4, finishedTick: 100),
      ]);
      expect(ids(bySlot), ['b', 'c', 'a']);
    });

    test('equal distance: bolts, then slot order', () {
      final places = rankCars(const [
        RankInput(id: 'a', slot: 0, distance: 7, bolts: 1),
        RankInput(id: 'b', slot: 1, distance: 7, bolts: 3),
        RankInput(id: 'c', slot: 2, distance: 7, bolts: 1),
      ]);
      expect(ids(places), ['b', 'a', 'c']);
    });

    test('places are always unique 1..N, even when everything ties', () {
      final places = rankCars([
        for (var i = 0; i < 5; i++)
          RankInput(id: 'p$i', slot: i, distance: 0, bolts: 0, finishedTick: i.isEven ? 7 : null),
      ]);
      expect([for (final p in places) p.place], [1, 2, 3, 4, 5]);
      expect(ids(places).toSet().length, 5);
    });
  });

  group('sim ranking', () {
    RallySim twoCars({List<RallySlot>? slots}) => RallySim(
      track: RallyTrack.loopA,
      slots: slots ?? const [RallySlot('a', SlotKind.phone), RallySlot('b', SlotKind.phone)],
    );

    test('unfinished cars are ranked by distance', () {
      final sim = twoCars();
      place(sim.cars['a']!, sim.track, 4);
      place(sim.cars['b']!, sim.track, 9);
      sim.step(1 / 30, const {});
      expect(ids(sim.ranking()), ['b', 'a']);
      expect(sim.view.cars.map((c) => c.place).toList(), [2, 1]);
    });

    test('a CPU takes its place; the human behind it gets the next place and only humans are listed', () {
      final sim = twoCars(slots: const [RallySlot('cpu', SlotKind.cpu), RallySlot('hu', SlotKind.phone)]);
      place(sim.cars['cpu']!, sim.track, 9);
      place(sim.cars['hu']!, sim.track, 4);
      sim.step(1 / 30, const {});
      final all = sim.ranking();
      expect(ids(all), ['cpu', 'hu']);
      expect([for (final p in all) p.place], [1, 2]);
      final humans = sim.humanPlaces();
      expect(ids(humans), ['hu']);
      expect(humans.single.place, 2);
      expect(sim.view.cars.first.kind, SlotKind.cpu);
    });

    test('slot order is the list order', () {
      final sim = twoCars(slots: const [RallySlot('x', SlotKind.cpu), RallySlot('y', SlotKind.phone)]);
      expect(sim.cars.keys.toList(), ['x', 'y']);
    });
  });
}
