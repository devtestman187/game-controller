import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/party_host.dart';
import 'package:party_host/src/city/stop_reveal_steps.dart';
import 'package:party_host/src/night/city_stop_provider.dart';
import 'package:party_host/src/ui/city_face.dart';

import 'city_rig.dart';
import 'maphome_tv_support.dart';
import 'systest_support.dart';

// The road crew's line on the TV's reveal (M17b-batches Roadworks: "Road crew! X built a tile"), ported from the old seat
// list's road crew cases. Key: mapHomeRoadCrew, one pill per player who went road crew.
const mapHomeRoadCrew = 'mapHomeRoadCrew';

/// Plays game 1 at [players] players, the last two seats tied for last place (both are offered Roadworks), and returns
/// with the reveal running. The last [crew] seats pick Roadworks, the others save.
Future<CityRig> _openAtReveal(WidgetTester tester, int players, {required int crew}) async {
  final rig = await openTv(tester, players);
  final seats = rig.seats;
  await rig.play(rig.solo({for (final (i, id) in seats.indexed) id: i < players - 2 ? 9 - i : 1}));
  final crewIds = seats.sublist(players - crew);
  final stopRound = rig.container.read(cityStopProvider)!.controller.round!;
  for (final id in seats) {
    await rig.pickCard(id, 1, crewIds.contains(id) ? stopRoadworksId : stopSaveId);
  }
  await rig.t.until(() => stopRound.lockedIds.length == seats.length);
  stopRound.close();
  await rig.t.until(() => rig.container.read(cityStopProvider)?.reveal != null);
  await tester.pump(const Duration(milliseconds: revealStartMs + 100));
  return rig;
}

/// The player's name, from the semantics label of the face on their line (the line draws no name text).
String _name(WidgetTester tester, String id) =>
    tester.widget<CityFace>(find.descendant(of: key('mapHomeLine-$id'), matching: find.byType(CityFace))).name;

/// The words of the crew line [of] with its faces left out, and the names of those faces.
String _crewWords(WidgetTester tester, Finder of) => tester
    .widget<Text>(find.descendant(of: of, matching: find.byType(Text)))
    .textSpan!
    .toPlainText(includePlaceholders: false);

List<String> _crewFaces(WidgetTester tester, Finder of) => [
  for (final f in tester.widgetList<CityFace>(find.descendant(of: of, matching: find.byType(CityFace)))) f.name,
];

void main() {
  for (final players in [4, 8]) {
    systestWidgets('MH15: one road crew player gives one "Road crew! X built a tile" line, at $players players', (
      tester,
    ) async {
      final rig = await _openAtReveal(tester, players, crew: 1);
      final who = rig.seats.last;
      expect(key(mapHomeRoadCrew), findsOneWidget, reason: 'one line for one player');
      expect(_crewWords(tester, key(mapHomeRoadCrew)), 'Road crew!  built a tile');
      expect(_crewFaces(tester, key(mapHomeRoadCrew)), [_name(tester, who)], reason: 'the name is a face');

      // The line keeps clear of the road, the rank or corner lines and the countdown.
      expectNoTileUnder(tester, {'the road crew line': key(mapHomeRoadCrew)});
      final line = tester.getRect(key(mapHomeRoadCrew));
      expect(line.overlaps(tester.getRect(key('stopTimer'))), isFalse, reason: 'not under the countdown');
      for (final element in anyMapHomeLine.evaluate()) {
        final rect = tester.getRect(find.byElementPredicate((e) => e == element));
        expect(line.overlaps(rect), isFalse, reason: 'the line $line meets a rank or corner line $rect');
      }

      // Once the tiles are down the crew's own line says Roadworks, the savers' lines their Bolts, as the old rows did.
      await tester.pump(const Duration(seconds: 5));
      expect(find.descendant(of: key('mapHomeNote-$who'), matching: find.text('Road crew')), findsOneWidget);
      expect(
        find.descendant(of: key('mapHomeNote-${rig.seats.first}'), matching: find.text('+2 Bolts')),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }

  systestWidgets('MH15: two road crew players give one line each, under each other and clear of the gate line', (
    tester,
  ) async {
    final rig = await _openAtReveal(tester, 4, crew: 2);
    expect(key(mapHomeRoadCrew), findsNWidgets(2));
    // The rig's phones all carry the same default name, so the two lines read alike.
    final name = _name(tester, rig.seats.last);
    for (final pill in key(mapHomeRoadCrew).evaluate()) {
      final one = find.byElementPredicate((x) => x == pill);
      expect(_crewWords(tester, one), 'Road crew!  built a tile');
      expect(_crewFaces(tester, one), [name]);
    }
    final lines = [
      for (final e in key(mapHomeRoadCrew).evaluate()) tester.getRect(find.byElementPredicate((x) => x == e)),
    ];
    expect(lines.first.overlaps(lines.last), isFalse, reason: 'the two lines do not overlap');
    expectNoTileUnder(tester, {'the road crew lines': key(mapHomeRoadCrew)});
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  systestWidgets('MH15: no road crew player, no line', (tester) async {
    await _openAtReveal(tester, 4, crew: 0);
    expect(key(mapHomeRoadCrew), findsNothing);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
