import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rally_game/rally_game.dart';
import 'package:toy_look/toy_look.dart';

/// Rule: contrast is at least 4.5:1 (docs/kid-readability.md, "Four checks"). Every pill, strip row and
/// toast here is measured: its text against its fill, and its swatch against the ink edge around it.
const _tv = Size(1920, 1080);
const _floor = 4.5;

/// WCAG 2 contrast ratio of two opaque colors.
double _ratio(Color a, Color b) {
  double lum(Color c) {
    double lin(double v) => v <= 0.03928 ? v / 12.92 : math.pow((v + 0.055) / 1.055, 2.4).toDouble();
    return 0.2126 * lin(c.r) + 0.7152 * lin(c.g) + 0.0722 * lin(c.b);
  }

  final hi = math.max(lum(a), lum(b));
  final lo = math.min(lum(a), lum(b));
  return (hi + 0.05) / (lo + 0.05);
}

/// A faded color as it looks over the paper behind it.
Color _opaque(Color c) => c.a == 1 ? c : Color.alphaBlend(c, ToyColors.sunny.paper);

RallyCarView _car(String id, int place, SlotKind kind) => RallyCarView(
  id: id,
  x: 3.5,
  y: 2.5,
  heading: 0,
  speed: 0,
  driftTier: 0,
  boostRemaining: 0,
  progress: 0,
  lap: 0,
  place: place,
  kind: kind,
);

void main() {
  // Both boards (L3b-5, T6): the pills and toasts sit over the day board and the night board.
  for (final board in ToyTime.values) {
    testWidgets('every text, swatch and badge in the HUD, toasts and countdown has 4.5:1 on the ${board.name} board', (
      tester,
    ) async {
      tester.view.physicalSize = _tv;
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      // One car in each of the six player colors, so each swatch is measured, and one with no look.
      final looks = {
        for (var slot = ToyCharacter.firstSlot; slot <= ToyCharacter.lastSlot; slot++)
          'c$slot': RallyCarLook(body: ToyColors.sunny.player(slot)),
      };
      final view = RallyView(
        track: RallyTrack.loopA,
        time: 12,
        cars: [
          for (var slot = ToyCharacter.firstSlot; slot <= ToyCharacter.lastSlot; slot++)
            _car('c$slot', slot, SlotKind.phone),
          _car('ghost', 7, SlotKind.phone),
        ],
      );
      final countdown = RallyView(
        track: RallyTrack.loopA,
        time: 0,
        cars: const [],
        phase: RallyPhase.countdown,
        countdownRemaining: 2.5,
      );
      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: ToyBoardTime(
            time: board,
            child: ToyLookScope(
              look: ToyLook.build(palette: ToyPalette.sunny, tv: true),
              child: SizedBox.fromSize(
                size: _tv,
                child: Stack(
                  children: [
                    RallyHud(view: view, looks: looks, roster: const {'c1': 'A', 'ghost': 'G'}),
                    const RallyToastLayer(
                      toasts: [RallyToast(text: 'Last call!', color: Color(0xFF8A8A8A), ttl: 2)],
                    ),
                    RallyCountdownBanner(view: countdown),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
      final pairs = <String, (Color, Color)>{};
      // Text on the nearest filled box around it.
      for (final element in find.byType(Text).evaluate()) {
        final text = element.widget as Text;
        final fill = find.ancestor(of: find.byWidget(text), matching: find.byType(Container));
        Color? bg;
        for (final c in fill.evaluate()) {
          final d = (c.widget as Container).decoration;
          if (d is BoxDecoration && d.color != null) {
            bg = d.color;
            break;
          }
        }
        final fg = text.style?.color;
        expect(bg, isNotNull, reason: 'text "${text.data}" has no filled box');
        expect(fg, isNotNull, reason: 'text "${text.data}" has no color');
        pairs['text "${text.data}"'] = (_opaque(fg!), _opaque(bg!));
      }
      // A swatch (round fill) against the ink edge drawn around it.
      var swatches = 0;
      for (final element in find.byType(Container).evaluate()) {
        final d = (element.widget as Container).decoration;
        if (d is BoxDecoration && d.shape == BoxShape.circle && d.color != null && d.border is Border) {
          swatches++;
          pairs['swatch ${d.color}'] = (_opaque(d.color!), _opaque((d.border! as Border).top.color));
        }
      }
      // The pill and row fills against their ink edges.
      for (final element in find.byType(Container).evaluate()) {
        final d = (element.widget as Container).decoration;
        if (d is BoxDecoration && d.shape == BoxShape.rectangle && d.color != null && d.border is Border) {
          pairs['pill ${element.hashCode}'] = (_opaque(d.color!), _opaque((d.border! as Border).top.color));
        }
      }
      expect(swatches, greaterThanOrEqualTo(6 + 1 + 1), reason: 'six player colors, the fallback, one toast');
      expect(pairs.length, greaterThan(20));
      for (final MapEntry(key: name, value: (fg, bg)) in pairs.entries) {
        expect(
          _ratio(fg, bg),
          greaterThanOrEqualTo(_floor),
          reason: '$name is ${_ratio(fg, bg).toStringAsFixed(2)}:1 on $bg',
        );
      }
    });
  }
}
