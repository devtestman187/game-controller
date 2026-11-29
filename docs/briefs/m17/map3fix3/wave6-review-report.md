## Summary
small fixes
Counts: must 0 · should 1 · could 4
1. The render re-run and the PNG list with sizes (brief item 3) are not in the evidence; the "30 files written" claim is unverified (docs/briefs/m17/map3fix3/head1-report.md:29).
2. The roof zone is a hexagon, not the brief's "district blocks expanded 70 units up" (decision, see below); the worker says the plain box fails 7 phone cases, which I could not check.
3. The gate-tile-0 lane PNG is named `gate-tile0-lane-<frame>.png`, not `gate-tile0-<frame>` as the brief names it (decision, see below).

## Findings
- **should** docs/briefs/m17/map3fix3/head1-report.md:29 The report says the render test wrote all 30 PNGs and that the file list with sizes was not produced, so brief item 3 is open and the write is unverified → run `ls -l` on E:/AI/m17-scoping/map3-renders and list the 30 names with sizes, or record the item as open in the report.
- **could** packages/party_host/test/city/art/city_gate_head_test.dart:25 `_stickerDropUnits = 4.0` copies the private constant at packages/party_host/lib/src/city/art/city_gate.dart:46 and nothing fails if the two drift → keep the copy but say in the dartdoc that a change to city_gate.dart must change this too.
- **could** packages/party_host/test/city/art/city_gate_head_test.dart:19 `_frames` repeats the frame table of city_render_test.dart:26 (and four other tests use the same sizes) → leave as is for this job; a shared frame list belongs in a separate tidy job.
- **could** packages/party_host/test/city/art/city_gate_head_test.dart:300 The digit-size check uses cityBadgeFontPx, which already clamps to cityBadgeMinFontPhysicalPx / pixelRatio, so it can only fail if that clamp is removed → fine as a regression guard; the report should say so, or drop it if Claude wants only the disc checks.
- **could** packages/party_host/test/city/art/city_render_fixture.dart:36 and :82 Comments in a touched file say "centre-line", which breaks the US-spelling rule for touched files (pre-existing, not from this job) → change to "center-line" in the comment text only; leave the public `centre…` names alone.

## Decisions to confirm
- Roof zone (head1-report.md:24): a convex hexagon around the 2x2 block and its lift, not the brief's wording "district blocks expanded 70 units up". The plain box would be looser; the worker says it fails 7 phone cases, which I could not check. Owner to confirm the hexagon is the intended reading.
- Render names (head1-report.md:25): the lane shot is `gate-tile0-lane-<frame>.png`, where the brief names `gate-tile0-{tv,tablet,phone}`. Confirm the names are acceptable for the designer's review.
- Pins, not new behaviour: head1 changed no lib, so the extension tests cannot fail on the current lib. The brief exempts them from tests-first; they guard regressions only.
- Extra test not in the brief's numbered items: city_gate_head_test.dart:159 "every gate state is one real play can reach" checks the fixture's `gateStateFor`. It is small and useful; confirm it stays.
- Sign check (city_gate_head_test.dart:214) clears only the gate road's own token, as the brief says; other roads' overlaps are not asserted, which matches the brief.

## Could not check
- The render run output and the sizes of the 30 PNGs in E:/AI/m17-scoping/map3-renders: outside the workspace and not in the evidence.
- The "75 other-token overlaps" count (head1-report.md:19): no test records it, so it cannot be checked from the code.
- The roof-box failure count of 7 (head1-report.md:24): not checked; it needs the plain-box variant run.
- `tools/mine.sh` "20 tests" (head1-report.md:28): run.log records only "result 0" for head1; I did not re-run the tests (read-only review).
- Whether the frame ratios and the y 925 limit match the render: taken from city_grid.dart (`origin + offset * unit`) and read as correct; the stage math was not run.
- The diff was read from `git diff 73c6fd07..5fd9df14` (4 files, 301 insertions, 71 deletions); the fixture and render-test diffs are small and read in full.

## Commit message — a draft
wave6 review: head1 checked, read-only, findings only

Reviewed head1 (5fd9df14) against its brief, the coding guidelines and the review rules.
Found 0 must, 1 should (render PNG list not produced) and 4 could (naming, spelling, a
mirrored constant and a repeated frame table). No code or document changed by the review.

## Status row
wave6 review of head1: done, 0 must / 1 should / 4 could; open: render PNG list (brief item 3), owner check of the roof-zone hexagon and the lane PNG name.

## Delete
- none
