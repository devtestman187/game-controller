import 'package:controller/src/gyro.dart';
import 'package:controller/src/layout.dart';
import 'package:controller/src/layout_corner.dart';
import 'package:controller/src/ui/joined_view.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

// The halves split (split_halves.dart) is for a landscape phone only. The host phone's race (host_overrides.dart,
// _hostPadRects and _hostHudRects) and a joined phone (joined_view.dart) both hand the split to leftPadRects and
// rightPadRects, and the pad view calls halvesSplitPads. On a portrait screen each must give the side-by-side pad
// whether the split is on or off.
void main() {
  const portrait = [Size(390, 844), Size(360, 640)];
  const landscape = Size(844, 390);

  group('the halves split never applies in portrait (7-6)', () {
    for (final box in portrait) {
      final name = '${box.width.toInt()}x${box.height.toInt()}';

      test('halvesSplitPads is null at $name', () {
        expect(halvesSplitPads(box), isNull, reason: 'a screen that is not landscape is not split');
      });

      test('the left pad rects ignore the split at $name', () {
        final split = leftPadRects(box, mode: PadMode.halves, mm: phonePxPerMm, split: true);
        final whole = leftPadRects(box, mode: PadMode.halves, mm: phonePxPerMm);
        expect(split, whole, reason: 'a portrait halves pad is the one pad, as without the split');
        expect(split, hasLength(1), reason: 'one halves area, not one per half');
      });

      test('the right pad rects ignore the split at $name', () {
        final split = rightPadRects(box, mode: PadMode.halves, mm: phonePxPerMm, split: true);
        final whole = rightPadRects(box, mode: PadMode.halves, mm: phonePxPerMm);
        expect(split, whole, reason: 'a portrait screen keeps the face square, as without the split');
      });
    }

    test('the same rects do split in landscape, so the portrait checks can fail', () {
      expect(halvesSplitPads(landscape), isNotNull);
      final split = leftPadRects(landscape, mode: PadMode.halves, mm: phonePxPerMm, split: true);
      expect(split, hasLength(2), reason: 'a left and a right half at the two edges');
    });
  });
}
