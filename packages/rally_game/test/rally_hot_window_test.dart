import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:rally_game/rally_game.dart';

import 'rally_hot_measure_support.dart';
import 'rally_light_record_support.dart';

/// Lighting standard T5 (docs/design/lighting.md): the worst 2x2-tile window, halos included, stays within the caps.
/// City enforces it as a hot-pixel share on its rendered board; Rally does the same on the rendered night race board
/// at normal detail with the lamp pools and the glow halos drawn. A point is hot when every channel is over 230. The
/// caps are the standard's literals: hot share at most 0.02, worst 2x2-tile window share at most 0.08.

/// The night race board at normal detail, pools and halos drawn, as straight RGBA, with its stage.
Future<(Uint8List, RallyStage)> _nightBoard(WidgetTester tester) async {
  final view = demoView(0);
  final pools = RallyLightPools();
  addTearDown(pools.dispose);
  await tester.runAsync(() => pools.update(rallyScenery(view.track)));
  final painter = demoPainter(view, detail: RallyDetail.normal, pools: pools);
  final stage = painter.stageFor(recordSize);
  final bytes = await tester.runAsync(() => rasterBytes(recordSize, (canvas) => painter.paint(canvas, recordSize)));
  return (bytes!, stage);
}

void main() {
  testWidgets('night race board at normal detail: hot share and worst 2x2-tile window stay within the caps', (
    tester,
  ) async {
    final (rgba, stage) = await _nightBoard(tester);
    final perTile = hotPerTile(rgba, recordSize.width.toInt(), recordSize.height.toInt(), stage);
    final share = hotShare(perTile);
    final window = worstWindowShare(perTile);
    // The numbers are printed so a report can quote them.
    // ignore: avoid_print
    print('rally night board: hot share ${share.toStringAsFixed(5)}, worst 2x2 window ${window.toStringAsFixed(5)}');
    final coverage = sampleCoverage(rgba, recordSize.width.toInt(), recordSize.height.toInt(), stage);
    expect(
      paintedFloorHolds(coverage),
      isTrue,
      reason:
          'more than half of the samples must land on painted board: ${coverage.painted} of ${coverage.sampled} '
          'painted, ${coverage.onRaster} on the raster',
    );
    expect(share, lessThanOrEqualTo(hotShareCap), reason: 'points with every channel over 230, share of the board');
    expect(window, lessThanOrEqualTo(hotWindowCap), reason: 'worst 2 by 2 tile window');
  });

  test('the floor itself: an unpainted board fails it', () {
    final stage = RallyStage.fit(const ui.Size(960, 540));
    final empty = Uint8List(960 * 540 * 4);
    final coverage = sampleCoverage(empty, 960, 540, stage);
    expect(coverage.onRaster, coverage.sampled, reason: 'every sample lands on the 960 by 540 raster');
    expect(paintedFloorHolds(coverage), isFalse, reason: 'an all-transparent board must not pass the floor');
  });

  test('the raster bound: a fully painted board with under 90 percent of its samples on the raster fails the floor', () {
    final stage = RallyStage.fit(const ui.Size(960, 540));
    final small = Uint8List(720 * 405 * 4)..fillRange(0, 720 * 405 * 4, 255);
    final coverage = sampleCoverage(small, 720, 405, stage);
    expect(coverage.painted * 2 > coverage.sampled, isTrue, reason: 'the scenario: more than half painted');
    expect(
      coverage.onRaster * 10 < coverage.sampled * 9,
      isTrue,
      reason: 'the scenario: under 90 percent on the raster',
    );
    expect(
      paintedFloorHolds(coverage),
      isFalse,
      reason:
          'a board whose samples mostly miss the raster must not pass: ${coverage.onRaster} of ${coverage.sampled} on the raster',
    );
  });

  test('the measure itself: an all-white board is fully hot, an all-black one has none', () {
    final stage = RallyStage.fit(const ui.Size(960, 540));
    final white = Uint8List(960 * 540 * 4)..fillRange(0, 960 * 540 * 4, 255);
    final black = Uint8List(960 * 540 * 4);
    final hotWhite = hotPerTile(white, 960, 540, stage);
    expect(hotShare(hotWhite), 1.0);
    expect(worstWindowShare(hotWhite), 1.0);
    final hotBlack = hotPerTile(black, 960, 540, stage);
    expect(hotShare(hotBlack), 0.0);
    expect(worstWindowShare(hotBlack), 0.0);
  });
}
