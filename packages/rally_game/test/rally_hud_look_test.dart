import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rally_game/rally_game.dart';
import 'package:toy_look/toy_look.dart';

import 'rally_look_fonts.dart';

/// RallyHudLook (race bar S3a): the app tells the phone HUD whether to draw at all (`hidden`, at the results) and how much
/// of the bar's and the message's paper shows through (`opacity`). Only the two backgrounds fade; the text, the gold place
/// chip, the bolt and the drift fill stay fully opaque.

RallyView _view() {
  final slots = [for (var i = 1; i <= 4; i++) RallySlot('p$i', SlotKind.phone)];
  return RallySim(track: RallyTrack.loopA, slots: slots).view;
}

const _size = Size(844, 390);

Future<ToyLook> _pump(WidgetTester tester, {RallyHudLook? look}) async {
  tester.view.physicalSize = _size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  final toy = ToyLook.build(palette: ToyPalette.sunny, tv: false);
  Widget hud = RallyPhoneHud(
    view: _view(),
    ownId: 'p3',
    looks: const {},
    toasts: const [RallyToast(text: 'Last call!', color: Color(0xFF8A8A8A), ttl: 2.0, kind: RallyToastKind.lastCall)],
  );
  if (look != null) {
    hud = RallyHudLook(opacity: look.opacity, hidden: look.hidden, child: hud);
  }
  await tester.pumpWidget(
    Directionality(
      textDirection: TextDirection.ltr,
      child: ToyLookScope(
        look: toy,
        child: SizedBox.fromSize(size: _size, child: hud),
      ),
    ),
  );
  await tester.pump(const Duration(milliseconds: 50));
  return toy;
}

Color _fill(WidgetTester tester, Finder f) => ((tester.widget<Container>(f)).decoration! as BoxDecoration).color!;

void main() {
  setUpAll(loadLookFonts);

  testWidgets('with no RallyHudLook above it the bar is drawn, fully opaque', (tester) async {
    final toy = await _pump(tester);
    expect(find.byKey(const ValueKey('phone-race-bar')), findsOneWidget);
    expect(_fill(tester, find.byKey(const ValueKey('phone-race-bar'))), toy.colors.paper);
  });

  testWidgets('hidden builds nothing: no bar, no message, no map', (tester) async {
    await _pump(tester, look: const RallyHudLook(hidden: true, child: SizedBox()));
    expect(find.byKey(const ValueKey('phone-race-bar')), findsNothing);
    expect(find.byKey(const ValueKey('toast-0')), findsNothing);
    expect(find.byKey(const ValueKey('phone-minimap')), findsNothing);
    expect(find.byKey(const ValueKey('phone-lap')), findsNothing);
  });

  testWidgets('not hidden at opacity 1.0 draws the bar as before', (tester) async {
    final toy = await _pump(tester, look: const RallyHudLook(child: SizedBox()));
    expect(find.byKey(const ValueKey('phone-race-bar')), findsOneWidget);
    expect(_fill(tester, find.byKey(const ValueKey('phone-race-bar'))), toy.colors.paper);
  });

  testWidgets('opacity 0.5 fades only the bar and message backgrounds', (tester) async {
    final toy = await _pump(tester, look: const RallyHudLook(opacity: 0.5, child: SizedBox()));
    // The two backgrounds: the paper at half alpha (the paper itself is opaque, a literal 0.5 here).
    expect(toy.colors.paper.a, 1.0);
    expect(_fill(tester, find.byKey(const ValueKey('phone-race-bar'))).a, closeTo(0.5, 0.01), reason: 'bar background');
    final toastPill = find.descendant(of: find.byKey(const ValueKey('toast-0')), matching: find.byType(Container));
    final pillFill = ((tester.widget<Container>(toastPill.first)).decoration! as BoxDecoration).color!;
    expect(pillFill.a, closeTo(0.5, 0.01), reason: 'message background');
    // The colour itself is the paper's, only the alpha changes.
    expect(
      _fill(tester, find.byKey(const ValueKey('phone-race-bar'))).toARGB32() & 0xFFFFFF,
      toy.colors.paper.toARGB32() & 0xFFFFFF,
    );

    // Everything else stays fully opaque: text ink, the gold place chip, the bolt's ink, the drift track and fill.
    for (final key in ['phone-lap', 'phone-place', 'phone-bolts']) {
      expect(tester.widget<Text>(find.byKey(ValueKey(key))).style!.color!.a, 1.0, reason: '$key text');
    }
    expect(_fill(tester, find.byKey(const ValueKey('phone-place-pill'))).a, 1.0, reason: 'gold chip');
    final bolt = find.descendant(of: find.byKey(const ValueKey('phone-bolt')), matching: find.byType(CustomPaint));
    expect(bolt, findsWidgets);
    final track = tester.widget<DecoratedBox>(find.byKey(const ValueKey('statusProgress'))).decoration as BoxDecoration;
    expect(track.color!.a, 1.0, reason: 'drift track');
    final fill = tester.widget<ColoredBox>(
      find.descendant(of: find.byKey(const ValueKey('statusProgress')), matching: find.byType(ColoredBox)),
    );
    expect(fill.color.a, 1.0, reason: 'drift fill');
    // No widget Opacity layer fades the bar's contents.
    expect(
      find.ancestor(of: find.byKey(const ValueKey('phone-lap')), matching: find.byType(Opacity)),
      findsNothing,
      reason: 'a whole-widget fade would fade the text',
    );
  });
}
