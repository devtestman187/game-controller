import 'package:connection/connection.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game_kit/game_kit.dart';
import 'package:protocol/protocol.dart';
import 'package:rally_game/rally_game.dart';
import 'package:toy_look/toy_look.dart';

MemoryGameHost hostWith(List<String> ids) {
  final host = MemoryGameHost();
  for (var i = 0; i < ids.length; i++) {
    host.setPlayer(GamePlayer(id: ids[i], number: i + 1, nickname: 'Phone ${ids[i]}'));
  }
  return host;
}

/// The app's look above [child], as the apps put one.
Widget app(Widget child) => Directionality(
  textDirection: TextDirection.ltr,
  child: ToyLookScope(
    look: ToyLook.build(palette: ToyPalette.sunny, tv: true),
    child: SizedBox(width: 800, height: 600, child: child),
  ),
);

Widget view(
  MemoryGameHost host, {
  Key? key,
  List<String> ids = const ['a', 'b'],
  void Function(RoundResult)? onFinished,
  void Function(RallySession)? onSession,
  void Function(int)? onClock,
  double timerScale = 0.02,
  DriftTiming drift = DriftTiming.normal,
  double speed = 1.0,
}) => app(
  SizedBox(
    width: 800,
    height: 600,
    child: RallyHostView(
      key: key,
      host: host,
      slots: [for (final id in ids) RallySlot(id, SlotKind.phone)],
      playerIds: ids,
      laps: 3,
      help: SteeringHelp.light,
      drift: drift,
      timerScale: timerScale,
      speed: speed,
      onFinished: onFinished,
      onSession: onSession,
      onClock: onClock,
    ),
  ),
);

// Frames of 50 ms: the countdown (3 s) and a 3 s hard stop need about 125.
Future<void> pumpFrames(WidgetTester tester, int n) async {
  for (var i = 0; i < n; i++) {
    await tester.pump(const Duration(milliseconds: 50));
  }
}

void main() {
  testWidgets('the Car speed reaches the race: a host view at 2x makes a sim at 2x, and the default is 1x', (
    tester,
  ) async {
    RallySession? fast;
    RallySession? usual;
    await tester.pumpWidget(view(hostWith(['a', 'b']), speed: 2.0, onSession: (s) => fast = s));
    await tester.pump();
    await tester.pumpWidget(view(hostWith(['a', 'b']), key: const Key('usual'), onSession: (s) => usual = s));
    await tester.pump();
    expect(fast, isNotNull, reason: 'the view made its session');
    expect(fast!.sim.speed, 2.0);
    expect(usual!.sim.speed, 1.0, reason: 'no speed given is the usual pace');
  });

  testWidgets('the top Car speed reaches the race: a host view at 5x makes a sim at 5x', (tester) async {
    RallySession? top;
    await tester.pumpWidget(view(hostWith(['a', 'b']), speed: 5.0, onSession: (s) => top = s));
    await tester.pump();
    expect(top, isNotNull, reason: 'the view made its session');
    expect(top!.sim.speed, 5.0);
  });

  testWidgets('the view hands its own car, match fit and pad rects to the board', (tester) async {
    const pads = [Rect.fromLTWH(10, 400, 150, 150)];
    const huds = [Rect.fromLTWH(0, 0, 800, 40)];
    await tester.pumpWidget(
      app(
        RallyHostView(
          host: hostWith(['a', 'b']),
          slots: const [RallySlot('a', SlotKind.phone), RallySlot('b', SlotKind.phone)],
          playerIds: const ['a', 'b'],
          laps: 3,
          help: SteeringHelp.light,
          playerId: 'a',
          wholeMatch: false,
          padRects: pads,
          hudRects: huds,
          pxPerMm: 6.5,
        ),
      ),
    );
    final c = tester.widget<RallyBoard>(find.byType(RallyBoard)).context;
    expect(c.playerId, 'a');
    expect(c.wholeMatch, isFalse);
    expect(c.padRects, pads);
    expect(c.hudRects, huds);
    expect(c.pxPerMm, 6.5);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('the view with no extras keeps the whole-board fit', (tester) async {
    await tester.pumpWidget(view(hostWith(['a', 'b'])));
    final c = tester.widget<RallyBoard>(find.byType(RallyBoard)).context;
    expect(c.playerId, isNull);
    expect(c.wholeMatch, isTrue);
    expect(c.padRects, isEmpty);
    expect(c.hudRects, isEmpty);
    expect(c.pxPerMm, 1.0);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('onFinished fires exactly once, at the hard stop', (tester) async {
    final host = hostWith(['a', 'b']);
    final results = <RoundResult>[];
    await tester.pumpWidget(view(host, onFinished: results.add));
    await pumpFrames(tester, 40);
    expect(results, isEmpty);
    await pumpFrames(tester, 140);
    expect(results, hasLength(1));
    await pumpFrames(tester, 40);
    expect(results, hasLength(1));
    expect({results.single.stats['a']!['place'], results.single.stats['b']!['place']}, {1, 2});
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('the Drift choice of the view reaches its session', (tester) async {
    RallySession? session;
    await tester.pumpWidget(
      view(hostWith(['a']), ids: const ['a'], drift: DriftTiming.slow, onSession: (s) => session = s),
    );
    expect(session!.sim.drift, DriftTiming.slow);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('onClock reports the hard stop time left, falling', (tester) async {
    final host = hostWith(['a']);
    final left = <int>[];
    await tester.pumpWidget(view(host, ids: ['a'], onClock: left.add));
    await pumpFrames(tester, 100);
    expect(left, isNotEmpty);
    expect(left.last, lessThan(left.first));
    expect(left.first, lessThanOrEqualTo(3000));
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('a paused view does not run the race', (tester) async {
    final host = hostWith(['a']);
    late RallySession session;
    final paused = ValueNotifier(true);
    await tester.pumpWidget(
      ValueListenableBuilder<bool>(
        valueListenable: paused,
        builder: (_, p, _) => app(
          RallyHostView(
            host: host,
            slots: const [RallySlot('a', SlotKind.phone)],
            playerIds: const ['a'],
            laps: 3,
            help: SteeringHelp.light,
            paused: p,
            onSession: (s) => session = s,
          ),
        ),
      ),
    );
    await pumpFrames(tester, 20);
    expect(session.sim.tick, 0);
    paused.value = false;
    await pumpFrames(tester, 20);
    expect(session.sim.tick, greaterThan(0));
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('a mount per race gives a fresh session, with no dropped car or flush carried over', (tester) async {
    final host = hostWith(['a', 'b']);
    final sessions = <RallySession>[];
    await tester.pumpWidget(view(host, key: const ValueKey(1), onSession: sessions.add));
    await pumpFrames(tester, 80);
    host.removePlayer('b');
    await pumpFrames(tester, 140);
    expect(sessions.single.sim.isDropped('b'), isTrue);
    expect(sessions.single.sim.raceOver, isTrue);

    host.setPlayer(const GamePlayer(id: 'b', number: 2, nickname: 'Phone b'));
    await tester.pumpWidget(view(host, key: const ValueKey(2), onSession: sessions.add));
    expect(sessions, hasLength(2));
    expect(sessions.last, isNot(same(sessions.first)));
    expect(sessions.last.sim.isDropped('b'), isFalse);
    expect(sessions.last.sim.raceOver, isFalse);
    expect(sessions.last.sim.tick, 0);
    await pumpFrames(tester, 10);
    expect(sessions.last.sim.isDropped('b'), isFalse);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('a dropped phone still gets a place in the result', (tester) async {
    final host = hostWith(['a', 'b']);
    final results = <RoundResult>[];
    await tester.pumpWidget(view(host, onFinished: results.add));
    await pumpFrames(tester, 80);
    host.removePlayer('b');
    await pumpFrames(tester, 140);
    expect(results, hasLength(1));
    expect({results.single.stats['a']!['place'], results.single.stats['b']!['place']}, {1, 2});
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('abandon ends the view and fires no result', (tester) async {
    final host = hostWith(['a']);
    final results = <RoundResult>[];
    final abandon = ValueNotifier(0);
    await tester.pumpWidget(
      app(
        RallyHostView(
          host: host,
          slots: const [RallySlot('a', SlotKind.phone)],
          playerIds: const ['a'],
          laps: 3,
          help: SteeringHelp.light,
          abandon: abandon,
          onFinished: results.add,
        ),
      ),
    );
    await pumpFrames(tester, 10);
    abandon.value = 1;
    await pumpFrames(tester, 200);
    expect(results, isEmpty);
    expect(host.viewEnds.last.reason, ViewEndReason.abandoned);
    await tester.pumpWidget(const SizedBox());
  });
}
