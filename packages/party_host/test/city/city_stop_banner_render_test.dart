import 'dart:async';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:connection/connection.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/party_host.dart';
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

/// The environment variable that names the folder the PNGs and the overlap lines go to, and the folder used without it.
const _renderDirVariable = 'FLOW4AFIX_RENDER_DIR';
const _defaultRenderDir = 'E:/AI/m17-scoping/flow4afix-renders';

/// The fake clock's start, in ms.
const _startMs = 1000;
const _seats = ['p1', 'p2', 'p3'];
const _nightRounds = 5;
final _cityRush = const NightSettings(length: NightLength.five, cityRush: true);

/// One screen the stop is drawn on: its name for the file and the device size at scale 1 (the frame times the scale).
typedef _Frame = ({String name, Size device});

const _frames = <_Frame>[
  (name: 'tv', device: Size(1920, 1080)),
  (name: 'tablet', device: Size(1280, 800)),
  (name: 'phone', device: Size(800, 360)),
];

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

/// Mounts the host-phone stop with the gate pick open on [device] under the TV look.
Future<Future<void> Function()> _mountPick(WidgetTester tester, Size device) async {
  final server = HostServer(
    hostId: 'host-1',
    hostName: 'Test TV',
    appVersion: 'test',
    listeners: [InProcessListener()],
  );
  await tester.runAsync(server.start);
  addTearDown(() => tester.runAsync(server.dispose));
  await pumpHostLook(
    tester,
    HostLook.tv,
    size: device,
    screen: Builder(
      builder: (context) =>
          RepaintBoundary(key: _boundaryKey, child: hostFrameBuilder(context, const NightScoreboardScreen())),
    ),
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
  final container = appContainer(tester);
  (container.read(gamePlayersProvider.notifier) as TestRoster).put([
    const GamePlayer(id: 'p1', number: 1, nickname: 'Mia', local: true),
    const GamePlayer(id: 'p2', number: 2, nickname: 'Sam'),
    nightPlayer('p3', 3, 'Kim'),
  ]);
  container.read(partyNightProvider.notifier).start(length: NightLength.five, awards: threeAwards);
  container.read(cityNightProvider.notifier).start(_cityRush, _seats);
  await tester.pumpAndSettle();
  final night = container.read(cityNightProvider)!;
  night.applyRound(const StubRoundPlacing());
  final flow = NightFlowController(rounds: _nightRounds);
  addTearDown(flow.dispose);
  final stop = container.read(cityStopProvider.notifier).run(night.rules.gateGame, flow);
  await tester.pump();
  // Ending the night makes the pending stop return, so the test awaits it before the tree comes down.
  return () async {
    container.read(partyNightProvider.notifier).end();
    await tester.pump();
    await stop;
  };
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

void main() {
  // The pictures need the real look fonts and icon font; without them every word is drawn as a bar.
  setUpAll(loadLookFonts);
  setUpAll(loadMaterialIcons);

  testWidgets('renders the stop panel with the gate banner at three frames and measures banner against timer', (
    tester,
  ) async {
    final directory = _renderDir();
    final lines = <String>[];
    for (final frame in _frames) {
      await tester.pumpWidget(const SizedBox.shrink());
      final finish = await _mountPick(tester, frame.device);
      expect(find.byKey(const Key('gateBanner')), findsOneWidget, reason: '${frame.name} banner');
      expect(find.byKey(const Key('stopTimer')), findsOneWidget, reason: '${frame.name} timer');
      final banner = tester.getRect(find.byKey(const Key('gateBanner')));
      final timer = tester.getRect(find.byKey(const Key('stopTimer')));
      lines.add('${frame.name} banner=$banner timer=$timer overlap=${banner.overlaps(timer)}');

      await tester.pump();
      final png = await _png(tester);
      await tester.runAsync(() async {
        if (directory != null) await File('${directory.path}/stop-banner-${frame.name}.png').writeAsBytes(png);
        final codec = await ui.instantiateImageCodec(png);
        final image = (await codec.getNextFrame()).image;
        final rgba = (await image.toByteData())!.buffer.asUint32List();
        expect(image.width, greaterThan(0), reason: frame.name);
        expect(rgba.toSet().length, greaterThan(1), reason: '${frame.name} is blank');
      });
      await finish();
    }
    if (directory != null) {
      await tester.runAsync(() => File('${directory.path}/overlap.txt').writeAsString('${lines.join('\n')}\n'));
    }
    expect(lines, hasLength(_frames.length));
  });
}
