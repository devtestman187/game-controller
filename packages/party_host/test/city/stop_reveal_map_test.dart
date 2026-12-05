import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/src/city/art/city_map_view.dart';
import 'package:party_host/src/city/art/city_overlay_painter.dart';
import 'package:party_host/src/city/art/city_scene.dart';
import 'package:party_host/src/city/board.dart';
import 'package:party_host/src/city/rules.dart';
import 'package:party_host/src/city/stop_cards.dart';
import 'package:party_host/src/city/stop_reveal_steps.dart';
import 'package:party_host/src/ui/city_stop_view.dart';
import 'package:party_host/src/ui/host_frame.dart';
import 'package:party_host/src/ui/host_frame_screen.dart';
import 'package:party_host/src/ui/stop_reveal_map.dart';

import '../support/all_looks.dart';
import 'art/city_art_support.dart';

const _names = {'p1': 'Ann', 'p2': 'Bo', 'p3': 'Cy'};

final _board = boardFor(_names.length);

/// The road id of each seat, in seat order.
final _roadOf = {for (var i = 0; i < _names.length; i++) _names.keys.elementAt(i): _board.districts[i].id};

/// A board with each seat's road at the tile count of [built], in seat order.
CitySnapshot _snapshot(List<int> built) => CitySnapshot(
  board: _board,
  rules: CityRules.standard,
  tilesBuilt: {for (var i = 0; i < built.length; i++) _board.districts[i].id: built[i]},
  tokens: [for (final seat in _roadOf.entries) Token(playerId: seat.key, roadId: seat.value, tilePosition: 0)],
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

/// The snapshot the map draws now.
CitySnapshot _drawn(WidgetTester tester) => tester.widget<CityMapView>(find.byType(CityMapView)).snapshot;

/// Mounts the reveal in [look]. The host harness pumps fake time while it mounts, so the reveal is added after it:
/// the reveal's own clock starts at the pump that follows, and the tests count from there.
Future<void> _mount(
  WidgetTester tester,
  HostLook look,
  List<RevealStep> steps, {
  VoidCallback? onDone,
  void Function(RevealStep step)? onStep,
}) async {
  final shown = ValueNotifier(false);
  addTearDown(shown.dispose);
  await pumpHostLook(
    tester,
    look,
    screen: ValueListenableBuilder<bool>(
      valueListenable: shown,
      builder: (context, isShown, _) => isShown
          ? StopRevealMap(
              steps: steps,
              before: _before,
              nameOf: (id) => _names[id]!,
              colorOf: (id) => id == 'p1' ? Colors.red : Colors.blue,
              onDone: onDone,
              onStep: onStep,
            )
          : const SizedBox.shrink(),
    ),
  );
  shown.value = true;
  await tester.pump();
}

Future<void> _pumpMs(WidgetTester tester, int ms) => tester.pump(Duration(milliseconds: ms));

void main() {
  testWidgets('audio6a: onStep hears each tile as it reaches the map, once', (tester) async {
    final heard = <String>[];
    await _mount(tester, HostLook.menu, _steps, onStep: (s) => heard.add(s.playerId));
    expect(heard, isEmpty, reason: 'the board before the stop first');
    await _pumpMs(tester, revealStartMs);
    expect(heard, ['p1']);
    await _pumpMs(tester, revealStepMs + revealOvertakeExtraMs);
    expect(heard, ['p1', 'p2']);
    await _pumpMs(tester, 20000);
    expect(heard, hasLength(_steps.length));
  });

  testWidgets('the frames follow the steps at the step times, in both looks', (tester) async {
    await forEachLook(tester, (look) async {
      await _mount(tester, look, _steps);
      expect(find.byKey(const Key('stopRevealMap')), findsOneWidget);
      expect(identical(_drawn(tester), _before), isTrue, reason: 'the board before the stop shows first');

      await _pumpMs(tester, revealStartMs);
      expect(identical(_drawn(tester), _steps[0].frame), isTrue);

      // Step 0 is an overtake, so it holds revealStepMs + revealOvertakeExtraMs.
      await _pumpMs(tester, revealStepMs + revealOvertakeExtraMs - 1);
      expect(identical(_drawn(tester), _steps[0].frame), isTrue);
      await _pumpMs(tester, 1);
      expect(identical(_drawn(tester), _steps[1].frame), isTrue);

      await _pumpMs(tester, revealStepMs);
      expect(identical(_drawn(tester), _steps[2].frame), isTrue);

      await _pumpMs(tester, revealStepMs + revealOvertakeExtraMs);
      expect(identical(_drawn(tester), _steps[2].frame), isTrue, reason: 'the last frame stays');
    });
  });

  testWidgets('the callout shows exactly on overtake steps with both names, in both looks', (tester) async {
    await forEachLook(tester, (look) async {
      await _mount(tester, look, _steps);
      expect(find.byKey(const Key('stopOvertake')), findsNothing);

      await _pumpMs(tester, revealStartMs);
      expect(find.byKey(const Key('stopOvertake')), findsOneWidget);
      expect(find.text('Ann passes Bo!'), findsOneWidget);

      await _pumpMs(tester, revealStepMs + revealOvertakeExtraMs);
      expect(find.byKey(const Key('stopOvertake')), findsNothing);

      await _pumpMs(tester, revealStepMs);
      expect(find.text('Ann passes Bo!'), findsOneWidget);
    });
  });

  testWidgets('the pill is gone once the reveal is over, though the last step passes someone, in both looks', (
    tester,
  ) async {
    await forEachLook(tester, (look) async {
      var done = 0;
      await _mount(tester, look, _steps, onDone: () => done++);
      await _pumpMs(tester, revealStartMs + 2 * revealStepMs + revealOvertakeExtraMs);
      expect(find.text('Ann passes Bo!'), findsOneWidget, reason: 'the last step is an overtake, so its pill shows');

      await _pumpMs(tester, revealStepMs + revealOvertakeExtraMs);
      expect(done, 1);
      expect(find.byKey(const Key('stopOvertake')), findsNothing, reason: 'the reveal is over, so no pill');
      expect(identical(_drawn(tester), _steps.last.frame), isTrue, reason: 'the map keeps the last frame');
    });
  });

  testWidgets('onDone is called once, after the last step has held', (tester) async {
    var done = 0;
    await _mount(tester, HostLook.menu, _steps, onDone: () => done++);
    await _pumpMs(tester, revealStartMs + 2 * revealStepMs + revealOvertakeExtraMs);
    expect(done, 0);
    await _pumpMs(tester, revealStepMs + revealOvertakeExtraMs);
    expect(done, 1);
    await _pumpMs(tester, revealCapMs);
    expect(done, 1);
  });

  testWidgets('timers are gone after dispose: no step and no onDone', (tester) async {
    var done = 0;
    await _mount(tester, HostLook.menu, _steps, onDone: () => done++);
    await _pumpMs(tester, revealStartMs);
    await tester.pumpWidget(const SizedBox.shrink());
    await _pumpMs(tester, revealCapMs);
    expect(done, 0);
  });

  testWidgets('the picked colors reach the map painter, in the choosing view and in the reveal', (tester) async {
    const picked = {'p1': Color(0xFF2E8B2E), 'p2': Color(0xFF8B2E8B)};
    Color pickedOf(String id) => picked[id] ?? Colors.grey;
    CityOverlayPainter overlay() => tester
        .widgetList<CustomPaint>(find.descendant(of: find.byType(CityMapView), matching: find.byType(CustomPaint)))
        .map((paint) => paint.painter)
        .whereType<CityOverlayPainter>()
        .single;

    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetDevicePixelRatio);
    const frame = Size(960, 540);
    Widget view({bool reveal = false}) => HostFrameInfo(
      scale: 2.0,
      frame: frame,
      child: SizedBox.fromSize(
        size: frame,
        child: HostFrameScreen(
          title: 'Stop',
          body: CityStopView(
            snapshot: _before,
            secondsLeft: 12,
            seats: [for (final id in _names.keys) StopSeat(id: id, name: _names[id]!, locked: false)],
            before: reveal ? _before : null,
            revealSteps: reveal ? _steps : null,
            reveal: reveal ? [_builds('p1', 2), _builds('p2', 1), _builds('p3', 0)] : null,
            nameOf: (id) => _names[id]!,
            colorOf: pickedOf,
          ),
        ),
      ),
    );

    await pumpHostLook(tester, HostLook.tv, screen: view());
    await tester.pump();
    expect(overlay().colorOf?.call('p1'), picked['p1'], reason: 'the choosing map');
    expect(overlay().colorOf?.call('p2'), picked['p2']);

    await pumpHostLook(tester, HostLook.tv, screen: view(reveal: true));
    await tester.pump();
    expect(find.byKey(const Key('stopRevealMap')), findsOneWidget);
    expect(overlay().colorOf?.call('p1'), picked['p1'], reason: 'the reveal map');
  });

  testWidgets('an empty steps list shows the board before and calls onDone', (tester) async {
    var done = 0;
    await _mount(tester, HostLook.menu, const [], onDone: () => done++);
    await _pumpMs(tester, 1);
    expect(identical(_drawn(tester), _before), isTrue);
    expect(find.byKey(const Key('stopOvertake')), findsNothing);
    expect(done, 1);
  });
}
