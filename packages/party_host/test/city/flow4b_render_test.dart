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
import 'package:party_host/src/city/board.dart';
import 'package:party_host/src/city/rules.dart';
import 'package:party_host/src/city/stop_cards.dart';
import 'package:party_host/src/city/stop_controller.dart';
import 'package:party_host/src/city/stop_reveal_steps.dart';
import 'package:party_host/src/city/stubs.dart';
import 'package:party_host/src/night/city_night_provider.dart';
import 'package:party_host/src/night/city_stop_provider.dart';
import 'package:party_host/src/night/night_flow_controller.dart';
import 'package:party_host/src/night/night_flow_provider.dart';
import 'package:party_host/src/night/night_settings.dart';
import 'package:party_host/src/ui/stop_reveal_map.dart';

import '../support/all_looks.dart';
import '../support/night_harness.dart';
import '../support/toy_fonts.dart';
import 'art/city_art_support.dart';

/// The environment variable that names the folder the PNGs and the overlap lines go to, and the folder used without it.
const _renderDirVariable = 'FLOW4B_RENDER_DIR';
const _defaultRenderDir = 'E:/AI/m17-scoping/flow4b-renders';

/// The fake clock's start, in ms.
const _startMs = 1000;
const _nightRounds = 5;
const _fullSeats = 8;
const _fewSeats = 4;

final _cityRush = const NightSettings(length: NightLength.five, cityRush: true);

/// One screen: its name for the file and the device size at scale 1 (the frame times the scale).
typedef _Frame = ({String name, Size device});

const _frames = <_Frame>[
  (name: 'tv', device: Size(1920, 1080)), // 960x540 @2.0
  (name: 'tablet', device: Size(1280, 800)), // 960x600 @1.333
  (name: 'phone', device: Size(800, 360)), // 1200x540 @0.667
];

/// The landscape host phone the shop is also drawn on, 640x360 @1.0, and its file name stem.
const _shopPhone = (name: 'phone-640', device: Size(640, 360));

final _boundaryKey = GlobalKey();

/// A scheduler that never fires, so the pick stays open for the render.
Timer _neverFires(Duration _, void Function() fire) => _NoTimer();

final class _NoTimer implements Timer {
  @override
  void cancel() {}

  @override
  bool get isActive => false;

  @override
  int get tick => 0;
}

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

/// Mounts [screen] in the TV look on [device], inside the boundary the PNG is taken from.
Future<void> _pump(WidgetTester tester, Size device, Widget screen, {List<Override> overrides = const []}) =>
    pumpHostLook(
      tester,
      HostLook.tv,
      size: device,
      screen: Builder(
        builder: (context) => RepaintBoundary(key: _boundaryKey, child: hostFrameBuilder(context, screen)),
      ),
      overrides: overrides,
    );

/// Mounts the host-phone stop on [device] with [seatCount] seats and the pick for [game] open; returns the end.
///
/// With [isPoor] p1 holds no Bolts (none saved, all spent), so the Build card is greyed.
Future<Future<void> Function()> _mountStop(
  WidgetTester tester,
  Size device,
  int seatCount,
  int game, {
  bool isPoor = false,
}) async {
  final server = HostServer(
    hostId: 'host-1',
    hostName: 'Test TV',
    appVersion: 'test',
    listeners: [InProcessListener()],
  );
  await tester.runAsync(server.start);
  addTearDown(() => tester.runAsync(server.dispose));
  await _pump(
    tester,
    device,
    const NightScoreboardScreen(),
    overrides: [
      gamePlayersProvider.overrideWith(TestRoster.new),
      nightScheduleProvider.overrideWithValue(_neverFires),
      cityStopRoundsProvider.overrideWithValue(
        StopRounds(
          nowMs: () => _startMs,
          listsChoices: (id) => true,
          roundFor: (present, setup, timing) =>
              ChoiceRound(server: server, players: present, localPlayers: {'p1'}, setup: setup, timing: timing),
        ),
      ),
    ],
  );
  final seats = [for (var i = 1; i <= seatCount; i++) 'p$i'];
  final container = appContainer(tester);
  (container.read(gamePlayersProvider.notifier) as TestRoster).put([
    const GamePlayer(id: 'p1', number: 1, nickname: 'Mia', local: true),
    for (var i = 2; i <= seatCount; i++) nightPlayer('p$i', i, 'Sam$i'),
  ]);
  container.read(partyNightProvider.notifier).start(length: NightLength.five, awards: threeAwards);
  container.read(cityNightProvider.notifier).start(_cityRush, seats);
  await tester.pumpAndSettle();
  final night = container.read(cityNightProvider)!;
  night.applyRound(const StubRoundPlacing());
  if (game == 1 && !isPoor) night.saveBolts('p1');
  if (isPoor) night.spend('p1', night.bolts('p1'));
  final flow = NightFlowController(rounds: _nightRounds);
  addTearDown(flow.dispose);
  final stop = container.read(cityStopProvider.notifier).run(game == 1 ? 1 : night.rules.gateGame, flow);
  await tester.pump();
  return () async {
    container.read(partyNightProvider.notifier).end();
    await tester.pump();
    await stop;
  };
}

const _names = {'p1': 'Ann', 'p2': 'Bo', 'p3': 'Cy'};
final _board = boardFor(_names.length);

CitySnapshot _snapshot(List<int> built) => CitySnapshot(
  board: _board,
  rules: CityRules.standard,
  tilesBuilt: {for (var i = 0; i < built.length; i++) _board.districts[i].id: built[i]},
  tokens: [
    for (var i = 0; i < _names.length; i++)
      Token(playerId: _names.keys.elementAt(i), roadId: _board.districts[i].id, tilePosition: 0),
  ],
  bolts: null,
  hasRoadworks: false,
);

StopReveal _builds(String seat, int tiles) =>
    StopReveal(playerId: seat, builds: tiles, saved: tiles == 0, byDefault: false);

final _before = _snapshot([2, 2, 0]);

/// Three steps: p1 passes p2, p2 passes no one, p1 passes p2 again.
final _steps = revealSteps(
  before: _before,
  after: _snapshot([4, 3, 0]),
  reveal: [_builds('p1', 2), _builds('p2', 1), _builds('p3', 0)],
);

/// Mounts the reveal map on [device] and starts its clock.
Future<void> _mountReveal(WidgetTester tester, Size device) async {
  final shown = ValueNotifier(false);
  addTearDown(shown.dispose);
  await _pump(
    tester,
    device,
    ValueListenableBuilder<bool>(
      valueListenable: shown,
      builder: (context, isShown, _) => isShown
          ? StopRevealMap(
              steps: _steps,
              before: _before,
              nameOf: (id) => _names[id]!,
              colorOf: (id) => ToyLookScope.of(context).colors.player(_names.keys.toList().indexOf(id) + 1),
            )
          : const SizedBox.shrink(),
    ),
  );
  shown.value = true;
  await tester.pump();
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

/// The layout errors the frames raised, one line each, for overlap.txt.
final _notes = <String>[];

/// The banner and timer line of each stop frame, for overlap.txt.
final _lines = <String>[];

/// Writes overlap.txt: the stop frames' lines and the notes.
Future<void> _writeOverlap(WidgetTester tester, Directory? directory) async {
  if (directory == null) return;
  final text = [..._lines, ..._notes].join('\n');
  await tester.runAsync(() => File('${directory.path}/overlap.txt').writeAsString('$text\n'));
}

/// Writes the screen to `<name>.png` (when [directory] exists) and checks it is not blank; a layout error raised
/// meanwhile (such as an overflow) is noted in [_notes] and written out with the PNG, then fails the test.
Future<void> _save(WidgetTester tester, Directory? directory, String name) async {
  await tester.pump();
  final raised = tester.takeException();
  if (raised != null) _notes.add('$name exception=${raised.toString().split('\n').first}');
  final png = await _png(tester);
  await tester.runAsync(() async {
    if (directory != null) await File('${directory.path}/$name.png').writeAsBytes(png);
    final codec = await ui.instantiateImageCodec(png);
    final image = (await codec.getNextFrame()).image;
    final rgba = (await image.toByteData())!.buffer.asUint32List();
    expect(rgba.toSet().length, greaterThan(1), reason: '$name is blank');
  });
  await _writeOverlap(tester, directory);
  expect(raised, isNull, reason: name);
}

/// Draws the stop with the gate pick open on [frame] and checks the banner against the timer, the left column
/// and the seat rows; returns the overlap line.
Future<String> _stopFrame(WidgetTester tester, Directory? directory, _Frame frame, int seatCount, String file) async {
  await tester.pumpWidget(const SizedBox.shrink());
  final finish = await _mountStop(tester, frame.device, seatCount, 0);
  final banner = tester.getRect(find.byKey(const Key('gateBanner')));
  final timer = tester.getRect(find.byKey(const Key('stopTimer')));
  final column = tester.getRect(find.byKey(const Key('stopMap')));
  final viewport = Offset.zero & frame.device;
  final isOverlap = banner.overlaps(timer);
  expect(banner.right, lessThanOrEqualTo(column.right), reason: '$file banner passes the left column');
  expect(isOverlap, isFalse, reason: '$file banner $banner covers timer $timer');
  // The seat list is the map's rank or corner lines now (map-home B9): each stays inside the screen.
  for (var i = 1; i <= seatCount; i++) {
    final row = tester.getRect(find.byKey(Key('mapHomeLine-p$i')));
    expect(viewport.contains(row.topLeft) && viewport.contains(row.bottomRight), isTrue, reason: '$file seat p$i $row');
  }
  await _save(tester, directory, file);
  await finish();
  return '$file banner=$banner timer=$timer overlap=$isOverlap';
}

/// Checks the overtake pill's dot is the passer's (p1's) color in the look, not a color no token has.
void _expectDotColor(WidgetTester tester, String reason) {
  final pill = find.byKey(const Key('stopOvertake'));
  final expected = ToyLookScope.of(tester.element(pill)).colors.player(1);
  final dot = find.descendant(
    of: pill,
    matching: find.byWidgetPredicate(
      (widget) => widget is DecoratedBox && (widget.decoration as BoxDecoration).shape == BoxShape.circle,
    ),
  );
  expect(dot, findsOneWidget, reason: reason);
  expect((tester.widget<DecoratedBox>(dot).decoration as BoxDecoration).color, expected, reason: reason);
}

/// Draws the shop on [frame] and saves it as [file]: Build picked when affordable, or greyed with its reason when
/// [isPoor] (p1 holds no Bolts).
Future<void> _shopFrame(
  WidgetTester tester,
  Directory? directory,
  _Frame frame,
  String file, {
  required bool isPoor,
}) async {
  await tester.pumpWidget(const SizedBox.shrink());
  final finish = await _mountStop(tester, frame.device, 2, 1, isPoor: isPoor);
  // The shop is the shared rail now (map-home B9): its Build card says "Need N" when the Bolts fall short.
  final build = find.byKey(const Key('railBuild'));
  expect(find.byKey(const Key('mapShopRail')), findsOneWidget, reason: '$file shop rail');
  expect(build, findsOneWidget, reason: '$file Build card');
  if (isPoor) {
    final night = appContainer(tester).read(cityNightProvider)!;
    expect(night.bolts('p1'), lessThan(night.rules.tileCost), reason: '$file p1 Bolts');
    expect(
      find.descendant(of: build, matching: find.textContaining('Need ')),
      findsOneWidget,
      reason: '$file Build reason',
    );
  } else {
    await tester.tap(build, warnIfMissed: false);
    await tester.pump();
  }
  await _save(tester, directory, file);
  await finish();
}

void main() {
  testWidgets(
    'renders the flow4b acceptance frames and fails on an exception, a banner overlap, a seat out of view, a wrong pill or a missing reason',
    (tester) async {
      final directory = _renderDir();
      await tester.runAsync(loadLookFonts);
      _lines.clear();
      _notes.clear();
      for (final frame in _frames) {
        _lines.add(await _stopFrame(tester, directory, frame, _fullSeats, 'stop-gate-${frame.name}'));
        _lines.add(await _stopFrame(tester, directory, frame, _fewSeats, 'stop-4-${frame.name}'));

        await tester.pumpWidget(const SizedBox.shrink());
        await _mountReveal(tester, frame.device);
        await tester.pump(const Duration(milliseconds: revealStartMs));
        expect(find.byKey(const Key('stopOvertake')), findsOneWidget, reason: '${frame.name} overtake callout');
        _expectDotColor(tester, '${frame.name} pill dot');
        await _save(tester, directory, 'reveal-${frame.name}');
        await tester.pump(const Duration(milliseconds: revealCapMs));
        await _save(tester, directory, 'reveal-final-${frame.name}');
        expect(find.byKey(const Key('stopOvertake')), findsNothing, reason: '${frame.name} pill after the reveal');
      }
      for (final frame in [..._frames, _shopPhone]) {
        final stem = frame == _shopPhone ? 'shop-${frame.name}' : 'shop-${frame.name}-host';
        await _shopFrame(tester, directory, frame, stem, isPoor: false);
        await _shopFrame(tester, directory, frame, '$stem-poor', isPoor: true);
      }
      final raised = tester.takeException();
      if (raised != null) _notes.add('end exception=${raised.toString().split('\n').first}');
      await _writeOverlap(tester, directory);
      expect(raised, isNull, reason: 'exception at the end of the test');
      expect(_lines, hasLength(_frames.length * 2));
    },
  );
}
