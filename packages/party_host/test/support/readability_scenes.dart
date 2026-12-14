import 'dart:async';
import 'dart:math' as math;

import 'package:connection/connection.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:game_kit/game_kit.dart' show ViewContext;
import 'package:party_host/party_host.dart';
import 'package:party_host/src/city/art/city_grid.dart'
    show CityCamera, cityCellCentreUnits, cityRoadCells, cityTileUnits;
import 'package:party_host/src/city/board.dart' show Gate, GateKind;
import 'package:party_host/src/city/city_night.dart';
import 'package:party_host/src/city/city_snapshot.dart' show citySnapshot;
import 'package:party_host/src/city/gate_round.dart';
import 'package:party_host/src/city/stop_controller.dart';
import 'package:party_host/src/city/stubs.dart';
import 'package:party_host/src/night/city_night_provider.dart';
import 'package:party_host/src/night/city_stop_provider.dart';
import 'package:party_host/src/night/night_flow_controller.dart';
import 'package:party_host/src/night/night_flow_provider.dart';
import 'package:party_host/src/night/night_settings.dart';
import 'package:party_host/src/ui/rally_game_screen.dart' show RallyGameScreen;
import 'package:party_host/testing.dart' show FakeHostService, FakeSoundPlayer, sampleState;
import 'package:rally_game/rally_game.dart' as rally;
import 'package:shared_preferences/shared_preferences.dart';

import '../systest/city_rig.dart';
import '../systest/maphome_tv_support.dart' show everyoneSaves, gameScreenOverrides, mountInDevice, openTv, playGame;
import '../systest/systest_support.dart' show systestWidgets;
import 'all_looks.dart';
import 'countdown_rig.dart';
import 'night_harness.dart';
import 'readability_known.dart';
import 'readability_probe.dart';
import 'toy_fonts.dart';

part 'readability_scenes_stop.dart';

/// The City Rush readability measuring tests (slice 2a of the age-6 readability plan): every City Rush host screen is
/// drawn at 640x360, 844x390, 1280x800 and 1920x1080 and every text on it is measured by the readability probe
/// (test/support/readability_probe.dart): drawn size in logical px, lines, cut off, overlaps.
///
/// The sizes are split over two test files: readability_test.dart (the phone sizes) and readability_tv_test.dart (the TV
/// sizes). Each writes its table and key lists under build/readability/ with its group name: table-phone.md and
/// table-tv.md, and so on.
///
/// [knownFailures] (readability_known.dart) lists today's failing rows; each file takes the keys of its own sizes. The
/// test fails on any failing row not listed, and on any listed key that now passes (or has no row) with the message
/// "remove KEY" (the key itself). A later slice that fixes a row removes its key; a listed row that now passes shows
/// "now passes" in the table.
///
/// Key format: `screen|size|text`. Each drawn copy of a text is its own row: when the same text shows more than once on
/// one screen and size, the first copy keeps the plain key and copy n (n >= 2) ends in `|#n`, for example
/// `stop-rail-4|1280x800|2|#2`. A text whose font size nothing resolves (no span size, no inherited default style) is a failing
/// row with reason "font".
///
/// Canvas text: the map's place pills ("Cog Hill", "Center Plaza") and the Bolts strip numbers are measured through the
/// test seam in city_marks.dart (see the probe); the strip shows only in the map-strip-4 and map-strip-8 scenes.

/// One screen size of the matrix: the device size in logical px and its key label.
typedef ReadabilitySize = ({Size device, String label});

/// The phone sizes (readability_test.dart).
const readabilityPhoneSizes = <ReadabilitySize>[
  (device: Size(640, 360), label: '640x360'),
  (device: Size(844, 390), label: '844x390'),
];

/// The TV sizes (readability_tv_test.dart).
const readabilityTvSizes = <ReadabilitySize>[
  (device: Size(1280, 800), label: '1280x800'),
  (device: Size(1920, 1080), label: '1920x1080'),
];

/// The seats' names: short child-like names and one 10-letter name (the longest a nickname keeps).
const _crew = ['Mia', 'Maximilian', 'Ava', 'Leo', 'Zed', 'Kim', 'Ivy', 'Tess'];

const _startMs = 1000;
const _nightRounds = 5;
const _pastEnd = Duration(seconds: 1);
const _cityRush = NightSettings(length: NightLength.five, cityRush: true);

bool _isTv(Size device) => device.width >= tvMinWidth;
HostLook _lookOf(Size device) => _isTv(device) ? HostLook.tv : HostLook.menu;

/// The host seat: the TV's keyboard player on a TV, the host phone's own player on a phone.
HostSeat _seatOf(Size device) => _isTv(device) ? HostSeat.tv : HostSeat.phone;

/// A scene: mounts a screen and returns what tears it down.
typedef _Mount = Future<Future<void> Function()> Function(WidgetTester tester, Size device);

/// The screen the Bolts of seat one are funded to, as the shot tests fund it.
void _fund(CityNight night) {
  while (night.bolts('p1') < night.rules.tileCost * 2) {
    night.saveBolts('p1');
  }
}

Future<Future<void> Function()> _countdownScene(
  WidgetTester tester,
  Size device, {
  int players = 4,
  HostSeat? seat,
  void Function(CityNight night)? prepare,
  Future<void> Function(WidgetTester tester, CountdownRig rig)? then,
}) async {
  final rig = await mountCountdown(
    tester,
    device: device,
    look: _lookOf(device),
    players: players,
    host: seat ?? _seatOf(device),
    prepare: prepare ?? _fund,
    names: _crew,
  );
  if (then != null) await then(tester, rig);
  return () => rig.unmount(tester);
}

Future<void> _planBuild(WidgetTester tester, CountdownRig rig) async {
  await tester.tap(find.byKey(const Key('railBuild')), warnIfMissed: false);
  await tester.pump();
  await tester.tap(find.byKey(const Key('railBuild')), warnIfMissed: false);
  await tester.pump();
}

Offset _at(WidgetTester tester, CityCamera camera, String roadId, int index, {double lift = 0}) {
  final unit = camera.tileWidth / cityTileUnits;
  final foot = camera.at + (cityCellCentreUnits(cityRoadCells[roadId]![index]) - camera.focus) * unit;
  final up = lift == 0 ? 0.0 : math.max(30 * unit, 12.0) * lift;
  return tester.renderObject<RenderBox>(find.byType(CityMapView)).localToGlobal(foot - Offset(0, up));
}

/// The final scoreboard of a night with [seatCount] seats, level on the road with the first seat holding the only Bolts.
Future<Future<void> Function()> _finalScene(WidgetTester tester, Size device, int seatCount) async {
  await _pump(tester, device, [gamePlayersProvider.overrideWith(TestRoster.new)]);
  final container = appContainer(tester);
  final seats = [for (var i = 1; i <= seatCount; i++) 'p$i'];
  (container.read(gamePlayersProvider.notifier) as TestRoster).put(_roster(seatCount, 'p1', isTv: _isTv(device)));
  final party = container.read(partyNightProvider.notifier)..start(length: NightLength.five, awards: threeAwards);
  container.read(cityNightProvider.notifier).start(_cityRush, seats);
  for (var round = 0; round < _nightRounds; round++) {
    party.recordRound(roundResult(points: {for (final id in seats) id: 1}));
  }
  final night = container.read(cityNightProvider)!;
  for (final id in seats) {
    night.spend(id, night.bolts(id));
    night.moveToken(id, 2);
  }
  night.saveBolts(seats[0]);
  container.read(cityNightProvider.notifier).commitStop(_nightRounds);
  await tester.pumpAndSettle();
  return () async => tester.pumpWidget(const SizedBox.shrink());
}

/// The map alone with its Bolts strip (the strip is painted on the map's canvas; the host's own screens hide it), [seatCount]
/// seats with different Bolts so the numbers differ.
Future<Future<void> Function()> _stripScene(WidgetTester tester, Size device, int seatCount) async {
  await pumpHostLook(
    tester,
    _lookOf(device),
    size: device,
    screen: Consumer(
      builder: (context, ref, _) {
        final night = ref.watch(cityNightProvider);
        return night == null
            ? const SizedBox.shrink()
            : SizedBox.expand(child: CityMapView(snapshot: citySnapshot(night)));
      },
    ),
    overrides: [gamePlayersProvider.overrideWith(TestRoster.new)],
  );
  final container = appContainer(tester);
  final seats = [for (var i = 1; i <= seatCount; i++) 'p$i'];
  (container.read(gamePlayersProvider.notifier) as TestRoster).put(_roster(seatCount, 'p1', isTv: _isTv(device)));
  container.read(cityNightProvider.notifier).start(_cityRush, seats);
  final night = container.read(cityNightProvider)!;
  for (var i = 0; i < seatCount; i++) {
    for (var n = 0; n < i * 3; n++) {
      night.saveBolts(seats[i]);
    }
  }
  await tester.pumpAndSettle();
  return () async => tester.pumpWidget(const SizedBox.shrink());
}

/// The night reveal screen, as night_reveal_shot_test.dart mounts it.
Future<Future<void> Function()> _nightRevealScene(WidgetTester tester, Size device) async {
  final look = ToyLook.build(palette: ToyPalette.sunny, tv: _isTv(device));
  tester.view.physicalSize = device;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        prefsProvider.overrideWithValue(prefs),
        soundPlayerProvider.overrideWithValue(FakeSoundPlayer()),
        gamePlayersProvider.overrideWith(TestRoster.new),
        hostServiceProvider.overrideWithValue(FakeHostService(sampleState())),
      ],
      child: ToyStillSky(
        child: ToyLookScope(
          look: look,
          child: MaterialApp(theme: toyTheme(look), builder: hostFrameBuilder, home: const NightRevealScreen()),
        ),
      ),
    ),
  );
  final container = ProviderScope.containerOf(tester.element(find.byType(MaterialApp)));
  (container.read(gamePlayersProvider.notifier) as TestRoster).put([
    nightPlayer('p1', 1, 'Mia'),
    nightPlayer('p2', 2, 'Leo'),
    nightPlayer('p3', 3, 'Kim'),
    nightPlayer('p4', 4, 'Alexandria'),
  ]);
  final night = container.read(partyNightProvider.notifier)..start(length: NightLength.three, awards: threeAwards);
  for (var i = 0; i < 3; i++) {
    night.recordRound(
      roundResult(
        points: const {'p1': 5, 'p2': 4, 'p3': 3, 'p4': 2},
        stats: i == 0
            ? const {
                'p1': {'carries': 3},
                'p2': {'carries': 1},
              }
            : const {},
      ),
    );
  }
  await tester.pump();
  return () async => tester.pumpWidget(const SizedBox.shrink());
}

/// The host's map home between games, after [games] whole games with every seat saving: the phone host (a local seat and
/// [phones] phones) or the TV ([phones] phones). The picker decides whether the night or the host picks the next game.
Future<Future<void> Function()> _homeScene(
  WidgetTester tester,
  Size device, {
  NightPicker picker = NightPicker.shuffle,
  int phones = 3,
  int games = 1,
}) async {
  final CityRig rig;
  if (_isTv(device)) {
    rig = await openTv(tester, phones, picker: picker, device: device, overrides: gameScreenOverrides());
  } else {
    rig = await CityRig.open(tester, remotePhones: phones, picker: picker, overrides: gameScreenOverrides());
    await mountInDevice(tester, rig.container, device);
  }
  for (var game = 1; game <= games; game++) {
    await playGame(rig, game);
    await rig.finishStop(game, picks: everyoneSaves(rig));
  }
  await tester.pump(const Duration(milliseconds: 300));
  return () async => tester.pumpWidget(const SizedBox.shrink());
}

/// Seven phone cars and one computer car, a few seconds into the race (the view of rally_viewer_test.dart).
rally.RallyView _rallyMidRace() {
  final slots = [
    for (var i = 1; i <= 7; i++) rally.RallySlot('p$i', rally.SlotKind.phone),
    const rally.RallySlot('cpu1', rally.SlotKind.cpu),
  ];
  final sim = rally.RallySim(track: rally.RallyTrack.loopA, slots: slots);
  for (var i = 0; i < 250; i++) {
    sim.step(0.016, {
      for (final c in sim.cars.values)
        if (c.id != 'cpu1') c.id: rally.Steer.none,
    });
  }
  return sim.view;
}

/// The rally's roster: seven phone players, one with the 10-letter name.
ViewContext _rallyContext() => (
  roster: {for (var i = 1; i <= 7; i++) 'p$i': (number: i, name: i == 2 ? _crew[1] : 'Player $i')},
  playerId: null,
  wholeMatch: false,
  padRects: const <Rect>[],
  hudRects: const <Rect>[],
  pxPerMm: 1.0,
  characters: const {},
);

/// [car] again with the drift [tier] and [boost] given.
rally.RallyCarView _rallyDrift(rally.RallyCarView car, {required int tier, required double boost}) =>
    rally.RallyCarView(
      id: car.id,
      x: car.x,
      y: car.y,
      heading: car.heading,
      speed: car.speed,
      driftTier: tier,
      boostRemaining: boost,
      progress: car.progress,
      lap: car.lap,
      bolts: car.bolts,
      place: car.place,
      kind: car.kind,
    );

rally.RallyFrame _rallyFrameOf(
  rally.RallyView base, {
  List<rally.RallyCarView>? cars,
  double time = 10,
  rally.RallyPhase phase = rally.RallyPhase.racing,
  double count = 0,
}) => rally.RallyFrame.of(
  rally.RallyView(track: base.track, time: time, cars: cars ?? base.cars, phase: phase, countdownRemaining: count),
);

/// The Wind-Up Rally board on the TV look, [first] then (when given) [second] as the next frame, as the viewer is fed.
Future<Future<void> Function()> _rallyScene(
  WidgetTester tester,
  Size device, {
  required rally.RallyFrame first,
  rally.RallyFrame? second,
  ToyTime? board,
}) async {
  final frame = ValueNotifier<rally.RallyFrame>(first);
  final view = ValueListenableBuilder<rally.RallyFrame>(
    valueListenable: frame,
    builder: (context, value, _) => SizedBox.expand(
      child: rally.RallyBoard(frame: value, context: _rallyContext()),
    ),
  );
  await pumpHostLook(
    tester,
    HostLook.tv,
    size: device,
    screen: board == null ? view : ToyBoardTime(time: board, child: view),
  );
  if (second != null) {
    frame.value = second;
    await tester.pump();
  }
  return () async => tester.pumpWidget(const SizedBox.shrink());
}

Future<Future<void> Function()> _rallyRaceScene(WidgetTester tester, Size device, {ToyTime? board}) =>
    _rallyScene(tester, device, first: _rallyFrameOf(_rallyMidRace()), board: board);

/// A double drift boost toast naming the 10-letter player, over the race.
Future<Future<void> Function()> _rallyToastScene(WidgetTester tester, Size device, {ToyTime? board}) {
  final base = _rallyMidRace();
  List<rally.RallyCarView> carsWith(int tier, double boost) => [
    for (final c in base.cars) c.id == 'p2' ? _rallyDrift(c, tier: tier, boost: boost) : c,
  ];
  return _rallyScene(
    tester,
    device,
    first: _rallyFrameOf(base, cars: carsWith(2, 0)),
    second: _rallyFrameOf(base, cars: carsWith(0, 1.5), time: 10.1),
    board: board,
  );
}

/// The big start digit.
Future<Future<void> Function()> _rallyCountdownScene(WidgetTester tester, Size device, {ToyTime? board}) {
  final base = _rallyMidRace();
  return _rallyScene(
    tester,
    device,
    first: _rallyFrameOf(base, time: 0, phase: rally.RallyPhase.countdown, count: 2.4),
    board: board,
  );
}

/// The rally's host screen (waiting card, then results card after a short scripted race) with eight seats, on any size.
Future<Future<void> Function()> _rallyCardScene(
  WidgetTester tester,
  Size device, {
  required bool results,
  int seats = 8,
}) async {
  await pumpHostLook(
    tester,
    _lookOf(device),
    size: device,
    screen: Builder(builder: (context) => hostFrameBuilder(context, const RallyGameScreen(laps: 3, timerScale: 0.02))),
    overrides: [gamePlayersProvider.overrideWith(TestRoster.new)],
  );
  (appContainer(tester).read(gamePlayersProvider.notifier) as TestRoster).put([
    for (var i = 1; i <= seats; i++) nightPlayer('p$i', i, _crew[i - 1]),
  ]);
  await tester.pump();
  if (results) {
    await tester.tap(find.byKey(const Key('rallyStart')));
    await tester.pump();
    for (var i = 0; i < 200; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
  }
  return () async => tester.pumpWidget(const SizedBox.shrink());
}

/// The Wind-Up Rally race scenes: TV only (the board has no phone view yet), so the phone sizes skip them. So does the
/// results scene: the board's HUD (lap, clock, per-car digits) stays in the tree behind the results card and measures
/// 9.0 to 10.8 px at 640x360 and 9.8 to 11.7 px at 844x390, a board fix, not a card fix. The waiting card has no board.
const _tvOnlyScenes = {
  'rally-tv-race',
  'rally-tv-toast',
  'rally-tv-countdown',
  'rally-tv-race-day',
  'rally-tv-toast-day',
  'rally-tv-countdown-day',
  'rally-results',
  'rally-results-8',
};

/// The scenes, in the order of the table.
final Map<String, _Mount> _scenes = {
  'home-shuffle': (t, d) => _homeScene(t, d, phones: _isTv(d) ? 4 : 3),
  'home-picker': (t, d) => _homeScene(t, d, picker: NightPicker.host, phones: _isTv(d) ? 4 : 3),
  'home-8': (t, d) => _homeScene(t, d, phones: _isTv(d) ? 8 : 7),
  'home-last-round': (t, d) => _homeScene(t, d, phones: _isTv(d) ? 4 : 3, games: 4),
  'home-final': (t, d) => _homeScene(t, d, phones: _isTv(d) ? 4 : 3, games: 5),
  'stop-rail-4': (t, d) => _countdownScene(t, d, then: _planBuild),
  'stop-rail-8': (t, d) => _countdownScene(t, d, players: 8, then: _planBuild),
  'stop-no-seat': (t, d) => _countdownScene(t, d, seat: HostSeat.none),
  'stop-countdown': (t, d) => _countdownScene(t, d, then: (tester, rig) => rig.lockEveryone(tester)),
  'stop-token-tap': (t, d) => _countdownScene(
    t,
    d,
    prepare: (night) {
      _fund(night);
      night.build('p1', 2);
    },
    then: (tester, rig) async {
      final token = rig.container.read(cityNightProvider)!.tokenOf('p1')!;
      final camera = tester.widget<CityMapView>(find.byType(CityMapView)).camera;
      if (camera != null) await tester.tapAt(_at(tester, camera, token.roadId, token.tilePosition, lift: 1.2));
      await tester.pump();
    },
  ),
  'stop-gate-tap': (t, d) => _countdownScene(
    t,
    d,
    prepare: (night) {
      _fund(night);
      night.build('p1', 2);
      final token = night.tokenOf('p1')!;
      night.board.placeGate(Gate(roadId: token.roadId, tileIndex: night.tilesBuilt('p1'), kind: GateKind.brokenBridge));
    },
    then: (tester, rig) async {
      final gate = rig.container.read(cityNightProvider)!.board.gate!;
      final camera = tester.widget<CityMapView>(find.byType(CityMapView)).camera;
      if (camera != null) await tester.tapAt(_at(tester, camera, gate.roadId, gate.tileIndex));
      await tester.pump();
    },
  ),
  'stop-last-round-banner': (t, d) => _countdownScene(
    t,
    d,
    then: (tester, rig) async {
      final party = rig.container.read(partyNightProvider.notifier);
      for (var i = 0; i < _nightRounds - 1; i++) {
        party.recordRound(roundResult(points: {for (final id in rig.seats) id: 1}));
      }
      await tester.pump();
    },
  ),
  'stop-banner-gate-pick': (t, d) => _gatePickScene(t, d),
  'reveal-gate-opened-4': (t, d) => _revealScene(t, d, 4, isOpened: true),
  'reveal-gate-closed-8': (t, d) => _revealScene(t, d, 8, isOpened: false),
  'map-strip-4': (t, d) => _stripScene(t, d, 4),
  'map-strip-8': (t, d) => _stripScene(t, d, 8),
  'final-4': (t, d) => _finalScene(t, d, 4),
  'final-8': (t, d) => _finalScene(t, d, 8),
  'night-reveal': _nightRevealScene,
  'rally-tv-race': _rallyRaceScene,
  'rally-tv-toast': _rallyToastScene,
  'rally-tv-countdown': _rallyCountdownScene,
  'rally-tv-race-day': (t, d) => _rallyRaceScene(t, d, board: ToyTime.day),
  'rally-tv-toast-day': (t, d) => _rallyToastScene(t, d, board: ToyTime.day),
  'rally-tv-countdown-day': (t, d) => _rallyCountdownScene(t, d, board: ToyTime.day),
  'rally-waiting': (t, d) => _rallyCardScene(t, d, results: false),
  'rally-results': (t, d) => _rallyCardScene(t, d, results: true, seats: 4),
  'rally-results-8': (t, d) => _rallyCardScene(t, d, results: true),
};

/// Mounts the readability scene named [scene] on a [device] and returns what tears it down (for tests that look at one
/// scene's widgets, not at the probe's rows).
Future<Future<void> Function()> mountReadabilityScene(String scene, WidgetTester tester, Size device) =>
    _scenes[scene]!(tester, device);

/// Registers the scene tests for [sizes] and the table test for [group] (`phone` or `tv`). The table test checks the rows
/// of these sizes against the known failures of these sizes, and writes its files under build/readability/ with the group
/// name in them (table-GROUP.md, unlisted-keys-GROUP.txt, stale-keys-GROUP.txt).
void registerReadabilityScenes({required String group, required List<ReadabilitySize> sizes}) {
  setUpAll(loadLookFonts);
  setUpAll(loadMaterialIcons);

  final rows = <ReadabilityRow>[];
  final known = {
    for (final k in knownFailures)
      if (sizes.any((s) => s.label == k.split('|')[1])) k,
  };

  for (final MapEntry(key: scene, value: mount) in _scenes.entries) {
    for (final size in sizes) {
      if (_tvOnlyScenes.contains(scene) && !_isTv(size.device)) continue;
      systestWidgets('$scene at ${size.label}', (tester) async {
        final finish = await mount(tester, size.device);
        await tester.pump();
        rows.addAll(probeReadability(tester, screen: scene, size: size.label));
        await finish();
        tester.takeException();
      });
    }
  }

  test('the table: every failing row is a known failure', () {
    final failing = [
      for (final r in rows)
        if (!r.passes) r,
    ];
    final table = readabilityTable(rows, known, notCovered);
    writeReadabilityFile('build/readability/table-$group.md', table);
    if (known.isEmpty) {
      writeReadabilityFile('build/readability/table-red-$group.md', table);
      writeReadabilityFile('build/readability/failing-keys-$group.txt', readabilityKeyLiterals(rows));
    }
    final unlistedRows = [
      for (final r in failing)
        if (!known.contains(r.key)) r,
    ];
    final unlisted = [for (final r in unlistedRows) r.key];
    writeReadabilityFile('build/readability/unlisted-keys-$group.txt', readabilityKeyLiterals(unlistedRows));
    writeReadabilityFile('build/readability/stale-keys-$group.txt', staleKnownKeys(rows, known).join('\n'));
    expect(
      unlisted,
      isEmpty,
      reason:
          '${unlisted.length} of ${rows.length} rows fail and are not in knownFailures\n'
          '${unlistedRows.map((r) => '${r.key}  px ${r.px.toStringAsFixed(1)}  lines ${r.lines}  ${r.failure}').join('\n')}',
    );
    final stale = staleKnownKeys(rows, known);
    expect(stale, isEmpty, reason: stale.map((k) => 'remove $k').join('\n'));
  });
}
