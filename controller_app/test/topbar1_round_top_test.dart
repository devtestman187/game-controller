import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/party_host.dart' as party;
import 'package:protocol/protocol.dart';
import 'package:test_game/test_game.dart';

import 'support/joined.dart';
import 'support/pump_app.dart';
import 'support/test_font.dart';

/// topbar1 Part B fix round 1, item 3: the top of a joined phone's round. The round strip stands at the left and ends
/// before the status pill and the corner, and nothing else spans the screen's width behind it: the Arena's own counters
/// bar (which the phone's strip, pill and corner replace) is not drawn over the sky there.
const _screens = [('852x393', Size(852, 393)), ('640x360', Size(640, 360)), ('568x320', Size(568, 320))];

/// The pixel at [at] of what is on screen, as the screen's [size] picture.
Future<Color> _pixel(WidgetTester tester, Size size, Offset at) async {
  final layer = tester.binding.renderViews.first.debugLayer! as OffsetLayer;
  late Color color;
  await tester.runAsync(() async {
    final image = await layer.toImage(Offset.zero & size);
    final bytes = (await image.toByteData())!;
    final i = ((at.dy.floor() * image.width) + at.dx.floor()) * 4;
    color = Color.fromARGB(bytes.getUint8(i + 3), bytes.getUint8(i), bytes.getUint8(i + 1), bytes.getUint8(i + 2));
  });
  return color;
}

void main() {
  setUpAll(loadHostFonts);
  setUpAll(loadIconFont);

  for (final (name, screen) in _screens) {
    testWidgets('round top at $name: no full-width band behind the strip', (tester) async {
      final app = await pumpApp(tester, paired: true, screen: screen);
      app.client.emit(connected);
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
      app.client.viewFrame(FrameMessage(n: 1, atMs: 2000, snapshot: arena.toJson(), timeLeftMs: 42000));
      await settle(tester);

      final strip = tester.getRect(find.byKey(const Key('roundStrip')));
      final corner = tester.getRect(find.byKey(const Key('floatingCorner')));
      expect(strip.right, lessThan(corner.left), reason: 'the strip ends left of the corner');

      // Between the strip's end and the corner, in the rows above the field's own drawing: sky, not paper.
      final paper = party.ToyLookScope.of(tester.element(find.byKey(const Key('roundStrip')))).colors.paper;
      final x = (strip.right + corner.left) / 2;
      for (final y in [2.0, 10.0, 18.0]) {
        final color = await _pixel(tester, screen, Offset(x, y));
        expect(color, isNot(paper), reason: 'a paper band is drawn at ($x, $y) at $name');
      }
    });
  }
}
