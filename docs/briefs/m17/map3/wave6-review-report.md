# Wave 6 review: map3 r1 (render test)

Read-only review. Files read: r1.md, r1-report.md, coding-guidelines.md, review-rules.md, run-findings.md, city_render_test.dart (whole), and `git diff --stat dad2553d..bbd8a341` (2 files, 219 insertions, no lib file changed). Symbols checked by grep: `tilesBuilt`, `placeGate`, `GateKind`, `untilBuilt`, `pumpHostLook`, city_grid.dart coordinates, party_host pubspec (`path ^1.9.1`). No test was run.

## Summary

Verdict: **small fixes**
Counts: 1 must, 5 should, 3 could.
Top three:
1. must: r1-report.md:1 has no answer to the review-rules part A self-check (A1 to A6), which the coding guidelines §11 requires.
2. should: city_render_test.dart:93 gives the gate road two tokens in one map literal, so the gate shots draw a built length the game never produces (gate tile 2, built 1).
3. should: city_render_test.dart:162 names the gate test "with a pill and a token on the gate tile" but asserts only that the PNG is not blank.

## Findings

- **must** docs/briefs/m17/map3/r1-report.md:1 The report has no self-check lines (A1 to A6), so the job never states how it behaves on each host setup, kept state, or combinations → add the six one-line answers, each with the test that shows it.
- **should** packages/party_host/test/city/art/city_render_test.dart:93 `tilesBuilt` is a map literal built from all tokens, so the gate road's last token (p4, tile `tileIndex - 1`, line 85) overwrites p0's value: gate-upper shows cog-hill built 1 with the gate on tile 2, and gate-lower shows pepper-park built 1 with the gate on tile 2; the game sets the gate at `tilesBuilt` (city_night.dart:99, gate_round.dart:64) → set the gate road's `tilesBuilt` to `shot.tileIndex` after the map is built, so the shot matches a real game state.
- **should** packages/party_host/test/city/art/city_render_test.dart:162 The gate test name says the shot "shows a pill and a token on the gate tile", but the only assertion is `not blank` (line 146), which a background alone passes; nothing checks the pill or the gate token → assert a pixel at the gate tile's centre differs from the background, or rename the test to what it checks.
- **should** packages/party_host/test/city/art/city_render_test.dart:139 `_writeAndCheck` writes only when the folder exists and never asserts that the file is there, so a run with no folder passes with no PNG and the report's path list is unproven → when `directory != null`, `expect(File(path).existsSync(), isTrue)` after the write.
- **should** packages/party_host/test/city/art/city_render_test.dart:19 The default `E:/AI/m17-scoping/map3-renders` is an absolute path outside the repository, written on every test run without the env var → keep the brief's default if the owner wants it, but make it a documented setting and confirm it (see Decisions).
- **should** docs/briefs/m17/map3/run-findings.md:4 The run findings say r1's report has no Summary block in its first 40 lines; r1-report.md confirms this (its first line is the title and no Summary follows) → add a Summary block to the report.
- **could** packages/party_host/test/city/art/city_render_test.dart:141 The path is built by hand with `'${directory.path}/$name'`, and guideline §6 says use `path` → `p.join(directory.path, name)`; `path ^1.9.1` is already in party_host's pubspec.
- **could** packages/party_host/test/city/art/city_render_test.dart:151 `_renderDir()` runs in `main()`'s body, so the folder is created even when a filter skips every test → move it into `setUpAll`.
- **could** packages/party_host/test/city/art/city_render_test.dart:25 The frame sizes and pixel ratios (960, 540, 1.333, 0.667) are bare test data → name each ratio with its unit (`tvPixelRatio`) or document the table as fixture data.

## Decisions to confirm

- The edge gate shot (city_render_test.dart:47) has one token, not a token on the previous tile, because tile 0 has none; the brief asked for both tokens on every gate shot. The job raised this as its question 1.
- The default render folder (city_render_test.dart:19) is outside the repository and is written on every run by default.
- Only the TV look is rendered (city_render_test.dart:104); the review rule A6 asks for every look, so the menu look has no PNG. The brief asked for the TV look only.
- The test sets the device ratio after pumping and calls `markNeedsBuild` (city_render_test.dart:116 to 119) because the view reads the ratio once while it builds. That is a limit of the view, and a real window or rotation change would not redraw it; it is not checked here.
- The fallback when the folder cannot be made (city_render_test.dart:59) renders and checks but writes nothing, with no message to the owner.

## Could not check

- Whether CityMapView draws the pill and the gate tokens (the lib view was not read; the test does not assert it).
- Whether flutter_test resets `tester.view` between `testWidgets` calls (city_render_test.dart:116 to 117 never reset it); not confirmed from the SDK.
- Whether the 21 PNGs exist on disk: the folder was not listed and the test was not run. Counted from the loops: 3 frames × 4 counts = 12, plus 3 frames × 3 gate shots = 9, total 21, matching the status row.
- The `Bolts` constructor and the `Token` fields used on lines 83 to 95 were not opened.
- The coordinates in the gate comments were checked against city_grid.dart:52 and :54: cog-hill tile 2 (4,3) gives 7, pepper-park tile 2 (8,9) gives 17, tile 0 (9,10) gives 19, which matches the test comments.

## Commit message

wave6 review: findings on map3 r1 render test

Read-only review of the map3 r1 job (city_render_test.dart and its report).
Records one must and five should findings, and three could findings, in
wave6-review-report.md. No code or other document changed. Claude acts
on the findings; the gate-shot tilesBuilt collision and the unasserted
pill are the two that change what the PNGs show.

## Status row

map3 wave6 review of r1: done, verdict small fixes (1 must, 5 should, 3 could). Open: report self-check and Summary missing; gate-shot tilesBuilt collision; gate pill not asserted; no file-exists check; default render path outside the repo.

## Delete

- none
