import 'package:connection/connection.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rally_game/rally_game.dart';
import 'package:toy_look/toy_look.dart';

import 'rally_light_record_support.dart' show demoView;

/// Reference pictures of today's Rally look, made at the commit before the Toy Town restyle. With no new-look art the
/// board must still draw them pixel for pixel. Regenerate only for a deliberate change to the old look. The pictures
/// were made on Windows, where check.sh runs; another OS may differ in anti-aliasing.

const _size = Size(960, 540);
const _boundary = Key('rally-off-look-boundary');

typedef _Mode = ({bool day, bool phone});

/// The board of [mode] in the app's look, straight under the boundary.
Widget _app(_Mode mode, Widget board) {
  return Directionality(
    textDirection: TextDirection.ltr,
    child: MediaQuery(
      data: const MediaQueryData(size: _size),
      child: ToyLookScope(
        look: ToyLook.build(palette: ToyPalette.sunny, tv: true),
        child: ToyBoardTime(
          time: mode.day ? ToyTime.day : ToyTime.night,
          child: RepaintBoundary(
            key: _boundary,
            child: SizedBox.fromSize(size: _size, child: board),
          ),
        ),
      ),
    ),
  );
}

Widget _viewerBoard(_Mode mode) => RallyBoard(
  frame: RallyFrame.of(demoView(1.5)),
  context: (
    roster: const {},
    playerId: mode.phone ? 'c0' : null,
    wholeMatch: !mode.phone,
    padRects: const <Rect>[],
    hudRects: const <Rect>[],
    pxPerMm: 1.0,
    characters: const {},
  ),
);

Widget _hostBoard() {
  final host = MemoryGameHost();
  for (final id in ['a', 'b']) {
    host.setPlayer(GamePlayer(id: id, number: id == 'a' ? 1 : 2, nickname: 'P$id'));
  }
  return RallyHostView(
    host: host,
    slots: const [RallySlot('a', SlotKind.phone), RallySlot('b', SlotKind.phone)],
    playerIds: const ['a', 'b'],
    laps: 3,
    help: SteeringHelp.light,
  );
}

/// Gives the night pool image its moment to arrive, and pumps it in.
Future<void> _settle(WidgetTester tester) async {
  await tester.pump();
  for (var i = 0; i < 10; i++) {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
    await tester.pump();
  }
}

Future<void> _golden(WidgetTester tester, String name, _Mode mode, Widget board) async {
  tester.view.physicalSize = _size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  await tester.pumpWidget(_app(mode, board));
  await _settle(tester);
  await expectLater(find.byKey(_boundary), matchesGoldenFile('goldens/rally_off_$name.png'));
}

void main() {
  testWidgets('viewer_tv_day', (tester) async {
    const mode = (day: true, phone: false);
    await _golden(tester, 'viewer_tv_day', mode, _viewerBoard(mode));
  });

  testWidgets('viewer_tv_night', (tester) async {
    const mode = (day: false, phone: false);
    await _golden(tester, 'viewer_tv_night', mode, _viewerBoard(mode));
  });

  testWidgets('viewer_phone_day', (tester) async {
    const mode = (day: true, phone: true);
    await _golden(tester, 'viewer_phone_day', mode, _viewerBoard(mode));
  });

  testWidgets('viewer_phone_night', (tester) async {
    const mode = (day: false, phone: true);
    await _golden(tester, 'viewer_phone_night', mode, _viewerBoard(mode));
  });

  testWidgets('host_day', (tester) async {
    await _golden(tester, 'host_day', (day: true, phone: false), _hostBoard());
  });

  testWidgets('host_night', (tester) async {
    await _golden(tester, 'host_night', (day: false, phone: false), _hostBoard());
  });
}
