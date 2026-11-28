# cityhost1 wave1 review: p1 (city map token floor and chip threshold in real dp)

## Summary

Verdict: small fixes
Counts: must 0, should 4, could 3
1. The p1 lib change is correct: the floor is divided by the frame scale and the chip test multiplies the tile by it; both match the brief. Scale 1 is unchanged, and `city_map_view_test.dart` is not in the diff.
2. Every new scale test fails on the base for its own reason, by hand calculation (run.log:13 confirms the file fails on the old code; per-test not shown).
3. Wrong wording left behind: `city_overlay_painter.dart:32-33` still says "logical pixels" for a value that is now frame px. The report's wording errors are at p1-report.md:7 and :49 (frame counts) and :25 (self-check A1 is incomplete).

## Findings

- **should** docs/briefs/m17/cityhost1/p1-report.md:7 The report says all 4 tests run "over 5 frames", but only the first test loops the five frames; the chip test at scale 2.0/0.667 uses one frame and the 1200x540 test uses one frame → say "the first two tests loop five frames; the other two use one frame each" (same claim at p1-report.md:49).
- **should** packages/party_host/lib/src/city/art/city_overlay_painter.dart:32 `minTokenDiameter` is documented "in logical pixels" but now receives frame px (`cityMinTokenDiameterDp / scale`) → reword to frame px and say the view divides the dp floor by the frame scale; in the next job allowed to touch the painter.
- **should** packages/party_host/lib/src/city/art/city_map_view.dart:25 `cityChipMinTileSize` has no unit in its name, though its value is now real dp (guidelines §4, units in names) → rename to `cityChipMinTileDp`; this also touches `city_map_view_test.dart:116,129`, so it needs a job allowed to edit that test.
- **should** docs/briefs/m17/cityhost1/p1-report.md:25 Self-check A1 answers only the four frame setups; the phone on "Play on this phone", the phone on "Show on this device", a joined phone and an older peer get no line (review-rules A: "silence is not an answer") → add one line each: not affected, because CityMapView is not mounted in any screen yet.
- **could** packages/party_host/test/city/art/city_map_view_scale_test.dart:117 The loop test computes `dropped` with the lib's own rule (`tileDp < cityChipMinTileSize`), so it mirrors the implementation; the concrete tests at lines 126-152 carry the real proof → keep them, and say so in a comment, or drop the mirrored expectation at line 120.
- **could** packages/party_host/test/city/art/city_map_view_scale_test.dart:44 `_snapshotFor`, `_pump`, `_overlay` and `_board` are copies of helpers in `city_map_view_test.dart` (report Decisions, p1-report.md:14) → move them to `city_art_support.dart` in a later job that may edit it.
- **could** docs/briefs/m17/cityhost1/run.log:13 The runner shows only that the file fails on the old code, not which of the 4 tests fails there; the report's "the 4 scale tests failed" (p1-report.md:8) is not shown by the runner → rerun the test on the base in a job allowed to check it out, or state it as the report's own claim.

## Decisions to confirm

- The 8-player 1200x540 landscape phone hides its chips (19.25 dp, under 20). This follows the owner's rule, but it is the one visible outcome of the change; confirm it is wanted (p1-report.md:62 question 2).
- The new test file copies four helpers instead of sharing them (only three test files were allowed). Confirm the later job that moves them (see the could above).
- Tile sizes for the 960x540 frame, 1200x540 frame and phone frame come from hand calculation in the report; they are the basis of the test comments at `city_map_view_scale_test.dart:130` and `:147`.

## Could not check

- Per-test failure on the old code: no checkout allowed; only run.log:13 (file level) was readable.
- `tools/mine.sh` "16 tests OK": not re-run; run.log:11 shows only exit 0.
- Layout tile values (28.87, 26.1, 27.8): taken from the report; `city_layout.dart` not read.
- `city_map_view_test.dart`: only its test names were read (grep); "unchanged" is from the diff stat.

## Commit message

None. This review changes only this report, so it has no commit.

## Status row

cityhost1 wave1 review: p1 reviewed, verdict small fixes (0 must, 4 should, 3 could). Open: the painter's "logical pixels" doc, the chip constant's unit name, self-check A1 lines, and the report's frame-count wording.

## Delete

- none
