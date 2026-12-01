import 'dart:async';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:connection/connection.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/party_host.dart';
import 'package:party_host/src/city/city_night.dart';
import 'package:party_host/src/city/gate_round.dart';
import 'package:party_host/src/city/stop_cards.dart';
import 'package:party_host/src/city/stop_controller.dart';
import 'package:party_host/src/city/stubs.dart';
import 'package:party_host/src/night/city_night_provider.dart';
import 'package:party_host/src/night/city_stop_provider.dart';
import 'package:party_host/src/night/night_flow_controller.dart';
import 'package:party_host/src/night/night_flow_provider.dart';
import 'package:party_host/src/night/night_settings.dart';

import '../support/all_looks.dart';
import '../support/night_harness.dart';
import '../support/toy_fonts.dart';

/// The environment variables that name the folder the PNGs go to and the side (before or after) in their file names,
/// and the values used without them.
const _renderDirVariable = 'RS1A_RENDER_DIR';
const _sideVariable = 'RS1A_SIDE';
const _defaultRenderDir = 'E:/AI/m17-scoping/remoteshop1a-renders';
const _defaultSide = 'after';

/// The fake clock's start, in ms.
const _startMs = 1000;
const _nightRounds = 5;
const _seatCounts = [4, 8];

/// How far past the pick's end the fake time goes, so its end timer has fired.
const _pastEnd = Duration(seconds: 1);

/// Tiles from the start the leader's token is moved to, and the tile every token shares in the tie scenes.
const _leaderTile = 3;
const _sharedTile = 2;

final _cityRush = const NightSettings(length: NightLength.five, cityRush: true);

/// One screen: its size name for the file (the logical size the host draws) and the device size that gives it.
typedef _Frame = ({String name, Size device});

const _frames = <_Frame>[
  (name: '960x540', device: Size(1920, 1080)),
  (name: '960x600', device: Size(1280, 800)),
  (name: '640x360', device: Size(640, 360)),
  (name: '1200x540', device: Size(800, 360)),
];

final _boundaryKey = GlobalKey();

/// The folder the files are written to, made when missing, or null when it cannot be made.
Directory? _renderDir() {
  final directory = Directory(Platform.environment[_renderDirVariable] ?? _defaultRenderDir);
  try {
    directory.createSync(recursive: true);
    return directory;
  } on FileSystemException {
    // The folder is a convenience for the owner; without it the test still renders and checks.
    return null;
  }
}

/// The PNG of the mounted screen at pixel ratio 1.
Future<Uint8List> _png(WidgetTester tester) async {
  final boundary = tester.renderObject<RenderRepaintBoundary>(find.byKey(_boundaryKey));
  final bytes = await tester.runAsync(() async {
    final image = await boundary.toImage();
    return (await image.toByteData(format: ui.ImageByteFormat.png))!.buffer.asUint8List();
  });
  return bytes!;
}

/// Writes the mounted screen to `<scene>-<frame>-<seats>seats-<side>.png` and checks the file is there and nothing
/// threw; the texts on the screen are not asserted, so the same run serves the base and the changed code.
Future<void> _save(WidgetTester tester, Directory? directory, String scene, _Frame frame, int seatCount) async {
  await tester.pump();
  final side = Platform.environment[_sideVariable] ?? _defaultSide;
  final png = await _png(tester);
  final file = directory == null ? null : File('${directory.path}/$scene-${frame.name}-${seatCount}seats-$side.png');
  await tester.runAsync(() async {
    if (file != null) await file.writeAsBytes(png);
  });
  expect(file == null || file.existsSync(), isTrue, reason: '$scene ${frame.name} $seatCount seats written');
  expect(tester.takeException(), isNull, reason: '$scene ${frame.name} $seatCount seats');
}

/// A scheduler the test fires by hand, so no test waits in real time.
final class _Scheduler {
  final List<void Function()> fires = [];

  Timer schedule(Duration after, void Function() fire) {
    fires.add(fire);
    return _NoTimer();
  }
}

final class _NoTimer implements Timer {
  @override
  void cancel() {}

  @override
  bool get isActive => false;

  @override
  int get tick => 0;
}

final class _Clock {
  int ms = _startMs;
}

/// The roster of [seatCount] players: Mia (p1), Sam (p2, on the host phone when [localId] is p2) and rivals.
List<GamePlayer> _roster(int seatCount, String localId) => [
  GamePlayer(id: 'p1', number: 1, nickname: 'Mia', local: localId == 'p1'),
  GamePlayer(id: 'p2', number: 2, nickname: 'Sam', local: localId == 'p2'),
  for (var i = 3; i <= seatCount; i++) nightPlayer('p$i', i, i == 3 ? 'Kim' : 'Rival$i'),
];

/// Mounts the night's scoreboard on [device] in the TV look, in the host frame inside the PNG's boundary.
Future<void> _pump(WidgetTester tester, Size device, List<Override> overrides) => pumpHostLook(
  tester,
  HostLook.tv,
  size: device,
  screen: Builder(
    builder: (context) =>
        RepaintBoundary(key: _boundaryKey, child: hostFrameBuilder(context, const NightScoreboardScreen())),
  ),
  overrides: overrides,
);

/// How the final standings are set up: where the tokens stand and who holds the Bolts.
typedef _Standing = void Function(CityNight night, List<String> seats);

/// One player ahead on the road, the rest behind.
void _byDistance(CityNight night, List<String> seats) {
  night.moveToken(seats[0], _leaderTile);
  night.moveToken(seats[1], _sharedTile);
}

/// Everyone level on the road, the first player holding the only Bolts.
void _byBolts(CityNight night, List<String> seats) {
  for (final id in seats) {
    night.moveToken(id, _sharedTile);
  }
  night.saveBolts(seats[0]);
}

/// Everyone level on the road and in Bolts.
void _shared(CityNight night, List<String> seats) {
  for (final id in seats) {
    night.moveToken(id, _sharedTile);
  }
}

/// Mounts the final City Rush scoreboard with [seatCount] seats, the night played out and [standing] applied.
Future<void> _mountFinal(WidgetTester tester, Size device, int seatCount, _Standing standing) async {
  await _pump(tester, device, [gamePlayersProvider.overrideWith(TestRoster.new)]);
  final container = appContainer(tester);
  final seats = [for (var i = 1; i <= seatCount; i++) 'p$i'];
  (container.read(gamePlayersProvider.notifier) as TestRoster).put(_roster(seatCount, 'p1'));
  final party = container.read(partyNightProvider.notifier)..start(length: NightLength.five, awards: threeAwards);
  container.read(cityNightProvider.notifier).start(_cityRush, seats);
  for (var round = 0; round < _nightRounds; round++) {
    party.recordRound(roundResult(points: {for (final id in seats) id: 1}));
  }
  final night = container.read(cityNightProvider)!;
  for (final id in seats) {
    night.spend(id, night.bolts(id));
  }
  standing(night, seats);
  container.read(cityNightProvider.notifier).commitStop(_nightRounds);
  await tester.pumpAndSettle();
}

/// A mounted gate stop on the host screen as [p2] (Sam, a non-winner on the host phone) sees it; [p1] (Mia) won.
final class _Rig {
  _Rig(this.night, this.rounds, this.scheduler, this.clock, this.done);

  final CityNight night;
  final List<ChoiceRound> rounds;
  final _Scheduler scheduler;
  final _Clock clock;
  final Future<void> done;

  /// Closes the build round so the stop shows its reveal, which waits for [finish].
  Future<void> showReveal(WidgetTester tester) async {
    rounds.last.close();
    await tester.pump();
    await tester.pump();
  }

  /// Fires the reveal's wait and settles, so no timer or future is left over.
  Future<void> finish(WidgetTester tester) async {
    scheduler.fires.last();
    await done;
    await tester.pumpAndSettle();
  }
}

Future<_Rig> _mountStop(WidgetTester tester, Size device, int seatCount) async {
  final scheduler = _Scheduler();
  final clock = _Clock();
  final server = HostServer(
    hostId: 'host-1',
    hostName: 'Test TV',
    appVersion: 'test',
    listeners: [InProcessListener()],
  );
  await tester.runAsync(server.start);
  addTearDown(() => tester.runAsync(server.dispose));
  final rounds = <ChoiceRound>[];
  await _pump(tester, device, [
    gamePlayersProvider.overrideWith(TestRoster.new),
    nightScheduleProvider.overrideWithValue(scheduler.schedule),
    cityStopRoundsProvider.overrideWithValue(
      StopRounds(
        nowMs: () => clock.ms,
        listsChoices: (id) => true,
        roundFor: (present, setup, timing) {
          final round = ChoiceRound(
            server: server,
            players: present,
            localPlayers: {'p2'},
            setup: setup,
            timing: timing,
          );
          rounds.add(round);
          return round;
        },
      ),
    ),
  ]);
  final container = appContainer(tester);
  (container.read(gamePlayersProvider.notifier) as TestRoster).put(_roster(seatCount, 'p2'));
  container.read(partyNightProvider.notifier).start(length: NightLength.five, awards: threeAwards);
  container.read(cityNightProvider.notifier).start(_cityRush, [for (var i = 1; i <= seatCount; i++) 'p$i']);
  await tester.pumpAndSettle();
  final night = container.read(cityNightProvider)!;
  night.applyRound(const StubRoundPlacing());
  final flow = NightFlowController(rounds: _nightRounds);
  addTearDown(flow.dispose);
  final done = container.read(cityStopProvider.notifier).run(night.rules.gateGame, flow);
  await tester.pump();
  return _Rig(night, rounds, scheduler, clock, done);
}

Future<void> _passPick(WidgetTester tester, _Rig rig) async {
  rig.clock.ms += (gatePickDuration + _pastEnd).inMilliseconds;
  await tester.pump(gatePickDuration + _pastEnd);
  await tester.pump();
}

/// The winner Mia puts the gate on Kim (p3); with [isOpened] Kim then picks the Build that pays it.
Future<void> _placeGate(WidgetTester tester, _Rig rig, {required bool isOpened}) async {
  rig.rounds.first.pick('p1', pickId: '${gateCardPrefix}p3', locked: true);
  await _passPick(tester, rig);
  if (isOpened) {
    while (rig.night.bolts('p3') < rig.night.rules.tileCost) {
      rig.night.saveBolts('p3');
    }
    rig.rounds.last.pick('p3', pickId: stopBuildId, locked: true);
  }
  await tester.pump();
}

/// What the stop's gate did: placed and opened, placed and not opened, or never picked.
enum _GateCase { opened, closed, none }

/// Draws one gate case at the reveal on [frame] with [seatCount] seats and saves it as [scene].
Future<void> _revealFrame(
  WidgetTester tester,
  Directory? directory,
  String scene,
  _Frame frame,
  int seatCount,
  _GateCase gateCase,
) async {
  await tester.pumpWidget(const SizedBox.shrink());
  final rig = await _mountStop(tester, frame.device, seatCount);
  switch (gateCase) {
    case _GateCase.opened:
      await _placeGate(tester, rig, isOpened: true);
    case _GateCase.closed:
      await _placeGate(tester, rig, isOpened: false);
    case _GateCase.none:
      await _passPick(tester, rig);
  }
  await rig.showReveal(tester);
  await _save(tester, directory, scene, frame, seatCount);
  await rig.finish(tester);
}

void main() {
  const finals = <String, _Standing>{'final-distance': _byDistance, 'final-bolts': _byBolts, 'final-shared': _shared};
  for (final entry in finals.entries) {
    testWidgets('renders the ${entry.key} scoreboard PNGs with no exception', (tester) async {
      final directory = _renderDir();
      await tester.runAsync(loadLookFonts);
      for (final frame in _frames) {
        for (final seatCount in _seatCounts) {
          await tester.pumpWidget(const SizedBox.shrink());
          await _mountFinal(tester, frame.device, seatCount, entry.value);
          await _save(tester, directory, entry.key, frame, seatCount);
        }
      }
    });
  }

  const reveals = <String, _GateCase>{
    'reveal-gate-opened': _GateCase.opened,
    'reveal-gate-closed': _GateCase.closed,
    'reveal-gate-none': _GateCase.none,
  };
  for (final entry in reveals.entries) {
    testWidgets('renders the ${entry.key} stop reveal PNGs with no exception', (tester) async {
      final directory = _renderDir();
      await tester.runAsync(loadLookFonts);
      for (final frame in _frames) {
        for (final seatCount in _seatCounts) {
          await _revealFrame(tester, directory, entry.key, frame, seatCount, entry.value);
        }
      }
    });
  }
}
