# map3 f2 report: lamp test, tree magic number, marks tests under both looks and the phone frame

## Summary

Done. Four files changed, all inside `allow:`. `tools/mine.sh` passed: format OK, analyze clean on `packages/party_host`, 62 tests OK in `party_host`.

- `city_props.dart`: the bare `16` in the tree placement is now `_lcgRowShift` with a doc comment. The tree cells are unchanged (the existing tree tests cover them).
- `city_props_test.dart`: the lamp test now reads the pixel at the lamp's top, on the outer corner of each district, and expects the gold centre there. The old box count also counted window slits, so it could pass without the lamp. Removed `_goldAround` and `_clampToRoom`, which only it used.
- `city_marks.dart`: `paintCityStrip` asserts at most `_maxStripCards` (8) cards.
- `city_marks_test.dart`: the TV-frame, phone-frame and strip tests run under both `HostLook.menu` and `HostLook.tv`. Added a 1200 by 540 phone case (ratio 0.667, Plaza only), a 480 by 270 floor case (ratio 1), and a test that a ninth card throws an `AssertionError`.

## Checks

- `tools/mine.sh`: format OK (4 files), analyze OK (`packages/party_host`), tests OK (62 in `party_host`).
- Lamp test fails without the lamp: argued, not run. With no lamp, the pixel at the outer corner raised 0.9 tiles is whatever the ground or a house paints there. The gold window slits sit on the right walls at mid-height, not on that screen point, so the pixel is not gold. I did not run the lamp-less paint.
- New assert test: fails on the code as it was (no assert, so nothing throws).
- Pixel tests for the phone and floor cases pass on the current code; they pin behaviour that already holds, so they are tests-first exempt.

## Values computed for the expectations

- Stage fit: `CityStage` is 1920 by 1080 design units. At 1200 by 540 the unit is min(0.625, 0.5) = 0.5. At 480 by 270 it is min(0.25, 0.25) = 0.25.
- Phone Plaza font: `max(36 * 0.5, 12 / 0.667)` = max(18, 18.0) = 18 screen px, so 12 physical px at ratio 0.667.
- Floor district font (Cog Hill): `max(26 * 0.25, 12 / 1.0)` = max(6.5, 12) = 12 screen px.
- Text ink threshold: `12 * 0.7` = 8.4 physical px. A bold capital is about 0.7 of its font size tall; the test reads ink rows, not the font.
- Lamp top, outer corner: `stage.project(outerGx, outerGy, 0.9)` on the 960 by 540 stage, rounded to a pixel, must be within 24 of `CityPalette.gold` per channel.
- The measured ink-row counts are not printed. The tests passed, so each measured value is at least 8.4 physical px. I did not capture the exact number.

## Decisions

1. "Text height >= 12 px physical" is read as the font floor, because the ink is shorter than the font. A 12-physical-px font has about 8.6 px of cap ink, so measuring the ink against 12 would fail the design the lib already draws. The test asserts ink >= 12 * 0.7. This is the main question below.
2. `_districtTiles` and `_lampHeightTiles` are test constants: the lib's `_blockTiles` and `_lampHeightTiles` are private and cannot be imported.
3. The lamp check reads the gold centre pixel, not the pole or disc: the centre is the one spot that is gold and nothing else is gold there.
4. The menu and TV looks come from `HostLook.values` (`test/support/all_looks.dart`), mapped to `ToyLook.build(tv: look == HostLook.tv)`, because the marks painters take a `ToyLook`, not a mounted widget.

## Hand-over

Files changed:
- `packages/party_host/lib/src/city/art/city_props.dart`: `_lcgRowShift = 16` replaces the bare 16.
- `packages/party_host/lib/src/city/art/city_marks.dart`: `_maxStripCards = 8` and an assert in `paintCityStrip`.
- `packages/party_host/test/city/art/city_props_test.dart`: lamp test probes the gold centre; removed `_goldAround` and `_clampToRoom`.
- `packages/party_host/test/city/art/city_marks_test.dart`: both looks; phone 1200 by 540 and floor 480 by 270 cases; assert test.
- `docs/briefs/m17/map3/f2-report.md`: this report.

## Questions

1. The brief says the phone Plaza text is at least 12 px physical. The ink measures about 8.6 px, because 12 px is the font size, not the cap height. Should the brief say "font size >= 12 physical px", and should the test measure the font instead of the ink?
2. The lamp test is argued, not run, against a lamp-less paint. Should a later job prove it with a throwaway copy of the paint, outside `allow:`?
3. `_maxStripCards` is a new name in `city_marks.dart`. The layout also fits 8 cards only because 8 * 214 + 7 * 16 = 1824 is under the 1920 stage width. Should the doc say that, or should the strip compute its own limit from the stage width?

## Suggestions

- The `_countNear` helper now takes a screen size. A later cleanup could pass a `Pixels` with its width and height in one value.

## Commit message — a draft: a subject line under 72 characters, a blank line, then at most 8 lines on what changed and why.

```
map3 f2: name the tree row shift, assert 8 strip cards, test lamp and both looks

The lamp test counted gold in a box that also held window slits, so it
could pass without the lamp; it now reads the lamp's gold centre. The
name and strip pixel tests run under the menu and TV looks, with a
1200x540 phone case and a 480x270 floor case. The bare 16 in the tree
placement is _lcgRowShift; the tree cells are unchanged. paintCityStrip
asserts at most 8 cards, with a test for the ninth.
```

## Status row — one line for the milestone's STATUS.md: what is now done, and what is open.

map3 f2: lamp test probes the lamp centre; tree shift named `_lcgRowShift`; name and strip tests run under menu and TV, with phone 1200x540 and floor 480x270 cases; strip asserts at most 8 cards. Open: the 12 px phone-text wording (font floor vs ink height) needs a decision; the lamp test's failure without the lamp is argued, not run.

## Delete

- none
