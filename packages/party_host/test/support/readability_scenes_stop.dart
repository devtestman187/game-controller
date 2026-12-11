part of 'readability_scenes.dart';

// The gate-stop rig of the readability scenes: stops mounted with a scheduler the test fires by hand.
final class _NoTimer implements Timer {
  @override
  void cancel() {}

  @override
  bool get isActive => false;

  @override
  int get tick => 0;
}

/// A scheduler the test fires by hand.
final class _Scheduler {
  final List<void Function()> fires = [];

  Timer schedule(Duration after, void Function() fire) {
    fires.add(fire);
    return _NoTimer();
  }
}

/// The roster of [seatCount] players: seat [localId] sits at the host screen (the TV keyboard, or on a phone the host's own).
List<GamePlayer> _roster(int seatCount, String localId, {required bool isTv}) => [
  for (var i = 1; i <= seatCount; i++)
    i.toString() == localId.substring(1)
        ? GamePlayer(id: 'p$i', number: i, nickname: _crew[i - 1], local: isTv, ownPlayer: !isTv)
        : nightPlayer('p$i', i, _crew[i - 1]),
];

Future<void> _pump(WidgetTester tester, Size device, List<Override> overrides) => pumpHostLook(
  tester,
  _lookOf(device),
  size: device,
  screen: Builder(builder: (context) => hostFrameBuilder(context, const NightScoreboardScreen())),
  overrides: overrides,
);

/// A gate stop on the host screen as [localId] sees it ([p1] wins the placing round, so p1 sees the gate pick).
final class _StopRig {
  _StopRig(this.night, this.rounds, this.scheduler, this.clock, this.done, this.container);

  final CityNight night;
  final List<ChoiceRound> rounds;
  final _Scheduler scheduler;
  final List<int> clock;
  final Future<void> done;
  final ProviderContainer container;
}

Future<_StopRig> _mountStop(WidgetTester tester, Size device, int seatCount, String localId) async {
  final scheduler = _Scheduler();
  final clock = [_startMs];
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
        nowMs: () => clock[0],
        listsChoices: (id) => true,
        roundFor: (present, setup, timing) {
          final round = ChoiceRound(
            server: server,
            players: present,
            localPlayers: {localId},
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
  (container.read(gamePlayersProvider.notifier) as TestRoster).put(_roster(seatCount, localId, isTv: _isTv(device)));
  container.read(partyNightProvider.notifier).start(length: NightLength.five, awards: threeAwards);
  container.read(cityNightProvider.notifier).start(_cityRush, [for (var i = 1; i <= seatCount; i++) 'p$i']);
  await tester.pumpAndSettle();
  final night = container.read(cityNightProvider)!;
  night.applyRound(const StubRoundPlacing());
  final flow = NightFlowController(rounds: _nightRounds);
  addTearDown(flow.dispose);
  final done = container.read(cityStopProvider.notifier).run(night.rules.gateGame, flow);
  await tester.pump();
  return _StopRig(night, rounds, scheduler, clock, done, container);
}

Future<void> _passPick(WidgetTester tester, _StopRig rig) async {
  rig.clock[0] += (gatePickDuration + _pastEnd).inMilliseconds;
  await tester.pump(gatePickDuration + _pastEnd);
  await tester.pump();
}

/// The gate banner: the stop's gate pick is open and [localId] sees it.
Future<Future<void> Function()> _gatePickScene(
  WidgetTester tester,
  Size device, {
  int seats = 3,
  String local = 'p1',
}) async {
  final rig = await _mountStop(tester, device, seats, local);
  return () async {
    rig.container.read(partyNightProvider.notifier).end();
    await tester.pump();
    await rig.done;
  };
}

/// The stop's reveal after the gate was placed (and opened when [isOpened]) as the non-winner seat p2 sees it.
Future<Future<void> Function()> _revealScene(
  WidgetTester tester,
  Size device,
  int seats, {
  required bool isOpened,
}) async {
  final rig = await _mountStop(tester, device, seats, 'p2');
  rig.rounds.first.pick('p1', pickId: '${gateCardPrefix}p3', locked: true);
  await _passPick(tester, rig);
  if (isOpened) {
    while (rig.night.bolts('p3') < rig.night.rules.tileCost) {
      rig.night.saveBolts('p3');
    }
    rig.rounds.last.pick('p3', pickId: stopBuildId, locked: true);
  }
  await tester.pump();
  rig.rounds.last.close();
  await tester.pump();
  await tester.pump();
  return () async {
    rig.scheduler.fires.last();
    await rig.done;
    await tester.pumpAndSettle();
  };
}
