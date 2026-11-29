## Summary

- New `packages/party_host/lib/src/city/art/city_props.dart` (259 lines): `paintCityDistrict`, `cityTreeCells`, `paintCityTree`.
- New `packages/party_host/test/city/art/city_props_test.dart` (149 lines): 9 tests, all pass.
- Nothing else touched. Nothing imports the new file yet (as the brief asks).
- `tools/mine.sh`: format applied to the two files, analyze clean on party_host, touched tests 9 of 9 OK.
- Tests-first exempt: new file, no base behaviour to pin.

## Files changed

- `packages/party_host/lib/src/city/art/city_props.dart`: new. Districts: ground slab (colour 62% to black), four houses back to front (walls +20% white, roof +45% white, roof band -10% black along the top of each wall, heights 0.5/0.38/0.62/0.5 tile widths x 0.6), two gold window slits per house on the right wall, one lamp (ink pole, paper disc, gold centre) at the block's outer board corner. Trees: fixed-seed LCG (`_treeSeed`, multiplier 1103515245, increment 12345, mask 2^31, high bits read), rejects road/lane cells, district blocks and the 4..8 centre, sorted by gx+gy then gx. Tree: ink trunk, `CityPalette.good` crown r12 units, glint r3 units.
- `packages/party_host/test/city/art/city_props_test.dart`: new. Tree-cell rules (18 distinct, off roads, off blocks and centre, in bounds, sorted, same on second call); district roof colour; four roof colours differ; gold near each district; green crown pixels from a tree.

## Test values computed for the expectations

- Room 960x540 gives `CityStage.fit` unit 0.5 and origin (0,0); one tile width = 120 x 0.5 = 60 px.
- District roof sample: `stage.project(block.gx + 1.6, block.gy + 1.5, 0.3)`. The front house is drawn last, so this point is on its top face. Expected colour: `cityLighten(districtColour(corner), 0.45)`, within 2 channel units (`colourGap` from test/support/pixels.dart).
- Gold box: the bounding box of the block's four corners at ground height, expanded by one tile width (60 px) on every side.
- Tree green box: from the tree's ground centre, x +/- 30 px, y from -60 px to 0 px. The crown is r 6 px at about 27 px up.
- Tree-cell tests check properties, not hard-coded cells, so they do not pin a list of 18 numbers.

## Decisions

1. Heights: the brief's four heights are applied to the houses in the order back (0,0), (1,0), (0,1), front (1,1).
2. "Roof band" is a darker strip along the top 20% of each wall; the top face is the +45% roof.
3. "Block outer corner" for the lamp = the block's corner on the board's edge (0,0 / 13,0 / 13,13 / 0,13).
4. Glint uses `CityPalette.paper` (#FFF6E3), not pure white; the brief's palette has no white and hex colours stay in toy_look.
5. Outlines: 1.4 design units, scaled by `stage.unit`, in `look.colors.ink`.
6. Every helper keeps to five or fewer parameters; the house takes a `_HouseStyle` record for height and colour.

## Hand-over

- Self-check (review-rules part A): 1 host setups: no host wiring yet (nothing imports the file), so none to test; 2 kept state: none, the file holds no state; 3 combinations with pause/away/link: none, no widget; 4 folder: only the two new files; 5 stopped: nothing; 6 looks: the painters take `ToyLook`, and the pixel tests run once at 960x540 only; no fixed pixel height for a look-sized widget.
- Not checked: a 1200x540 or 960x600 frame, and the menu look (the tests use `tv: true` only).

## Questions

1. The lamp test cannot tell the lamp from a gold window slit: the box around a block also holds the slits. A stricter check would need the lamp's height exported, or a test that paints the lamp alone.
2. Is the window slit placement right on the right wall for all four districts, or should the lamp side be mirrored for the right-hand corners?
3. Should the tree list be exported as a constant for the map painters to reuse without recomputing? It is recomputed on each call (cheap, 169 cells).

## Suggestions

- When the map painters join, cache the `cityTreeCells()` result in the static layer rather than calling it per frame.

## Commit message — a draft: a subject line under 72 characters, a blank line, then at most 8 lines on what changed and why.

```
city art: corner district props and seeded trees (map3 p2)

Adds city_props.dart: paintCityDistrict draws a corner district
(ground slab, four toy houses with window slits, a lamp at the board
corner), cityTreeCells returns 18 fixed-seed tree cells off every
road, lane, district block and the open centre, and paintCityTree
draws a tree. Nothing imports it yet; the map painters follow in
later jobs.
```

Co-Authored-By: Claude Haiku 5.5 <noreply@anthropic.com>

## Status row — one line for the milestone's STATUS.md: what is now done, and what is open.

map3 p2 done: city_props.dart (corner districts with houses and lamps, 18 seeded trees, tree painter) with 9 tests passing; open: nothing imports it yet, and the map painters must call it and check 1200x540 and 960x600 frames.

## Delete

- none
