import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/src/ui/city_face.dart';
import 'package:party_host/src/ui/host_home_chips.dart';
import 'package:party_host/src/ui/map_shop/map_shop_cards.dart' show railSmallTextPx;

import 'support/all_looks.dart';

/// The rank chips of the host phone's home (map-home B8, P3) at the small phone sizes with eight long names: the text keeps
/// its size (the project's 14.5 pt floor) and the names end in an ellipsis; the block does not shrink to fit (it did, to about
/// 70% at 640x360, which put the text near 10 pt).

const _longNames = [
  'Alexandrina the Great',
  'Bartholomew Junior',
  'Cornelius Featherstone',
  'Dorothea Whitmore',
  'Evangeline Rosewood',
  'Fitzgerald Montague',
  'Genevieve Ashworth',
  'Hortensia Blackwell',
];

List<HostHomeChip> _chips(int count) => [
  for (var i = 0; i < count; i++)
    (
      id: 'p${i + 1}',
      rank: i + 1,
      name: _longNames[i],
      tilesToGo: 12 - i,
      seat: i,
      bolts: i,
      isLocked: i.isEven ? true : null,
    ),
];

Future<void> _pump(WidgetTester tester, Size size, List<HostHomeChip> chips, {String? reason}) async {
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetDevicePixelRatio);
  await pumpHostLook(
    tester,
    HostLook.menu,
    size: size,
    screen: Stack(
      children: [
        Positioned.fill(
          child: HostRankChips(chips: chips, isFinal: false, reason: reason),
        ),
      ],
    ),
  );
  await tester.pump();
}

/// How much the paint of [finder] is scaled up or down by the widgets above it: 1 when nothing scales it.
double _scaleOf(WidgetTester tester, Finder finder) =>
    tester.renderObject<RenderBox>(finder).getTransformTo(null).entry(0, 0);

void main() {
  for (final (label, size) in [('640x360', const Size(640, 360)), ('800x360', const Size(800, 360))]) {
    testWidgets('$label, eight long names: one line each, no name text, floors kept, no overflow', (tester) async {
      await _pump(tester, size, _chips(8), reason: 'Closest to the Plaza leads');
      final chips = find.byKey(const Key('hostHomeChips'));
      for (var i = 1; i <= 8; i++) {
        expect(find.byKey(Key('hostHomeName-p$i')), findsNothing, reason: 'the face is the name');
        final face = tester.widget<CityFace>(
          find.descendant(of: find.byKey(Key('hostHomeChip-p$i')), matching: find.byType(CityFace)),
        );
        expect(face.seat, i - 1, reason: 'the face is the player\'s own seat');
        expect(face.name, _longNames[i - 1], reason: 'the name stays as the semantics label');
        expect(face.size, greaterThanOrEqualTo(28), reason: 'phone face floor');
        final icons = find.descendant(of: find.byKey(Key('hostHomeChip-p$i')), matching: find.byType(CityStatusIcon));
        expect(icons, findsWidgets);
        for (final e in icons.evaluate()) {
          expect((e.widget as CityStatusIcon).size, greaterThanOrEqualTo(18), reason: 'phone icon floor');
        }
      }
      expect(
        find.descendant(of: chips, matching: find.textContaining('to go')),
        findsNothing,
        reason: 'no "to go" words',
      );
      final texts = find.descendant(of: chips, matching: find.byType(Text));
      expect(texts, findsWidgets, reason: 'the chips show text to check');
      for (final element in texts.evaluate()) {
        final text = element.widget as Text;
        expect(text.style?.fontSize, greaterThanOrEqualTo(railSmallTextPx), reason: '"${text.data}" at the floor');
        expect(_scaleOf(tester, find.byWidget(text)), closeTo(1, 0.001), reason: '"${text.data}" is not scaled');
      }
      expect(tester.takeException(), isNull, reason: 'no overflow');
    });

    testWidgets('$label, eight long names: the block stays between the name pill and the rail', (tester) async {
      await _pump(tester, size, _chips(8));
      final compact = size.width < 700;
      final rect = tester.getRect(find.byKey(const Key('hostHomeChips')));
      expect(
        rect.left,
        greaterThanOrEqualTo(compact ? 224 : 240),
        reason: 'clear of the name pill and the zoom button',
      );
      expect(
        rect.bottom,
        lessThan(size.height * 0.8),
        reason: 'the block leaves the lower part of the map and its buttons',
      );
      expect(rect.right, lessThanOrEqualTo(size.width - (compact ? 116 + 16 : 104 + 8)), reason: 'clear of the rail');
    });
  }

  testWidgets('a chip shows the star count, the Bolts count and the lock state', (tester) async {
    await _pump(tester, const Size(852, 393), [
      (id: 'p1', rank: 1, name: 'Sam', tilesToGo: 4, seat: 2, bolts: 3, isLocked: true),
      (id: 'p2', rank: 2, name: 'Ana', tilesToGo: 5, seat: 0, bolts: 1, isLocked: false),
    ]);
    expect(find.text('4'), findsOneWidget);
    expect(find.text('3'), findsOneWidget);
    expect(find.text('Sam'), findsNothing);
    final p1 = find.byKey(const Key('hostHomeChip-p1'));
    final p2 = find.byKey(const Key('hostHomeChip-p2'));
    expect(tester.widget<CityFace>(find.descendant(of: p1, matching: find.byType(CityFace))).seat, 2);
    CityStatusIconKind? kindOf(Finder chip, CityStatusIconKind k) => find
        .descendant(of: chip, matching: find.byType(CityStatusIcon))
        .evaluate()
        .map((e) => (e.widget as CityStatusIcon).kind)
        .where((x) => x == k)
        .firstOrNull;
    expect(kindOf(p1, CityStatusIconKind.check), CityStatusIconKind.check);
    expect(kindOf(p2, CityStatusIconKind.hourglass), CityStatusIconKind.hourglass);
  });
}
