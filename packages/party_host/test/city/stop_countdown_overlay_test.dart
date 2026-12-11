import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/src/frame_rate_setting.dart';
import 'package:party_host/src/night/city_stop_provider.dart';
import 'package:party_host/src/text/shop_text.dart';
import 'package:party_host/src/ui/frame_rate_gate.dart';

import '../support/all_looks.dart';
import '../support/countdown_rig.dart';

/// The "Building in" overlay on the map panel (countdown1 c3): where it stands, what clips it, that it takes no tap,
/// and that it and the dial show the same number. The rig is `support/countdown_rig.dart`: the real stop, panel and
/// host screen with a fake clock.

/// The frames of the spec, as device sizes (the host frame scales them: 852x393 and 640x360 are phones).
const _tabletFrame = Size(960, 600);
const _sizes = [Size(960, 540), _tabletFrame, Size(852, 393), Size(640, 360), Size(1200, 540)];

/// The text scales the overlay is checked at: the system's own and a big one.
const _textScales = [1.0, 1.3];

/// How far a center may be from the panel's, in px.
const _centerSlackPx = 1.0;

/// How far out of the panel a rect may be and still count as in it, for rounding, in px.
const _insideSlackPx = 0.6;

/// The step that has a number just flipped: a hair over the whole second.
const _pastSecondMs = 1002;

const _second = 1000;

bool _isInside(Rect inner, Rect outer) =>
    inner.left >= outer.left - _insideSlackPx &&
    inner.top >= outer.top - _insideSlackPx &&
    inner.right <= outer.right + _insideSlackPx &&
    inner.bottom <= outer.bottom + _insideSlackPx;

/// The map panel, the block and the number of the overlay now on screen, in screen px. The label is not drawn (only the
/// number is visible text), so it has no rect.
({Rect panel, Rect block, Rect number}) _rects(WidgetTester tester) => (
  panel: tester.getRect(find.byKey(const Key('stopMap'))),
  block: tester.getRect(find.byKey(const Key('stopCountdownBlock'))),
  number: tester.getRect(find.byKey(const Key('stopCountdownNumber'))),
);

/// Whether a tap at [at] would reach a paragraph of the overlay (its number).
bool _hitsOverlayText(WidgetTester tester, Offset at, String number) {
  final result = tester.hitTestOnBinding(at);
  return result.path.any((entry) {
    final target = entry.target;
    return target is RenderParagraph && target.text.toPlainText() == number;
  });
}

void main() {
  for (final look in HostLook.values) {
    for (final size in _sizes) {
      testWidgets(
        'the overlay is inside the map panel at ${size.width}x${size.height}, ${look.name} look, 1 to 8 players, '
        'text scale 1.0 and 1.3',
        (tester) async {
          addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
          // The menu look is the phone host's: it has its own seat and shop panel, except on the 960x600 tablet frame,
          // where the shop panel's Save card sits under its Lock in button (the layout is not this slice's).
          final host = look == HostLook.menu && size != _tabletFrame ? HostSeat.phone : HostSeat.none;
          for (var players = 1; players <= 8; players++) {
            final rig = await mountCountdown(tester, device: size, look: look, players: players, host: host);
            await rig.lockEveryone(tester);
            double? fontPx;
            for (final scale in _textScales) {
              tester.platformDispatcher.textScaleFactorTestValue = scale;
              await tester.pump();
              final why = '${size.width}x${size.height} ${look.name} $players players scale $scale';
              final r = _rects(tester);
              expect(_isInside(r.block, r.panel), isTrue, reason: '$why: block ${r.block} leaves panel ${r.panel}');
              expect(_isInside(r.number, r.panel), isTrue, reason: '$why: number ${r.number} leaves panel ${r.panel}');
              expect((r.block.center - r.panel.center).distance, lessThan(_centerSlackPx), reason: '$why: centered');
              final digit = find.byKey(const Key('stopCountdownDigit'));
              final style = tester.widget<Text>(digit).style!;
              expect(
                MediaQuery.textScalerOf(tester.element(digit)),
                TextScaler.noScaling,
                reason: '$why: no text scale',
              );
              fontPx ??= style.fontSize;
              expect(style.fontSize, fontPx, reason: '$why: the digit does not grow with the text scale');
              expect(tester.takeException(), isNull, reason: why);
            }
            tester.platformDispatcher.clearTextScaleFactorTestValue();
            await rig.unmount(tester);
          }
        },
      );
    }
  }

  testWidgets('the glow is clipped: a ClipRect with the panel\'s size is an ancestor of the glow', (tester) async {
    const frames = [(Size(960, 540), HostLook.tv, HostSeat.none), (Size(852, 393), HostLook.menu, HostSeat.phone)];
    for (final f in frames) {
      final rig = await mountCountdown(tester, device: f.$1, look: f.$2, host: f.$3);
      await rig.lockEveryone(tester);
      final panel = tester.getRect(find.byKey(const Key('stopMap')));
      final clips = find.ancestor(of: find.byKey(const Key('stopCountdownGlow')), matching: find.byType(ClipRect));
      expect(clips, findsWidgets, reason: 'a ClipRect is above the glow');
      final sized = clips.evaluate().where((e) => tester.getRect(find.byElementPredicate((x) => x == e)) == panel);
      expect(sized, isNotEmpty, reason: 'one of them is exactly the panel $panel');
      await rig.unmount(tester);
    }
  });

  testWidgets(
    'the label is not drawn: "Building in" is no visible text, the number is, and the semantics label keeps it',
    (tester) async {
      final semantics = tester.ensureSemantics();
      final rig = await mountCountdown(tester);
      await rig.lockEveryone(tester);
      expect(find.text(ShopText.buildingIn), findsNothing, reason: 'the label is not visible text');
      expect(find.byKey(const Key('stopCountdownNumber')), findsOneWidget, reason: 'the number is drawn');
      expect(find.text('5'), findsWidgets, reason: 'the number 5 is visible');
      expect(find.bySemanticsLabel('${ShopText.buildingIn} 5'), findsOneWidget, reason: 'the semantics label keeps it');
      await rig.unmount(tester);
      semantics.dispose();
    },
  );

  for (final host in [HostSeat.phone, HostSeat.tv]) {
    testWidgets('taps pass through: with the ${host.name} host seat locked and the overlay up, Change unlocks it and '
        'the overlay drops, twice', (tester) async {
      final isPhone = host == HostSeat.phone;
      final rig = await mountCountdown(
        tester,
        device: isPhone ? const Size(852, 393) : const Size(960, 540),
        look: isPhone ? HostLook.menu : HostLook.tv,
        host: host,
      );
      for (var cycle = 0; cycle < 2; cycle++) {
        await rig.lockEveryone(tester);
        expect(find.byKey(const Key('stopCountdown')), findsOneWidget, reason: 'cycle $cycle: the overlay is up');
        expect(rig.round.lockedIds, contains('p1'));
        final r = _rects(tester);
        final number = overlayNumber(tester)!;
        for (final at in [r.number.center, r.block.center]) {
          expect(_hitsOverlayText(tester, at, number), isFalse, reason: 'cycle $cycle: a tap at $at reaches the text');
        }
        await tester.tap(find.byKey(changeKey(host)));
        await tester.pump();
        await tester.pump();
        expect(rig.round.lockedIds, isNot(contains('p1')), reason: 'cycle $cycle: Change unlocked the seat');
        expect(find.byKey(const Key('stopCountdown')), findsNothing, reason: 'cycle $cycle: the overlay dropped');
        expect(dialText(tester), '${rig.controller.secondsLeft}', reason: 'the dial is the stop clock again');
      }
      await rig.unmount(tester);
    });
  }

  for (final players in [4, 8]) {
    testWidgets('the dial reads the same number as the overlay at every step 5 to 1, $players seats', (tester) async {
      final rig = await mountCountdown(tester, players: players);
      await rig.lockEveryone(tester);
      expect(overlayNumber(tester), '5');
      expect(dialText(tester), '5');
      for (var n = 4; n >= 1; n--) {
        // The first step is a hair past the second; the rest are whole seconds, each taken in two halves.
        if (n == 4) {
          await rig.advance(tester, _pastSecondMs);
        } else {
          await rig.advance(tester, _second ~/ 2 - 1);
          expect(dialText(tester), overlayNumber(tester), reason: 'half a second into $n they agree');
          await rig.advance(tester, _second ~/ 2 + 1);
        }
        expect(overlayNumber(tester), '$n', reason: 'the overlay at $n');
        expect(dialText(tester), '$n', reason: 'the dial at $n');
      }
      await rig.unmount(tester);
    });
  }

  testWidgets('at the reveal there is no overlay', (tester) async {
    final rig = await mountCountdown(tester);
    await rig.lockEveryone(tester);
    expect(find.byKey(const Key('stopCountdown')), findsOneWidget);
    await rig.advance(tester, 5 * _second + 2);
    await tester.pump();
    await tester.pump();
    expect(rig.container.read(cityStopProvider)!.reveal, isNotNull, reason: 'the stop is at its reveal');
    expect(find.byKey(const Key('stopCountdown')), findsNothing);
    expect(overlayNumber(tester), isNull);
    await rig.unmount(tester);
  });

  testWidgets('with no hold there is no overlay and the dial shows the stop clock', (tester) async {
    final rig = await mountCountdown(tester);
    expect(find.byKey(const Key('stopCountdown')), findsNothing);
    expect(dialText(tester), '30');
    // Every seat but one locked: still no hold.
    rig.lockAll(except: {'p4'});
    await rig.advance(tester, 2 * _second);
    expect(find.byKey(const Key('stopCountdown')), findsNothing, reason: 'one seat is not locked');
    expect(dialText(tester), '${rig.controller.secondsLeft}');
    expect(dialText(tester), '28');
    await rig.unmount(tester);
  });

  testWidgets('FrameRateGate is not an ancestor of the overlay, and the number repaints each second', (tester) async {
    final rig = await mountCountdown(tester);
    rig.container.read(showFrameRateProvider.notifier).set(true);
    await tester.pump();
    expect(find.byKey(const Key('frameRate')), findsOneWidget, reason: 'the readout is on, so the gate is active');
    await rig.lockEveryone(tester);
    final overlay = find.byKey(const Key('stopCountdown'));
    expect(overlay, findsOneWidget);
    expect(find.ancestor(of: overlay, matching: find.byType(FrameRateGate)), findsNothing);
    expect(find.descendant(of: find.byKey(const Key('frameRate')), matching: overlay), findsNothing);
    await rig.advance(tester, _pastSecondMs);
    expect(overlayNumber(tester), '4');
    await rig.advance(tester, _second);
    expect(overlayNumber(tester), '3');
    await rig.unmount(tester);
  });
}
