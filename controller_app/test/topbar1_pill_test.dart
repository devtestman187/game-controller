import 'package:controller/src/gyro.dart';
import 'package:controller/src/layout.dart';
import 'package:controller/src/layout_corner.dart';
import 'package:controller/src/pill_layout.dart';
import 'package:controller/src/providers.dart';
import 'package:controller/src/tilt.dart';
import 'package:controller/src/ui/controls_layer.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/party_host.dart' show ToyLookScope;
import 'package:protocol/protocol.dart';
import 'package:test_game/test_game.dart';

import 'support/joined.dart';
import 'support/pump_app.dart';
import 'support/test_font.dart';

/// topbar1 pill slice, item 1: the status pill at the top center. It holds the player's badge (key playerBadge) and the
/// game's status panel (key statusPanel) when one is sent. At 852x393, 640x360 and 1180x820, in D-pad, Gyro and Sticks, it
/// overlaps no pad rectangle, no touch area and neither corner button, and the round strip (moved to the left edge)
/// never meets it. Written before the pill.

/// The screens, with the px per millimetre each is laid out at (a full-size iPad has the larger one).
const _screens = [
  ('852x393', Size(852, 393), phonePxPerMm),
  ('640x360', Size(640, 360), phonePxPerMm),
  ('1180x820', Size(1180, 820), iPadPxPerMm),
];

/// The widest status a game can send: a shape, a full 24 characters of the widest letters, and a bar.
final _widest = StatusMessage(
  text: 'WWWWWWWWWWWWWWWWWWWWWWWW',
  shape: const StatusShape.polygon([(0, -1), (1, 1), (-1, 1)], color: 0xFFC0392B, angle: 30),
  progress: 0.7,
);

/// The short status the owner picked for the 640-wide Sticks pill: a shape, a clock text and a bar.
final _clock = StatusMessage(
  text: '1:23 left',
  shape: const StatusShape.polygon([(0, -1), (1, 1), (-1, 1)], color: 0xFFC0392B, angle: 30),
  progress: 0.7,
);

Finder _k(String key) => find.byKey(Key(key));

/// The four circles A, B, X and Y take touches in, as D-pad and gyro mode draw them (0.26 of the square's side round
/// each button's center).
Map<String, ControlShape> _faceTouch(Rect square) => {
  for (final entry in FaceGeometry.classic.centers.entries)
    'touch ${entry.key.name}': ControlShape.circle(
      Rect.fromCircle(
        center: square.topLeft + entry.value * square.width,
        radius: FaceGeometry.classic.touch * square.width,
      ),
    ),
};

/// Every pad rectangle and touch area of [mode] on [box].
Map<String, ControlShape> _padShapes(Size box, PadMode mode, double mm) {
  if (mode == PadMode.sticks) {
    final layout = stickLayoutClear(box, mm: mm);
    return {
      ...layout.controls,
      'left stick touch': ControlShape.circle(
        Rect.fromCircle(center: layout.leftStick.center, radius: layout.leftStick.width / 2 * stickTouch),
      ),
      'right stick touch': ControlShape.circle(
        Rect.fromCircle(center: layout.rightStick.center, radius: layout.rightStick.width / 2 * stickTouch),
      ),
    };
  }
  final layout = padLayoutClear(box, mm: mm);
  return {...layout.controls, ..._faceTouch(layout.faceButtons), 'tilt area': ControlShape.rect(layout.leftArea)};
}

/// The pill's own box when it is as wide as [pillMaxWidth] lets it be, centered at the top.
Rect _widestPill(Size box, PadMode mode, double mm) {
  final width = pillMaxWidth(box, mode: mode, mm: mm);
  return Rect.fromLTWH((box.width - width) / 2, cornerTopPx, width, pillHeightPx);
}

void main() {
  setUpAll(loadHostFonts);
  setUpAll(loadIconFont);

  group('pillMaxWidth keeps the widest pill clear of everything', () {
    for (final (name, box, mm) in _screens) {
      for (final mode in PadMode.values) {
        test('at $name in ${mode.name}: no pad shape, no corner button, and the strip keeps its room', () {
          final pill = ControlShape.rect(_widestPill(box, mode, mm));
          var smallest = double.infinity;
          var who = '';
          for (final entry in _padShapes(box, mode, mm).entries) {
            final gap = pill.distanceTo(entry.value);
            if (gap < smallest) {
              smallest = gap;
              who = entry.key;
            }
          }
          // ignore: avoid_print
          print(
            'PILL $name ${mode.name}: width ${pill.bounds.width.toStringAsFixed(1)}, smallest pad gap ${smallest.toStringAsFixed(1)} ($who)',
          );
          expect(smallest, greaterThan(0), reason: 'pill vs $who at $name in $mode');
          final group = cornerRect(box);
          expect(
            group.left - pill.bounds.right,
            greaterThanOrEqualTo(8 - 1e-6),
            reason: 'the pill ends 8 before Pause',
          );
          expect(pill.bounds.width, greaterThanOrEqualTo(pillHeightPx), reason: 'never narrower than the badge alone');
          final strip = stripWidth(box, pillWidth: pill.bounds.width);
          if (mode != PadMode.sticks) {
            expect(strip, greaterThanOrEqualTo(stripMinPx), reason: 'the strip keeps room for the round and the clock');
          }
          expect(
            pill.bounds.left - (stripLeftPx + strip),
            greaterThanOrEqualTo(8 - 1e-6),
            reason: 'the strip ends 8 before the pill',
          );
        });
      }
    }

    test('852x393: the widest pill is 272.2 and the strip keeps 269.9', () {
      const box = Size(852, 393);
      expect(pillMaxWidth(box, mode: PadMode.dpad), closeTo(272.2, 0.1));
      expect(stripWidth(box, pillWidth: pillMaxWidth(box, mode: PadMode.dpad)), closeTo(269.9, 0.1));
    });

    test('a badge alone leaves the strip its 300 at 852 and 279 at 640', () {
      expect(stripWidth(const Size(640, 360), pillWidth: pillBadgeOnlyPx), 279);
      expect(stripWidth(const Size(852, 393), pillWidth: pillBadgeOnlyPx), 300);
    });

    test('640x360 D-pad and Gyro: room for the puzzle pill (163.7 wide) in the picture', () {
      for (final mode in [PadMode.dpad, PadMode.gyro]) {
        expect(pillMaxWidth(const Size(640, 360), mode: mode), greaterThanOrEqualTo(163.7), reason: '$mode');
      }
    });

    test('640x360 Sticks: room for the short form, badge, shape, clock and bar', () {
      const box = Size(640, 360);
      expect(pillMaxWidth(box, mode: PadMode.sticks), greaterThanOrEqualTo(146));
      expect(pillMaxWidth(box, mode: PadMode.sticks), lessThan(160), reason: 'RB sits there');
    });
  });

  group('the pill on screen', () {
    /// Gets the app into [mode] with a player and [status] sent, connected, with no game shown.
    Future<TestApp> pumpPill(
      WidgetTester tester, {
      required Size screen,
      required PadMode mode,
      required bool tablet,
      StatusMessage? status,
    }) async {
      final app = await pumpApp(
        tester,
        paired: true,
        screen: screen,
        isIOS: tablet,
        tablet: tablet,
        saved: mode == PadMode.sticks ? {'padMode': 'sticks'} : const {},
      );
      app.client.emit(connected.copyWith(player: 1));
      await settle(tester);
      if (mode == PadMode.gyro) {
        await tester.tap(_k('floatingDots'));
        await settle(tester);
        await tester.tap(_k('partyMenuMode-gyro'));
        await settle(tester);
        final scrim = _k('partyMenuScrim');
        if (scrim.evaluate().isNotEmpty) {
          await tester.tapAt(tester.getTopLeft(scrim) + const Offset(2, 2));
          await settle(tester);
        }
        app.motion.hold(const Vec3(1, 0, 0), samples: 50);
        await tester.pump(const Duration(milliseconds: 100));
        expect(_k('tiltView'), findsOneWidget, reason: 'gyro mode is on');
      }
      if (status != null) app.client.setStatus(status);
      await settle(tester);
      return app;
    }

    for (final (name, box, mm) in _screens) {
      for (final mode in PadMode.values) {
        testWidgets('at $name in ${mode.name} the widest pill clears every pad shape and both corner buttons', (
          tester,
        ) async {
          await pumpPill(tester, screen: box, mode: mode, tablet: box.width > 1000, status: _widest);
          expect(_k('statusPanel'), findsOneWidget);
          expect(_k('playerBadge'), findsOneWidget);
          final rect = tester.getRect(_k('statusPill'));
          expect(rect.top, cornerTopPx, reason: 'same top as the corner buttons');
          expect(rect.height, pillHeightPx);
          expect(rect.center.dx, closeTo(box.width / 2, 0.5), reason: 'between the pad squares, centered');
          expect(rect.width, lessThanOrEqualTo(pillMaxWidth(box, mode: mode, mm: mm) + 0.01));
          final pill = ControlShape.rect(rect);
          for (final entry in _padShapes(box, mode, mm).entries) {
            expect(pill.distanceTo(entry.value), greaterThan(0), reason: 'pill vs ${entry.key} at $name in $mode');
          }
          final group = cornerRect(box);
          expect(group.left - rect.right, greaterThanOrEqualTo(8 - 1e-6), reason: 'Pause and the dots keep clear');
          expect(group.overlaps(rect), isFalse);
          expect(tester.takeException(), isNull);
        });
      }
    }

    testWidgets('640x360 Sticks: the short form shows the badge, the shape, the clock and the bar', (tester) async {
      await pumpPill(tester, screen: const Size(640, 360), mode: PadMode.sticks, tablet: false, status: _clock);
      expect(_k('playerBadge'), findsOneWidget);
      expect(_k('statusShape'), findsOneWidget);
      expect(find.text('1:23 left'), findsOneWidget, reason: 'a text of about 11 characters stays whole');
      expect(_k('statusProgress'), findsOneWidget);
      final rb = stickLayoutClear(const Size(640, 360)).rb;
      expect(rb.left - tester.getRect(_k('statusPill')).right, greaterThan(0), reason: 'RB is clear of the pill');
      expect(tester.takeException(), isNull);
    });

    testWidgets('a long text is cut with an ellipsis in the narrow 640x360 Sticks pill', (tester) async {
      await pumpPill(tester, screen: const Size(640, 360), mode: PadMode.sticks, tablet: false, status: _widest);
      final text = tester.widget<Text>(_k('statusText'));
      expect(text.overflow, TextOverflow.ellipsis);
      expect(text.maxLines, 1);
      // Rendered: the paragraph is narrower than the same text laid out without a limit, and it says it ran out of room.
      final paragraph = tester.renderObject<RenderParagraph>(
        find.descendant(of: _k('statusText'), matching: find.byType(RichText)),
      );
      final whole = TextPainter(
        text: paragraph.text,
        textDirection: TextDirection.ltr,
        textScaler: paragraph.textScaler,
        maxLines: 1,
      )..layout();
      expect(paragraph.size.width, lessThan(whole.width - 1), reason: 'the text is really cut short');
      expect(paragraph.didExceedMaxLines, isTrue, reason: 'the paragraph ellipsized its text');
      expect(tester.takeException(), isNull);
    });

    testWidgets('a badge alone is a 42 by 42 capsule, and nothing to show means no pill', (tester) async {
      final app = await pumpApp(tester, paired: true);
      app.client.emit(connected);
      await settle(tester);
      expect(_k('statusPill'), findsNothing, reason: 'no player and no status: nothing to hold');
      app.client.emit(connected.copyWith(player: 3));
      await settle(tester);
      expect(tester.getSize(_k('statusPill')), const Size(pillBadgeOnlyPx, pillHeightPx));
      expect(tester.getRect(_k('statusPill')).center.dx, closeTo(852 / 2, 0.5));
    });

    testWidgets('a status without a player is the panel alone', (tester) async {
      final app = await pumpApp(tester, paired: true);
      app.client.emit(connected);
      app.client.setStatus(_clock);
      await settle(tester);
      expect(_k('playerBadge'), findsNothing);
      expect(_k('statusPanel'), findsOneWidget);
      expect(_k('statusPill'), findsOneWidget);
    });

    testWidgets('a warning fills the whole pill with the look\'s bad colour', (tester) async {
      final app = await pumpApp(tester, paired: true);
      app.client.emit(connected.copyWith(player: 1));
      app.client.setStatus(StatusMessage(text: '0:08 left', progress: 0.05, warning: true));
      await settle(tester);
      final bad = ToyLookScope.of(tester.element(_k('statusPill'))).colors.bad;
      final paper = ToyLookScope.of(tester.element(_k('statusPill'))).colors.paper;
      Color? pillFill() => (tester.widget<Container>(_k('statusPill')).decoration! as ShapeDecoration).color;
      Color? panelFill() => (tester.widget<Container>(_k('statusPanel')).decoration! as ShapeDecoration).color;
      expect(pillFill(), bad, reason: 'the pill fills with the look\'s bad colour while the status warns');
      expect(panelFill(), bad, reason: 'and so does the panel in it');
      // Calm again: the paper pill, and the panel adds no fill of its own.
      app.client.setStatus(StatusMessage(text: '0:20 left', progress: 0.5));
      await settle(tester);
      expect(pillFill(), paper);
      expect(panelFill(), isNull);
    });

    testWidgets(
      'the pill takes touch only where it is drawn: RB beside it still presses, the pill itself sends nothing',
      (tester) async {
        final app = await pumpPill(
          tester,
          screen: const Size(640, 360),
          mode: PadMode.sticks,
          tablet: false,
          status: _widest,
        );
        final pill = tester.getRect(_k('statusPill'));
        final rb = stickLayoutClear(const Size(640, 360)).rb;
        expect(rb.left - pill.right, greaterThan(0), reason: 'RB is the control nearest the widest pill');
        final before = app.client.inputs.length;
        final onPill = await tester.startGesture(pill.center);
        await tester.pump();
        await onPill.up();
        await tester.pump();
        expect(app.client.inputs.length, before, reason: 'a touch on the pill reaches no control');
        // The point of RB nearest the pill, one px inside its touch area: the pill must not be in the way.
        final beside = await tester.startGesture(Offset(rb.left + 1, rb.center.dy));
        await tester.pump();
        expect(app.client.inputs.skip(before).any((i) => i.startsWith('RB')), isTrue, reason: 'RB took the press');
        await beside.up();
        await tester.pump();
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets('640x360: the narrow strip holds the round, the clock, the coins and the place with no overflow', (
      tester,
    ) async {
      final app = await pumpApp(tester, paired: true, screen: const Size(640, 360));
      app.client.emit(connected.copyWith(player: 2));
      await settle(tester);
      final me = ProviderScope.containerOf(tester.element(find.byType(ControlsLayer)))
          .read(identityProvider)
          .controllerId;
      app.client.nowMs = 1000;
      app.client.viewStart(
        ViewStartMessage(
          game: arenaModule.id,
          snapshotVersion: arenaModule.snapshotVersion,
          setup: arenaSetup,
          hz: 60,
          round: 2,
          rounds: 5,
        ),
      );
      await settle(tester);
      final snapshot = ArenaSnapshot(
        round: 2,
        roundTimeS: 30,
        phase: ArenaPhase.playing,
        walls: const [],
        goal: Rect.zero,
        hazards: const [],
        players: [
          const ArenaPlayerView(id: 'rival', x: 0.5, y: 0.5, coins: 27),
          ArenaPlayerView(id: me, x: 0.5, y: 0.5, coins: 14),
        ],
        mode: ArenaMode.bumper,
        timeLeftMs: 42000,
      );
      app.client.viewFrame(FrameMessage(n: 1, atMs: 2000, snapshot: snapshot.toJson(), timeLeftMs: 42000));
      await settle(tester);
      expect(find.text('Round 2 of 5'), findsOneWidget);
      expect(find.text('0:42'), findsOneWidget);
      expect(tester.widget<Text>(_k('roundCoins')).data, '14');
      expect(tester.widget<Text>(_k('roundPlace')).data, '2nd');
      expect(tester.getRect(_k('roundStrip')).width, closeTo(279, 0.01));
      expect(tester.takeException(), isNull, reason: 'no RenderFlex overflow in the narrow strip');
    });

    for (final (size, wanted) in [(const Size(852, 393), 300.0), (const Size(640, 360), 279.0)]) {
      testWidgets(
        'a timed round at ${size.width.toInt()}: the strip sits at the left edge, 12 in, and ends 8 before the pill',
        (tester) async {
          final app = await pumpApp(tester, paired: true, screen: size);
          app.client.emit(connected.copyWith(player: 2));
          await settle(tester);
          app.client.nowMs = 1000;
          app.client.viewStart(
            ViewStartMessage(
              game: arenaModule.id,
              snapshotVersion: arenaModule.snapshotVersion,
              setup: arenaSetup,
              hz: 60,
              round: 2,
              rounds: 5,
            ),
          );
          await settle(tester);
          app.client.viewFrame(arenaFrame(1, atMs: 2000));
          await settle(tester);
          final strip = tester.getRect(_k('roundStrip'));
          final pill = tester.getRect(_k('statusPill'));
          expect(strip.left, stripLeftPx, reason: 'moved to the left edge (P1j)');
          expect(strip.width, closeTo(wanted, 0.01), reason: 'a badge alone leaves the strip its room, 300 at most');
          expect(pill.left - strip.right, greaterThanOrEqualTo(8 - 1e-6), reason: 'the strip ends 8 before the pill');
          expect(find.text('Round 2 of 5'), findsOneWidget);
          expect(tester.takeException(), isNull);
        },
      );
    }
  });
}
