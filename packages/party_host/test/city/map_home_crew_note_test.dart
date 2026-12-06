import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/src/city/stop_cards.dart';
import 'package:party_host/src/ui/map_home_stop.dart';

// The road crew at the TV's reveal: which players went road crew, the line naming them and the note on their line. These
// are the three cases of the old seat list's road crew tests (stop_view_test), on the map home's reveal.

const _crew = StopReveal(playerId: 'p1', builds: 1, saved: false, byDefault: false, roadCrew: true);
const _crewByDefault = StopReveal(playerId: 'p0', builds: 1, saved: false, byDefault: true, roadCrew: true);
const _saver = StopReveal(playerId: 'p2', builds: 0, saved: true, byDefault: false);

MapHomeStop _stop(List<StopReveal> reveal) => MapHomeStop(
  game: 1,
  secondsLeft: 0,
  totalSeconds: 40,
  lockedIds: const {},
  seatCount: 4,
  isReveal: true,
  saverIds: revealSavers(reveal),
  roadCrew: revealRoadCrew(reveal),
);

String _name(String id) => 'Name${id.substring(1)}';

void main() {
  test('one road crew reveal gives one banner line and a Roadworks note, other lines unchanged', () {
    final stop = _stop([_crew, _saver]);
    expect(stop.crewLines(_name), ['Road crew! Name1 built a tile']);
    expect(stop.revealNotes(2), {'p1': 'Roadworks', 'p2': '+2 Bolts'});
  });

  test('a road crew reveal chosen by default keeps the by-default suffix on the Roadworks note', () {
    expect(_stop([_crewByDefault]).revealNotes(2), {'p0': 'Roadworks (by default)'});
  });

  test('two road crew reveals give one banner line per name, in the order of the reveal', () {
    const second = StopReveal(playerId: 'p4', builds: 1, saved: false, byDefault: false, roadCrew: true);
    final stop = _stop([_crew, second]);
    expect(stop.crewLines(_name), ['Road crew! Name1 built a tile', 'Road crew! Name4 built a tile']);
    expect(stop.revealNotes(2), {'p1': 'Roadworks', 'p4': 'Roadworks'});
  });

  test('no road crew reveal and no reveal at all give no banner line', () {
    expect(_stop([_saver]).crewLines(_name), isEmpty);
    expect(_stop(const []).crewLines(_name), isEmpty);
    expect(revealRoadCrew(null), isEmpty);
  });
}
