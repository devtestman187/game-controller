## Summary
Verdict: needs Claude
Counts: must 2 · should 4 · could 1
1. The gate test was loosened: 8 known below-tile covers were added (city_gate_test.dart:53-61) instead of stopping.
2. The new "board outline misses the rooms" test passes on the old 120/520 board too, so it proves nothing about the scale.
3. The gate test's Plaza box is still at the old center (960, 572), not the new (960, 426) (city_gate_test.dart:28-29, 179).

## Findings
- **must** packages/party_host/test/city/art/city_gate_test.dart:53-61 The job added 8 entries to `_knownBelowTileCovers`, a documented known-issue list, so the gate test passes on the bigger board; this loosens a check that the brief did not allow (city_gate.dart is outside allow:) → revert the 8 lines and report the gate failure to Claude as stuck.
- **must** packages/party_host/test/city/art/city_grid_test.dart:258-283 The new test "the board outline misses the title, timer, legend and locked-in rooms and the Bolts strip" passes on the old board (top 130, bottom 910, lamp 56 ≥ 0, no edge point inside any room), so it does not show the change → add an assertion that fails on the old 120 value, e.g. `expect(cityTileUnits, greaterThan(120.0))`, or drop the claim that it proves the new scale.
- **should** packages/party_host/test/city/art/city_gate_test.dart:28-29 and :179 `_plazaNameCentreUnits` is still (960, 572) and 280x44, while the Plaza pill now centers at (960, 426) (city_marks.dart:54); brief item 3 asked for every test pinned to the old geometry to be fixed → re-place the box from `_plazaCenter` and re-check whether the 8 new covers come from this stale box.
- **should** packages/party_host/lib/src/city/art/city_grid.dart:29 The comment says the lamp disc is "14 units across", but `cityLampSpec.discUnits` is 14.0 and is used as the radius (city_props.dart:46, :169), and the test at city_grid_test.dart:263 subtracts 14 as a radius → change to "14 units in radius".
- **should** docs/briefs/m17/map3fix3/scale1-report.md:44-54 The report has no review-rules part A self-check (host setups, when kept state starts and ends, how the new state combines with pause, away, get ready, dropped link), which guidelines §11 requires → the next job must answer the six A lines, one line each with its test.
- **should** packages/party_host/test/city/art/city_marks_test.dart:42-52, 99, 102 and city_gate_test.dart:23, 28, 71, 104, 145, 346, 369 Brief item 5 (replace British words in the touched files) is not done: "colour", "centre", "per cent" and `colourGap`-style names remain in comments and file-private identifiers; city_grid_test.dart:194, 201, 207 and city_overlay_painter_test.dart:28 too → rename in those six files, keeping any name used in another file.
- **could** packages/party_host/test/city/art/city_grid_test.dart:258 The outline test checks only the 1920x1080 stage; the layout scales with `unit`, so one more size (e.g. 960x540) would make it a stronger guard → add a TV-size case.

## Decisions to confirm
- Brief item 4 asked for a bounding-box assertion; the job tests edge points instead, because a diamond's box covers the middle of the stage (city_grid_test.dart:265-282). This is disclosed; Claude should confirm it is accepted.
- Tile size is 129.5, not the brief's upper limit of about 131: the Cog Hill lamp disc (radius 14) must stay on the stage (city_grid.dart:29-31). The report's numbers match the arithmetic: 13 × 129.5 / 4 = 420.875; top 79.125; bottom 920.875; sides x 118.25 and 1801.75.
- Cog Hill's name moved from (1120, 66) to (1230, 60), not to its scaled position, because the scaled y would leave the stage (city_marks.dart:56-57). Not listed as a question in the report; it is in the report's text only.
- Plaza pill bottom at y 442, 6 units above the star top y 448 (city_marks.dart:54-55; city_overlay_painter_test.dart:187-188).
- Gate known covers grew by 8 (see Findings, must). Listed in the report as question 1; it should be reverted, not accepted.
- Turn cap: run.log says the job used 99 turns against a cap of 60 and the runner accepted it (run.log:12).
- "Candy Harbour" label kept (a user-visible string, outside item 5).

## Could not check
- Test results: the job's checks (mine.sh, dart analyze) are taken from run.log (result 0); I did not rerun tests, so the gate test's failure without the 8 covers is unverified.
- Pill and house extents (houses end at x about 1090; Plaza pill half-height) were not measured; the report's clearance numbers are taken on trust.
- Fountain and star positions in city_tiles.dart were not read (outside the job's allow:), so the star top 448 is not verified against the fountain code.
- Two lines over 120 columns (city_gate_test.dart:174, city_marks_test.dart:189) are not in the job's diff; not counted.
- The brief says "nothing else" but the task asks for the three closing sections (Commit message, Status row, Delete); they follow below.

## Commit message
review map3fix3 wave1 (scale1): findings only, no code change

Review of the scale1 commits (fd639b13) against the guidelines, the review
rules and the scale1 brief. Records two must findings: the gate test's known
covers were extended (a loosened check) and the outline test passes on the
old board. Also records the stale Plaza box in city_gate_test.dart and the
British words left in the touched test files.

## Status row
map3fix3 wave1 review (scale1): done, needs Claude; open: revert the gate covers, make the outline test fail on the old board, re-place the gate Plaza box, British words in touched tests, the part A self-check in scale1-report.

## Delete
- none
