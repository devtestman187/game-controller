// System cases of the city map redesign (docs/test/system-test-plan.md, "map-redesign cases (added Dec 11)").
// Written first, in map-redesign 1a. Each play test is skipped until the batch named in its skip message
// un-skips it; the bodies are outlines that will be filled in with the real rig in that batch.

import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'S-map-roads: an 8-player night with 3 players on one color shows 8 distinct road shapes; the lamps light in road colors',
    skip: 'map-redesign batch 2 un-skips this',
    () {
      // Outline: start an 8-player City Rush night, seat 3 players on one color, read the road shapes
      // of the board and check that each of the 8 shapes differs and that each lamp uses its road color.
    },
  );

  test(
    'S-map-new-road: a road built mid-game gets a glowing lamp; the glow field is rebuilt once; existing pools are unchanged',
    skip: 'map-redesign batch 2 un-skips this',
    () {
      // Outline: play to a mid-game stop, build one road, count the glow-field rebuilds (expect 1) and
      // check that the lamp of the new road glows and the pools of the existing roads are the same objects.
    },
  );

  test(
    'S-map-time-alternate: over 2 games on Alternate, the first follows Look and the second is the other time; TV and phone overlays agree',
    skip: 'map-redesign batch 4 un-skips this',
    () {
      // Outline: set map time to Alternate, play 2 games, read the time of each game, check the first
      // follows the Look setting and the second is the other time, and compare the TV and phone overlays.
    },
  );

  test(
    'S-map-time-set: map time on Day, then on Night, makes every game follow the setting',
    skip: 'map-redesign batch 4 un-skips this',
    () {
      // Outline: set map time to Day, play a game and check its time; set Night, play a game and check
      // its time; every game in both nights follows the setting.
    },
  );

  test(
    'S-map-reduced-motion: with reduced motion and Effects off, sparkles, flicker and flare are frozen',
    skip: 'map-redesign batch 3 un-skips this',
    () {
      // Outline: turn on reduced motion and turn Effects off, pump a few frames, and check that the
      // sparkles, the flicker and the flare do not change between frames.
    },
  );

  test(
    'S-map-small-tiles: a phone host with 40 px tiles still shows patterns that differ; motifs are at least 10 px',
    skip: 'map-redesign batch 2 un-skips this',
    () {
      // Outline: lay out the phone host with 40 px tiles, read the pattern of each tile, check the
      // patterns differ and that each motif is at least 10 px.
    },
  );

  test(
    'S-map-old-phone: an older phone without the new field shows night in the overlay and nothing breaks',
    skip: 'map-redesign batch 4 un-skips this',
    () {
      // Outline: send the overlay state from a phone build without the new time field, check the overlay
      // shows night and that the night keeps running with no error.
    },
  );
}
