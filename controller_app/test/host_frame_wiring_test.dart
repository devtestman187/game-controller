import 'dart:math' as math;

import 'package:controller/src/layout_corner.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/party_host.dart' as party;

import 'support/host_app.dart';
import 'support/pump_app.dart';
import 'support/test_font.dart';

/// The frame [party.HostFrame] draws for [screen]: `s = min(W/960, H/540)` and
/// the frame that follows, which is what the gate's `MediaQuery` gives it
/// (host_frame.dart works them out from the size alone). There is no bar, so
/// the frame starts at the screen's top.
(double, Size) frameAt(Size screen) {
  final scale = math.min(screen.width / 960, screen.height / 540);
  return (scale, Size(screen.width / scale, screen.height / scale));
}

void main() {
  setUpAll(loadHostFonts);
  setUpAll(loadPuzzles);

  for (final screen in const [Size(852, 393), Size(640, 360)]) {
    testWidgets('the picker is in the frame, which starts at the top at ${screen.width.toInt()}x'
        '${screen.height.toInt()}', (tester) async {
      await pumpHostApp(tester, screen: screen);
      final host = await enterHostMode(tester);
      await settle(tester);

      // The picker is inside a frame, and it is the frame the bar leaves.
      final picker = find.byType(party.GamesScreen);
      final info = find.ancestor(of: picker, matching: find.byType(party.HostFrameInfo));
      expect(info, findsOneWidget);
      final (scale, frame) = frameAt(screen);
      final data = tester.widget<party.HostFrameInfo>(info);
      expect(data.scale, closeTo(scale, 1e-9));
      expect(data.frame.width, closeTo(frame.width, 1e-9));
      expect(data.frame.height, closeTo(540, 1e-9), reason: 'the frame is 960x540-shaped: 540 high');
      expect(data.extraW, closeTo(frame.width - 960, 1e-9), reason: 'the frame is the screen, scaled');
      if (screen.width / screen.height > 16 / 9) {
        expect(data.extraW, greaterThan(0), reason: 'a phone host is wider than 16:9 in this frame');
      } else {
        expect(
          data.extraW,
          closeTo(0, 1e-9),
          reason: 'a 16:9 screen (640x360) has no extra width once the bar is gone',
        );
      }

      // The frame's rect covers the whole screen from its top-left corner.
      final frameRect = tester.getRect(find.byType(party.HostFrame));
      expect(frameRect.left, closeTo(0, 1e-6));
      expect(frameRect.top, closeTo(0, 1e-6));
      expect(frameRect.width, closeTo(screen.width, 1e-6));
      expect(frameRect.height, closeTo(screen.height, 1e-6));
      expect(tester.getRect(picker).size, frameRect.size, reason: 'the picker fills the frame');

      // The picker's header starts at the frame's top and is 64 frame px tall,
      // drawn at the frame's scale.
      final header = find.descendant(of: picker, matching: find.byKey(const Key('hostTitleBar')));
      expect(tester.getRect(header).top, closeTo(0, 1e-6));
      expect(tester.getRect(header).height, closeTo(64 * scale, 1e-6));

      // The bar strip is gone: nothing is drawn over the frame's top.
      expect(find.byKey(const Key('hostFrameBarStrip')), findsNothing);

      await tester.runAsync(host.dispose);
    });
  }

  testWidgets('the Connect screen is not in the frame', (tester) async {
    await pumpApp(tester);
    expect(find.byType(party.HostFrameInfo), findsNothing);
    expect(find.byType(party.HostFrame), findsNothing);
  });

  testWidgets('a joined phone is not in the frame', (tester) async {
    await pumpApp(tester, paired: true);
    expect(find.byType(party.HostFrameInfo), findsNothing);
    expect(find.byType(party.HostFrame), findsNothing);
  });

  testWidgets('a "Play on this phone" round keeps its pad exactly where it was', (tester) async {
    await pumpHostApp(tester);
    final host = await soloRound(tester);

    final face = find.byKey(const Key('faceButtons'));
    final dpad = find.byKey(const Key('dpad'));
    // Pause is in the floating corner over the round, not on the pad.
    final pause = find.byKey(const Key('floatingPause'));
    // The pad's rects recorded by this same pump before the frame was wired
    // (M16 phonehost2 wph): the frame's 0.63148 scale never reaches them.
    expect(tester.getRect(face), const Rect.fromLTRB(509, 57, 828, 376));
    expect(tester.getRect(dpad), const Rect.fromLTRB(24, 57, 343, 376));
    expect(tester.getRect(pause), const Rect.fromLTRB(738, 4, 788, 54));
    // The face square starts 3 px under the corner's bottom (54): clear of it, not moved into it.
    final corner = cornerRect(const Size(852, 393));
    expect(tester.getRect(face).overlaps(corner), isFalse, reason: 'the face square keeps out of the corner');
    for (final pad in [face, dpad, pause]) {
      expect(find.ancestor(of: pad, matching: find.byType(party.HostFrameInfo)), findsNothing);
    }

    await tester.runAsync(host.dispose);
  });
}
