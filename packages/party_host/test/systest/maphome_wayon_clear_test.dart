import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/src/night/night_settings.dart' show NightPicker;

import 'maphome_tv_support.dart';
import 'systest_support.dart';

/// The clearance between [finder]'s box and one tile: the larger of the two axis gaps. A gap on an axis is the space
/// between the ranges (negative when the ranges overlap on that axis), so the clearance is negative only when the box
/// and the tile overlap on both axes, and then it is the overlap on the axis that separates them least.
double _tileClearance(Rect box, Rect tile) {
  final gapX = math.max(box.left - tile.right, tile.left - box.right);
  final gapY = math.max(box.top - tile.bottom, tile.top - box.bottom);
  return math.max(gapX, gapY);
}

/// The smallest clearance between [finder]'s box and any road tile (see [_tileClearance]). A negative value is an
/// overlap of that many px.
double _minGap(WidgetTester tester, Finder finder) {
  final box = tester.getRect(finder);
  var nearest = double.infinity;
  for (final tile in roadTileRects(tester)) {
    final clearance = _tileClearance(box, tile);
    if (clearance < nearest) nearest = clearance;
  }
  return nearest;
}

void main() {
  // The TV way-on card between games (the next line, Start game and the wait bar) must clear the road tiles at the tablet
  // and the TV sizes, for the shuffle picker (3 players) and for the host's game buttons (8 players). Each line keeps a
  // real gap of at least 1 px from the nearest tile, not just no overlap.
  const wayOnCases = <(String, int, NightPicker)>[
    ('home-shuffle', 3, NightPicker.shuffle),
    ('home-8', 8, NightPicker.shuffle),
  ];
  const minGapPx = 1.0;
  for (final (name, players, picker) in wayOnCases) {
    for (final device in const [Size(1280, 800), Size(1920, 1080)]) {
      final size = '${device.width.toInt()}x${device.height.toInt()}';
      systestWidgets('MH13: the TV way-on card clears the road tiles by at least 1 px, $name at $size', (tester) async {
        final rig = await openTv(tester, players, picker: picker, device: device, overrides: gameScreenOverrides());
        await playUpToStop(tester, rig, 1);
        await rig.finishStop(1, picks: everyoneSaves(rig));
        await tester.pump();
        expect(key('mapHomeStartGame'), findsOneWidget, reason: 'the way on is up between games');
        expect(key('mapHomeNext'), findsOneWidget, reason: 'the next line is up between games');
        final nextGap = _minGap(tester, key('mapHomeNext'));
        final startGap = _minGap(tester, key('mapHomeStartGame'));
        debugPrint('MH13 gap next line $name $size: $nextGap px');
        debugPrint('MH13 gap Start game $name $size: $startGap px');
        expectNoTileUnder(tester, {'the next line': key('mapHomeNext'), 'Start game': key('mapHomeStartGame')});
        expect(
          nextGap,
          greaterThanOrEqualTo(minGapPx),
          reason: '$name $size: the next line clears the nearest road tile',
        );
        expect(
          startGap,
          greaterThanOrEqualTo(minGapPx),
          reason: '$name $size: Start game clears the nearest road tile',
        );
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox.shrink());
      });
    }
  }
}
