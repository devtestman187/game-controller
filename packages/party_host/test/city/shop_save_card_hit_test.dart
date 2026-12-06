import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/all_looks.dart';
import '../support/countdown_rig.dart';

/// Where the shared rail's Save card stands at 960x600 in the menu look with a seated host player: whether it is inside
/// the card list's scroll viewport, and whether a tap at its center reaches it and not the Lock in button (the old
/// panel clipped the card; the rail does not).
const _tabletFrame = Size(960, 600);

/// Whether a hit test at [at] reaches the render object of [target].
bool _hits(WidgetTester tester, Offset at, Finder target) {
  final object = tester.renderObject(target);
  return tester.hitTestOnBinding(at).path.any((entry) => entry.target == object);
}

void main() {
  testWidgets('the rail\'s Save card is inside the card list and not overlapped: a tap at its center reaches the card '
      'and not Lock in', (tester) async {
    final rig = await mountCountdown(tester, device: _tabletFrame, look: HostLook.menu, host: HostSeat.phone);
    final card = find.byKey(const Key('railSave'));
    final lock = find.byKey(const Key('railLock'));
    final list = find
        .descendant(of: find.byKey(const Key('mapShopRail')), matching: find.byType(SingleChildScrollView))
        .first;
    final lockRect = tester.getRect(lock);

    final before = tester.getRect(card);
    final viewport = tester.getRect(list);
    final centerInside = viewport.contains(before.center);
    final why = 'card $before, viewport $viewport, Lock in $lockRect';
    // (a) The measured fact: on the rail the card's center is already inside the scroll viewport (the old panel clipped it).
    expect(centerInside, isTrue, reason: 'a: the Save card center is outside the card list viewport: $why');

    // (b) After ensureVisible, a tap at the card's center reaches the card, not the Lock in button.
    await tester.ensureVisible(card);
    await tester.pump();
    final seen = tester.getRect(card);
    expect(viewport.contains(seen.center), isTrue, reason: 'b: scrolled, the card center is in the viewport: $why');
    expect(_hits(tester, seen.center, card), isTrue, reason: 'b: a tap at $seen reaches the Save card: $why');
    expect(_hits(tester, seen.center, lock), isFalse, reason: 'b: a tap at $seen reaches Lock in: $why');
    await rig.unmount(tester);
  });
}
