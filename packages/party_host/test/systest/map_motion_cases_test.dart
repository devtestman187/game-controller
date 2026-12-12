// System cases of the moving map (docs/test/system-test-plan.md, "map-motion cases (added Dec 12)").
// Written first, in map motion mo1. Each play test is skipped until the batch named in its skip message un-skips it;
// the bodies are outlines that fail loudly if they are ever run before their batch fills them in with the real rig.

import 'package:flutter_test/flutter_test.dart';

import 'systest_support.dart';

void main() {
  systestWidgets(
    'S-motion-trees: the big trees sway out of step and stay clear of roads, the Plaza, houses, name bars, lamps and the HUD',
    (tester) async {
      // Outline: the 8-player dense board. Read each big tree's canopy at full sway (the four trees in order of
      // city_big_trees.dart, periods 5.0, 5.6, 6.2 and 6.8 s) and assert the four sways differ at one moment, and that
      // no canopy touches a road, the Plaza, a house, a name bar, a lamp or the HUD.
      fail('outline: S-motion-trees is filled in by map motion mo2');
    },
    skip: 'map motion mo2: the big tree sprites and sway do not exist yet',
  );

  systestWidgets('S-motion-pond: the pond rings stay inside the water', (tester) async {
    // Outline: sample the ripple rings over 20 s of map life on the pond; every ring pixel lies inside the water path.
    fail('outline: S-motion-pond is filled in by map motion mo3');
  }, skip: 'map motion mo3: the pond ripples do not exist yet');

  systestWidgets(
    'S-motion-shimmer: a road shimmer band travels from the outer end to the Plaza, on seated built roads only',
    (tester) async {
      // Outline: two seats, one with a built road and one unbuilt. The band's centre moves from the outer end (cell 0)
      // toward the Plaza (cell 5) over one period; the unbuilt road and the Plaza never shimmer.
      fail('outline: S-motion-shimmer is filled in by map motion mo4');
    },
    skip: 'map motion mo4: the road colour shimmer does not exist yet',
  );

  systestWidgets(
    'S-motion-still: calm, reduced motion and Effects off freeze the trees, the ripples and the shimmer with the trees at rest',
    (tester) async {
      // Outline: three routes (calm, reduced motion, Effects off). In each, the map clock is null, the trees sit at
      // zero sway, and the ripples and shimmer are not drawn after two pumps one second apart.
      fail('outline: S-motion-still is filled in by map motion mo4');
    },
    skip: 'map motion mo4: the freeze covers all three motions, which land by mo4',
  );

  systestWidgets('S-motion-times: day, dusk and night each show the moving map with its own tree and water colours', (
    tester,
  ) async {
    // Outline: the same board at day, dusk and night. Each look shows the sway, the ripples and the shimmer, and the
    // dusk tint is baked into the tree sprites (no tint layer over the life).
    fail('outline: S-motion-times is filled in by map motion mo4');
  }, skip: 'map motion mo4: all three motions must be on for each time of day');

  systestWidgets(
    'S-motion-hosts: the moving map runs on a tablet host and on a phone host, with the same clear space',
    (tester) async {
      // Outline: a TV host at tablet size and a phone host, each with the 8-player board. The clear-space checks of
      // S-motion-trees hold at both sizes.
      fail('outline: S-motion-hosts is filled in by map motion mo4');
    },
    skip: 'map motion mo4: the hosts need all three motions',
  );
}
