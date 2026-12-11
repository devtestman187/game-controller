import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/src/city/gate_round.dart' show gateRivals;

import '../support/toy_fonts.dart';
import '../systest/maphome_tv_support.dart';
import '../systest/systest_support.dart' show systestWidgets;

/// The bridge-pick banner is a tall picture card (the v2 mockups): the picker's face (about 55-60% of the card's
/// height), an arrow, and a bridge with a red x badge on its corner, with no words, standing clear of every player row.
/// The floors are docs/kid-readability.md written out as literals: TV face 4% and icon 2.5% of the screen height, phone
/// face 28 px and icon 18 px.

typedef _Case = ({Size device, int players, double face, double icon});

const _cases = <_Case>[
  (device: Size(1920, 1080), players: 8, face: 43.2, icon: 27),
  (device: Size(1280, 800), players: 4, face: 32, icon: 20),
  (device: Size(1280, 800), players: 8, face: 32, icon: 20),
  (device: Size(800, 360), players: 4, face: 28, icon: 18),
  (device: Size(800, 360), players: 8, face: 28, icon: 18),
  (device: Size(640, 360), players: 4, face: 28, icon: 18),
  (device: Size(640, 360), players: 8, face: 28, icon: 18),
];

/// The on-screen size of [finder]: the host frame scales its children, so the local size is not enough.
Size _size(WidgetTester tester, Finder finder) => tester.getRect(finder).size;

void _expectParts(WidgetTester tester, _Case c, {required bool placed, required String when}) {
  // The card itself: the banner's box may be wider than the card, which stands at its lower right.
  final card = tester.getRect(key('gateBannerCard'));
  expect(key('gateBannerFace'), findsOneWidget, reason: '$when: the face');
  expect(key('gateBannerBridge'), findsOneWidget, reason: '$when: the bridge');
  expect(key('gateBannerX'), findsOneWidget, reason: '$when: the red x on the bridge');
  expect(key('gateBannerArrow'), placed ? findsNothing : findsOneWidget, reason: '$when: the arrow');
  expect(
    find.descendant(of: key('gateBanner'), matching: find.byType(Text)),
    findsNothing,
    reason: '$when: no text',
  );

  final face = _size(tester, key('gateBannerFace'));
  expect(face.width, greaterThanOrEqualTo(c.face - 0.01), reason: '$when: face floor');
  final share = face.height / card.height;
  expect(share, inInclusiveRange(0.5, 0.65), reason: '$when: the face is 55-60% of the card height, was $share');
  for (final name in ['gateBannerBridge', 'gateBannerX', if (!placed) 'gateBannerArrow']) {
    final s = _size(tester, key(name));
    expect(s.width, greaterThanOrEqualTo(c.icon - 0.01), reason: '$when: $name width');
    expect(s.height, greaterThanOrEqualTo(c.icon - 0.01), reason: '$when: $name height');
  }
  // The x is on the bridge's corner: its center lies inside the bridge's box.
  expect(tester.getRect(key('gateBannerBridge')).contains(tester.getCenter(key('gateBannerX'))), isTrue);
  final screen = Offset.zero & c.device;
  expect(
    card.left >= -0.5 && card.top >= -0.5 && card.right <= c.device.width + 0.5 && card.bottom <= c.device.height + 0.5,
    isTrue,
    reason: '$when: the card $card is not inside the screen $screen',
  );
  for (final line in anyMapHomeLine.evaluate()) {
    final rect = tester.getRect(find.byElementPredicate((e) => e == line));
    expect(card.overlaps(rect), isFalse, reason: '$when: the card $card meets a row $rect');
  }
  if (c.device.width > 1000) expectNoTileUnder(tester, {'the card ($when)': key('gateBannerCard')});
}

void main() {
  setUpAll(loadLookFonts);
  setUpAll(loadMaterialIcons);

  for (final c in _cases) {
    final name = '${c.device.width.toInt()}x${c.device.height.toInt()}, ${c.players} players';
    systestWidgets('the bridge-pick card has the face, arrow and bridge with its x, clear of the rows, at $name', (
      tester,
    ) async {
      final rig = await openTv(tester, c.players, device: c.device);
      final seats = rig.seats;
      for (var game = 1; game <= 2; game++) {
        await playGame(rig, game);
        await rig.finishStop(game, picks: everyoneSaves(rig));
      }
      await rig.play(rig.solo({for (final (i, id) in seats.indexed) id: seats.length - i}));
      await tester.pump();
      expect(key('gateBanner'), findsOneWidget, reason: 'who picks the gate');
      _expectParts(tester, c, placed: false, when: 'pick, $name');

      await rig.gatePick(seats.first, gateRivals(rig.night, seats.first).first);
      await tester.pump(const Duration(seconds: 1));
      expect(key('gateBanner'), findsOneWidget, reason: 'where the gate went');
      _expectParts(tester, c, placed: true, when: 'placed, $name');
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }
}
