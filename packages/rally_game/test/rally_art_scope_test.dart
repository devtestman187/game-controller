import 'dart:typed_data';

import 'package:connection/connection.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rally_game/rally_game.dart';
import 'package:toy_look/toy_look.dart';

import 'rally_light_record_support.dart' show demoView;

/// The art scope: with no art the board is today's board, byte for byte. With art (the new look) the ground, edge and
/// track paint in the v7 look (A2), so the frame differs; switching the art off again restores today's frame.

const _size = Size(960, 540);
const _boundary = Key('rally-art-boundary');

RallyArt _art() => RallyArt(
  scenery: RallySpriteSet(day: const {}, night: const {}, tilePx: 384),
);

typedef _Mode = ({bool day, bool phone});

/// The board of [mode] in the app's look, under a scope (null art = a scope that holds none) or none at all.
Widget _app(_Mode mode, {required bool scope, RallyArt? art, Widget? board}) {
  final content = board ?? _viewerBoard(mode);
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
            child: SizedBox.fromSize(
              size: _size,
              child: scope ? RallyArtScope(art: art, child: content) : content,
            ),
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

/// Gives the night pool image its moment to arrive, and pumps it in.
Future<void> _settle(WidgetTester tester) async {
  await tester.pump();
  for (var i = 0; i < 10; i++) {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
    await tester.pump();
  }
}

Future<Uint8List> _frame(WidgetTester tester) async {
  await _settle(tester);
  final boundary = tester.renderObject<RenderRepaintBoundary>(find.byKey(_boundary));
  final bytes = await tester.runAsync(() async {
    final image = await boundary.toImage();
    final data = await image.toByteData();
    image.dispose();
    return data!.buffer.asUint8List();
  });
  return bytes!;
}

void main() {
  testWidgets('maybeOf is null with no scope', (tester) async {
    RallyArt? seen = _art();
    await tester.pumpWidget(
      Builder(
        builder: (context) {
          seen = RallyArtScope.maybeOf(context);
          return const SizedBox();
        },
      ),
    );
    expect(seen, isNull);
  });

  testWidgets('maybeOf returns the art the scope holds, and null for a scope that holds none', (tester) async {
    final art = _art();
    RallyArt? seen;
    Widget probe() => Builder(
      builder: (context) {
        seen = RallyArtScope.maybeOf(context);
        return const SizedBox();
      },
    );
    await tester.pumpWidget(RallyArtScope(art: art, child: probe()));
    expect(seen, same(art));
    await tester.pumpWidget(RallyArtScope(art: null, child: probe()));
    expect(seen, isNull);
  });

  testWidgets('a scope that changes its art tells the widgets below', (tester) async {
    final first = _art();
    final second = _art();
    var builds = 0;
    RallyArt? seen;
    Widget probe() => Builder(
      builder: (context) {
        builds++;
        seen = RallyArtScope.maybeOf(context);
        return const SizedBox();
      },
    );
    final child = probe();
    await tester.pumpWidget(RallyArtScope(art: first, child: child));
    await tester.pumpWidget(RallyArtScope(art: first, child: child));
    expect(builds, 1, reason: 'the same art tells nobody');
    await tester.pumpWidget(RallyArtScope(art: second, child: child));
    expect(builds, 2);
    expect(seen, same(second));
  });

  for (final day in [true, false]) {
    for (final phone in [false, true]) {
      final mode = (day: day, phone: phone);
      final name = '${day ? 'day' : 'night'}, ${phone ? 'phone follow camera' : 'TV whole board'}';

      testWidgets('$name: the viewer board with art differs, and switched off is the no-scope frame', (tester) async {
        tester.view.physicalSize = _size;
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(_app(mode, scope: false));
        final today = await _frame(tester);

        await tester.pumpWidget(_app(mode, scope: true, art: _art()));
        final withArt = await _frame(tester);
        expect(
          withArt,
          isNot(orderedEquals(today)),
          reason: 'with art the ground, edge and track paint in the v7 look',
        );

        await tester.pumpWidget(_app(mode, scope: true));
        final off = await _frame(tester);
        expect(off, orderedEquals(today), reason: 'switched off again is the frame from before');
      });

      testWidgets('$name: the board painter is handed the scope art, and null without it', (tester) async {
        tester.view.physicalSize = _size;
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        RallyBoardPainter painter() => tester
            .widgetList<CustomPaint>(find.byType(CustomPaint))
            .map((c) => c.painter)
            .whereType<RallyBoardPainter>()
            .single;

        await tester.pumpWidget(_app(mode, scope: false));
        expect(painter().art, isNull);
        final art = _art();
        await tester.pumpWidget(_app(mode, scope: true, art: art));
        expect(painter().art, same(art));
        await tester.pumpWidget(_app(mode, scope: true));
        expect(painter().art, isNull);
      });
    }
  }

  for (final day in [true, false]) {
    testWidgets('${day ? 'day' : 'night'}: the host view with art differs, and switched off is the no-scope frame', (
      tester,
    ) async {
      tester.view.physicalSize = _size;
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final host = MemoryGameHost();
      for (final id in ['a', 'b']) {
        host.setPlayer(GamePlayer(id: id, number: id == 'a' ? 1 : 2, nickname: 'P$id'));
      }
      Widget hostView() => RallyHostView(
        host: host,
        slots: const [RallySlot('a', SlotKind.phone), RallySlot('b', SlotKind.phone)],
        playerIds: const ['a', 'b'],
        laps: 3,
        help: SteeringHelp.light,
      );
      final mode = (day: day, phone: false);

      await tester.pumpWidget(_app(mode, scope: false, board: hostView()));
      final today = await _frame(tester);

      await tester.pumpWidget(_app(mode, scope: true, art: _art(), board: hostView()));
      final withArt = await _frame(tester);
      expect(withArt, isNot(orderedEquals(today)));

      await tester.pumpWidget(_app(mode, scope: true, board: hostView()));
      expect(await _frame(tester), orderedEquals(today));
    });
  }
}
