# Wave 2 review (map3 p1 and p2): report

## Summary

- Verdict: **needs Claude**. The slab in `city_tiles.dart` is drawn upside down, and the lamp test passes without the lamp. One rule break and one brief-versus-rule conflict need a decision.
- Counts: **3 must**, **2 should**, **6 could**.
- Top three:
  1. `city_tiles.dart:139` the side faces are raised above the top, not hung below it (visual bug, tests can't see it).
  2. `city_props_test.dart:130` the lamp test still passes with the lamp removed.
  3. `city_props.dart:248` bare `16` magic number in the tree placement.

## Findings

- **must** packages/party_host/lib/src/city/art/city_tiles.dart:139 `lower = stage.diamond(cell, _slabDepthShare)` raises the side-face diamond 8.4 units up the screen (`project` subtracts `height`), so the faces sit above the top and the slab reads upside down; the tests probe the top face only and never see it → use `stage.diamond(cell, -_slabDepthShare)` and add a probe on a side face just below the top diamond's bottom-left edge, which fails with the current sign.
- **must** packages/party_host/test/city/art/city_props_test.dart:130 the lamp test counts gold in a box that also holds the houses' gold window slits, so by reading it still passes with the lamp removed → probe the lamp's disc or pole, or paint the lamp alone and expect gold there.
- **must** packages/party_host/lib/src/city/art/city_props.dart:248 `(state >> 16)` is a bare magic number (its sibling shift is the named `_lcgHighBitShift`) → name it, e.g. `_lcgRowShift`, with its reason in the doc comment.
- **should** packages/party_host/lib/src/city/art/city_tiles.dart:56 `paintCityTile` takes six parameters against the five-parameter rule, and the brief fixes that signature → Claude decides between a value object and a written exception (the worker kept the brief's signature and asked).
- **should** packages/party_host/test/city/art/city_tiles_test.dart:55 `Pixels(bytes!, ...)` (and `:53` `(await image.toByteData())!`) use `!` with nothing on the line before proving the value is set → check for null with `fail(...)` as `city_props_test.dart:39` does.
- **could** packages/party_host/lib/src/city/art/city_props.dart:193 `_polygon` repeats `city_tiles.dart:97`, and the stroke and fill helpers repeat across the two files → move the shared path helpers into one file in `art/`.
- **could** packages/party_host/lib/src/city/art/city_tiles.dart:154 (and `:155`, and `city_props.dart:211`) use a bare `0.5` tile-centre offset; the rule allows only 0, 1, -1, 2 → a named constant, or `stage.centreOf`.
- **could** packages/party_host/test/city/art/city_tiles_test.dart:52 the rendered image is never disposed, while `city_props_test.dart:36` disposes its image → call `image.dispose()` after reading the bytes.
- **could** packages/party_host/lib/src/city/art/city_props.dart:209 `paintCityTree` uses plain fills and ignores `look.shade`, while `paintCityTile` goes through `toyShape` with `look.shade` (`city_tiles.dart:129`) → route the tree crown through `toyShape` too, so a look's shader applies to both.
- **could** packages/party_host/test/city/art/city_tiles_test.dart:14 `_renderSize` repeats `_renderWidth` and `_renderHeight` → build it from them.
- **could** packages/party_host/test/city/art/city_props_test.dart:110 the test name says "colour family" but the test asserts one exact colour per district → rename it to say the roof takes its district's colour.

## Decisions to confirm

- `city_tiles.dart:56`: six-parameter `paintCityTile` kept because the brief fixes it; the rule says five. Claude to decide.
- `city_tiles.dart:166`: tray inset read as scale 0.82 about the centre (0.09 of a tile width per axis); the brief's "0.09 of the diamond" could mean something else. The worker listed this.
- `city_props.dart:28`: roof band is the top 20% of each wall; the brief gives the band's colour but not its height. Not listed as a decision by the worker.
- `city_props.dart:39-45` and `:56`: window slit geometry (centres 0.3 and 0.7, half width 0.08, band 0.35 to 0.65 of the wall), lamp height 0.9 tile and tree trunk 0.45 tile are chosen values not in the worker's Decisions.
- `city_tiles.dart:159`: the dashed centre line uses the outline width as its dash width, not listed.
- Two tolerances for the same kind of pixel check: 24 in `city_tiles_test.dart:40` (the worker calls it a guess) and 2 in `city_props_test.dart:17`. Claude to pick one rule.
- The tree placement reads the high bits of the LCG state for both coordinates (`>> 8` for gx, `>> 16` for gy), with the seed `20260614`. The seed is fixed, so the trees are the same on every run; the choice of bits is not in the report.

## Could not check

- Tests, `dart analyze` and `dart format` were not run: this is a read-only job and those commands write files. The worker's claims (`OK 6 tests`, `9 tests pass`, analyze clean) are unverified. `run.log` holds only the tests-first lines for both files.
- The "fails on the old code" lines in `STOP.md:21-22` may be a missing-import failure of the new test files; not checked.
- Isometric orientation and the look of the houses, lamp and fountain were judged from the code, not from a render.
- Menu look (rule A6): the tests use the TV look only; not checked against the menu look.
- `docs/briefs/m17/map3/run-findings.md` does not exist, so there are no "passes on the old code" entries to check.

## Commit message

None: read-only review, no commit.

## Status row

wave2 review (map3 p1, p2): 3 must, 2 should, 6 could. Open: fix the slab sign (`city_tiles.dart:139`), the lamp test (`city_props_test.dart:130`) and the bare 16 (`city_props.dart:248`); Claude to decide the six-parameter `paintCityTile`.

## Delete

- none
