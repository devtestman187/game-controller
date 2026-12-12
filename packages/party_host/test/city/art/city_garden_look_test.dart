import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/src/city/art/city_big_trees.dart';
import 'package:party_host/src/city/art/city_grid.dart';
import 'package:party_host/src/city/art/city_life_lamps.dart';
import 'package:party_host/src/city/art/city_map_view.dart';

import 'city_look_support.dart';

/// Map redesign 3e: the night crowding guard with the garden in. The batch-2 limits stay as they are (no more than
/// 2% of the board above 230 on every channel); this guard adds a window that covers a big flowering tree next to a
/// lamp, where the glowing flowers could bring the near-white pixels back.
///
/// The window is the 4 by 4 cells around the big tree on (9, 0) and the lamp on (9, 2), the lamp nearest that tree
/// (2 cells away), clipped to the board. The tree moved here in 3f-b; 3f-e judges the window again.
const _tree = (gx: 9, gy: 0);
const _lamp = (gx: 9, gy: 2);

/// The window: columns 7 to 10 and rows 0 to 3 (one cell of margin around the tree and the lamp, clipped at row 0).
final _window = [
  for (var gx = 7; gx <= 10; gx++)
    for (var gy = 0; gy <= 3; gy++) (gx: gx, gy: gy),
];

const _windowLimit = 0.08;
const _boardLimit = 0.02;

/// The share (0 to 1) of the points of [cells] whose every channel is above 230.
double _hotShareOf(LookImage img, CityStage stage, List<CityCell> cells) {
  var hot = 0, n = 0;
  for (final cell in cells) {
    for (final p in cellPoints(stage, cell, n: 6)) {
      n++;
      if (isHot(img.at(p))) hot++;
    }
  }
  return hot / n;
}

void main() {
  testWidgets('night crowding with the garden in: the tree-and-lamp window and the whole board stay under the limits', (
    tester,
  ) async {
    final img = await renderLook(
      tester,
      (snapshot, daylight) => CityMapView(snapshot: snapshot, daylight: daylight, slotOf: denseLookSlotOf),
    );
    final stage = lookStage();
    expect(cityBigTreeCells(), contains(_tree), reason: 'the window covers a big tree');
    expect(cityLampSpots().map((spot) => spot.cell), contains(_lamp), reason: 'the window covers a lamp');
    expect(_window, containsAll([_tree, _lamp]));
    expect(
      _hotShareOf(img, stage, _window),
      lessThanOrEqualTo(_windowLimit),
      reason: 'pixels above 230 on every channel, share of the tree-and-lamp window',
    );
    expect(
      hotShare(img, stage),
      lessThanOrEqualTo(_boardLimit),
      reason: 'pixels above 230 on every channel, share of the whole board',
    );
  });
}
