/// What drives a slot: a player's phone, or a computer car that fills a seat.
enum SlotKind { phone, cpu }

/// One seat on the grid. Slot order is the list order.
class RallySlot {
  const RallySlot(this.id, this.kind);

  final String id;
  final SlotKind kind;
}

/// One car's place in the standings.
class RallyPlace {
  const RallyPlace({required this.id, required this.place, this.finishedTick});

  final String id;

  /// Unique, 1..N.
  final int place;

  /// The sim tick the car finished on; null while it has not finished.
  final int? finishedTick;
}

/// The plain facts the ranking needs about one car.
class RankInput {
  const RankInput({
    required this.id,
    required this.slot,
    required this.distance,
    required this.bolts,
    this.finishedTick,
  });

  final String id;
  final int slot;

  /// Race distance in tiles.
  final double distance;
  final int bolts;
  final int? finishedTick;
}

/// Ranks cars: finished cars first by earlier finish tick; the rest by more
/// distance. A tie goes to more bolts, then the lower slot. Places are unique.
List<RallyPlace> rankCars(List<RankInput> cars) {
  final sorted = [...cars]..sort(_compare);
  return [
    for (var i = 0; i < sorted.length; i++)
      RallyPlace(id: sorted[i].id, place: i + 1, finishedTick: sorted[i].finishedTick),
  ];
}

int _compare(RankInput a, RankInput b) {
  final fa = a.finishedTick;
  final fb = b.finishedTick;
  if (fa != null && fb == null) return -1;
  if (fa == null && fb != null) return 1;
  final byRace = fa != null ? fa.compareTo(fb!) : b.distance.compareTo(a.distance);
  if (byRace != 0) return byRace;
  final byBolts = b.bolts.compareTo(a.bolts);
  return byBolts != 0 ? byBolts : a.slot.compareTo(b.slot);
}
