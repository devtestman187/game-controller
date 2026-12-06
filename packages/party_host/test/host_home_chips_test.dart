import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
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
  for (var i = 0; i < count; i++) (id: 'p${i + 1}', rank: i + 1, name: _longNames[i], tilesToGo: 12 - i),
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
  for (final (label, size) in [('640x360', const Size(640, 360)), ('852x393', const Size(852, 393))]) {
    testWidgets('$label, eight long names: the text is not scaled down and the names are ellipsized', (tester) async {
      await _pump(tester, size, _chips(8), reason: 'Closest to the Plaza leads');
      final texts = find.descendant(of: find.byKey(const Key('hostHomeChips')), matching: find.byType(Text));
      expect(texts, findsWidgets);
      for (final element in texts.evaluate()) {
        final text = element.widget as Text;
        final shown = text.data ?? '';
        expect(
          text.style?.fontSize,
          greaterThanOrEqualTo(railSmallTextPx),
          reason: '"$shown" is set at the floor or more',
        );
        expect(_scaleOf(tester, find.byWidget(text)), closeTo(1, 0.001), reason: '"$shown" is drawn at its set size');
      }
      var cut = 0;
      for (var i = 1; i <= 8; i++) {
        final name = find.byKey(Key('hostHomeName-p$i'));
        expect(name, findsOneWidget);
        if (tester.renderObject<RenderParagraph>(name).didExceedMaxLines) cut++;
        // The tiles to go beside it stay whole: the chip's row does not overflow.
      }
      expect(cut, greaterThan(0), reason: 'a long name ends in an ellipsis rather than shrinking the chip');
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

  testWidgets('with short names the chips stay as wide as they are drawn today', (tester) async {
    await _pump(tester, const Size(852, 393), [
      (id: 'p1', rank: 1, name: 'Sam', tilesToGo: 4),
      (id: 'p2', rank: 2, name: 'Ana', tilesToGo: 5),
    ]);
    expect(tester.renderObject<RenderParagraph>(find.byKey(const Key('hostHomeName-p1'))).didExceedMaxLines, isFalse);
    expect(find.text('Sam'), findsOneWidget);
    expect(find.text('4 to go'), findsOneWidget);
    expect(_scaleOf(tester, find.text('Sam')), closeTo(1, 0.001));
  });
}
