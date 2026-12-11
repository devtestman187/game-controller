import 'dart:async';

import 'package:connection/connection.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/party_host.dart';
import 'package:party_host/src/city/art/city_grid.dart';
import 'package:party_host/src/city/city_night.dart';
import 'package:party_host/src/city/city_snapshot.dart';
import 'package:party_host/src/city/gate_round.dart';
import 'package:party_host/src/city/stop_controller.dart';
import 'package:party_host/src/city/stubs.dart';
import 'package:party_host/src/night/city_night_provider.dart';
import 'package:party_host/src/night/city_stop_provider.dart';
import 'package:party_host/src/night/night_flow_controller.dart';
import 'package:party_host/src/night/night_flow_provider.dart';
import 'package:party_host/src/night/night_settings.dart';
import 'package:party_host/src/ui/city_face.dart';
import 'package:party_host/src/ui/city_stop_banner.dart';
import 'package:party_host/src/ui/gate_banner.dart';
import 'package:party_host/src/ui/host_map_home.dart';
import 'package:party_host/src/ui/map_home_lines.dart';

import '../support/all_looks.dart';
import '../support/night_harness.dart';

/// A night after a leaver: the players' numbers are 7, 1, 2, 4 and 5 (the first player is the host phone's own player),
/// so the number less one is not the seat of their token on the map for any of them.
const _ids = ['p1', 'p2', 'p3', 'p4', 'p5'];
const _numbers = {'p1': 7, 'p2': 1, 'p3': 2, 'p4': 4, 'p5': 5};
const _names = {'p1': 'Ann', 'p2': 'Ben', 'p3': 'Cat', 'p4': 'Dan', 'p5': 'Eve'};
const _startMs = 1000;
const _device = Size(800, 360);
final _cityRush = const NightSettings(length: NightLength.five, cityRush: true);

List<GamePlayer> _roster() => [
  for (final id in _ids) GamePlayer(id: id, number: _numbers[id]!, nickname: _names[id], local: id == 'p1'),
];

/// The seat of each player's token on the night's map, by the player's name: the seat their row and character use.
Map<String, int> _tokenSeatByName(CityNight night) => {
  for (final token in citySnapshot(night).tokens) _names[token.playerId]!: citySeatOf(token.roadId),
};

/// Every face on screen is drawn for the seat of its player's token on the map; returns how many faces each name has.
Map<String, int> _expectFacesAtTokenSeats(WidgetTester tester, Map<String, int> expected, String where) {
  final counts = <String, int>{};
  for (final face in tester.widgetList<CityFace>(find.byType(CityFace))) {
    expect(expected.containsKey(face.name), isTrue, reason: '$where: a face for an unknown name ${face.name}');
    expect(face.seat, expected[face.name], reason: '$where: ${face.name} face seat vs the token seat');
    counts[face.name] = (counts[face.name] ?? 0) + 1;
  }
  return counts;
}

MapHomeLine _row(String id, int number) => (
  standing: (playerId: id, rank: number, tilesToGo: 3, bolts: 2),
  name: 'Name $number',
  number: number,
  character: null,
  isLocked: null,
);

/// Pumps the map home rows with [tokenSeats] and returns the seat each row's face is drawn for, by player id.
Future<Map<String, int>> _rowSeats(WidgetTester tester, List<MapHomeLine> lines, Map<String, int> tokenSeats) async {
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetDevicePixelRatio);
  const frame = Size(960, 540);
  final stage = CityStage.fit(frame);
  await pumpHostLook(
    tester,
    HostLook.menu,
    screen: HostFrameInfo(
      scale: 2,
      frame: frame,
      child: SizedBox.fromSize(
        size: frame,
        child: Stack(
          children: [MapHomeLines(stage: stage, lines: lines, pixelRatio: 2, seats: tokenSeats)],
        ),
      ),
    ),
  );
  await tester.pump();
  return {
    for (final line in lines)
      line.standing.playerId: tester
          .widget<CityFace>(
            find.descendant(
              of: find.byKey(Key('mapHomeLine-${line.standing.playerId}')),
              matching: find.byType(CityFace),
            ),
          )
          .seat,
  };
}

final class _NoTimer implements Timer {
  @override
  void cancel() {}

  @override
  bool get isActive => false;

  @override
  int get tick => 0;
}

final class _Fires {
  final List<void Function()> fires = [];

  Timer schedule(Duration after, void Function() fire) {
    fires.add(fire);
    return _NoTimer();
  }
}

void main() {
  test('the numbers of the night are not the seats of the tokens (the setup is not vacuous)', () {
    final seats = _tokenSeatByName(CityNight.start(playerIds: _ids));
    // Players 4 and 5 (numbers 4 and 5) happen to sit where their number less one is; the first three do not.
    for (final id in ['p1', 'p2', 'p3']) {
      expect(seats[_names[id]], isNot(_numbers[id]! - 1), reason: '${_names[id]} number less one');
    }
  });

  testWidgets('the gate pick and the build, picker banner, pick cards, placed banner and reveal: every face is at the '
      'seat of its token, in every look', (tester) async {
    await forEachLook(tester, (look) async {
      final clock = [_startMs];
      final scheduler = _Fires();
      final server = HostServer(
        hostId: 'host-1',
        hostName: 'Test TV',
        appVersion: 'test',
        listeners: [InProcessListener()],
      );
      await tester.runAsync(server.start);
      addTearDown(() => tester.runAsync(server.dispose));
      final rounds = <ChoiceRound>[];
      await pumpHostLook(
        tester,
        look,
        size: _device,
        screen: Builder(builder: (context) => hostFrameBuilder(context, const NightScoreboardScreen())),
        overrides: [
          gamePlayersProvider.overrideWith(TestRoster.new),
          nightScheduleProvider.overrideWithValue(scheduler.schedule),
          cityStopRoundsProvider.overrideWithValue(
            StopRounds(
              nowMs: () => clock[0],
              listsChoices: (id) => true,
              roundFor: (present, setup, timing) {
                final round = ChoiceRound(
                  server: server,
                  players: present,
                  localPlayers: const {'p1'},
                  setup: setup,
                  timing: timing,
                );
                rounds.add(round);
                return round;
              },
            ),
          ),
        ],
      );
      final container = appContainer(tester);
      (container.read(gamePlayersProvider.notifier) as TestRoster).put(_roster());
      container.read(partyNightProvider.notifier).start(length: NightLength.five, awards: threeAwards);
      container.read(cityNightProvider.notifier).start(_cityRush, _ids);
      await tester.pumpAndSettle();
      final night = container.read(cityNightProvider)!;
      night.applyRound(const StubRoundPlacing());
      final flow = NightFlowController(rounds: 5);
      addTearDown(flow.dispose);
      final done = container.read(cityStopProvider.notifier).run(night.rules.gateGame, flow);
      await tester.pump();
      // A rival card's face is labelled with the rival's id; every other face with the name.
      final expected = {
        ..._tokenSeatByName(night),
        for (final entry in _tokenSeatByName(night).entries)
          _ids[_names.values.toList().indexOf(entry.key)]: entry.value,
      };

      // The pick: the picker's banner and the rival cards.
      final banner = tester.widget<GateIconBanner>(find.byKey(const Key('gateBanner')));
      expect((banner.isPlaced, banner.name, banner.seat), (false, 'Ann', expected['Ann']), reason: '$look pick banner');
      for (final id in ['p2', 'p3', 'p4', 'p5']) {
        final face = find.descendant(
          of: find.byKey(Key('railCard-$gateCardPrefix$id')),
          matching: find.byType(CityFace),
        );
        expect(face, findsOneWidget, reason: '$look pick button of ${_names[id]} has a face');
        expect(tester.widget<CityFace>(face).seat, expected[id], reason: '$look pick button ${_names[id]}');
      }
      final shownPick = _expectFacesAtTokenSeats(tester, expected, '$look pick');
      expect(shownPick['Ann'], greaterThanOrEqualTo(1), reason: '$look the picker has a face');

      // The pick ends on Cat: the banner shows the rival.
      await tester.tap(find.byKey(const Key('railCard-${gateCardPrefix}p3')));
      await tester.pump();
      await tester.tap(find.byKey(const Key('railLock')));
      await tester.pump();
      clock[0] += (gatePickDuration + const Duration(seconds: 1)).inMilliseconds;
      await tester.pump(gatePickDuration + const Duration(seconds: 1));
      await tester.pump();
      final placed = tester.widget<GateIconBanner>(find.byKey(const Key('gateBanner')));
      expect(
        (placed.isPlaced, placed.name, placed.seat),
        (true, 'Cat', expected['Cat']),
        reason: '$look placed banner',
      );
      _expectFacesAtTokenSeats(tester, expected, '$look build');

      // The reveal: its sentences and callouts draw their faces from the same seats.
      rounds.last.close();
      await tester.pump();
      for (var i = 0; i < 24; i++) {
        await tester.pump(const Duration(milliseconds: 500));
        _expectFacesAtTokenSeats(tester, expected, '$look reveal step $i');
      }
      scheduler.fires.last();
      await done;
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: '$look');
    });
  });

  testWidgets('a row for a player with no token and number 9 draws a seat inside 0 to 7, the one faceSeatOf gives', (
    tester,
  ) async {
    final seats = await _rowSeats(tester, [_row('p9', 9), _row('p1', 1)], const {});
    expect(faceSeatOf(const GamePlayer(id: 'p9', number: 9), const {}), 7, reason: 'the sentences clamp number 9 to 7');
    expect(seats['p9'], 7, reason: 'the row agrees with the sentences');
    expect(seats['p1'], 0);
    expect(seats.values.every((seat) => seat >= 0 && seat <= 7), isTrue, reason: 'no seat outside 0 to 7');
    expect(tester.takeException(), isNull);
  });

  testWidgets('a late joiner has a token seat, and their row draws it', (tester) async {
    final night = CityNight.start(playerIds: ['p1', 'p2']);
    final roadId = night.lateJoin('p3');
    final tokenSeat = citySeatOf(roadId);
    final tokenSeats = cityTokenSeats(citySnapshot(night));
    expect(tokenSeats['p3'], tokenSeat, reason: 'the snapshot holds the late joiner token');
    // Number 8 would give seat 7 by the number less one; the token sits elsewhere, so the row must follow the token.
    final seats = await _rowSeats(tester, [_row('p1', 1), _row('p2', 2), _row('p3', 8)], tokenSeats);
    expect(tokenSeat, isNot(7), reason: 'the setup is not vacuous');
    expect(seats['p3'], tokenSeat);
    expect(seats['p3'], faceSeatOf(const GamePlayer(id: 'p3', number: 8), tokenSeats));
  });

  testWidgets('the host phone home between games: the header pill and the side chips draw the token seats', (
    tester,
  ) async {
    await pumpHostLook(
      tester,
      HostLook.menu,
      size: _device,
      screen: const HostMapHome(wayOn: null),
      overrides: [gamePlayersProvider.overrideWith(TestRoster.new)],
    );
    final container = appContainer(tester);
    (container.read(gamePlayersProvider.notifier) as TestRoster).put(_roster());
    container.read(partyNightProvider.notifier).start(length: NightLength.five, awards: threeAwards);
    container.read(cityNightProvider.notifier).start(_cityRush, _ids);
    await tester.pumpAndSettle();
    final expected = _tokenSeatByName(container.read(cityNightProvider)!);

    final shown = _expectFacesAtTokenSeats(tester, expected, 'host home');
    for (final name in _names.values) {
      expect(shown[name], greaterThanOrEqualTo(1), reason: '$name has a chip');
    }
    expect(shown['Ann'], greaterThanOrEqualTo(2), reason: 'the host phone player has the pill and a chip');
    expect(tester.takeException(), isNull);
  });
}
