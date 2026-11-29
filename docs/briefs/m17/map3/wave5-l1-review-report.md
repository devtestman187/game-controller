# wave5 l1 review (review of job 25324a1a, map3 l1)

## Summary
- Verdict: **small fixes**
- Counts: **must 0 · should 7 · could 2**
- Top 3:
  1. The old "none overlapping, centres distinct" tile test was deleted and nothing replaces it (test file:150).
  2. `tileRect`/`districtRect` are never checked for their bounds, and `tileSize` is asserted against itself (test file:155, 158, 166).
  3. `_diamondTouches` has no positive case, so the HUD test would still pass if it always returned false (test file:135).
- Geometry checked by hand from `city_grid.dart`: the four HUD rooms clear the board edges at 1920x1080 (see Decisions).

## Findings
- **should** packages/party_host/test/city/art/city_painter_test.dart:166 `expect(layout.tileSize, stage.tileWidth)` compares the getter with the value it returns, so it asserts nothing → assert 120.0 at 1920x1080 (stage unit 1.0, tile diamond 120 units wide).
- **should** packages/party_host/test/city/art/city_painter_test.dart:155 `tileRect` is only checked to sit inside the screen, which any rect in the stage passes → assert at 1920x1080 that `tileRect('cog-hill', 0)` is 120.0 wide and 60.0 tall (the diamond's bounds).
- **should** packages/party_host/test/city/art/city_painter_test.dart:158 `districtRect` is only checked to sit inside the screen (lane equality at line 189 is the only other check) → assert the Cog Hill block at 1920x1080 is left 840.0, top 130.0, right 1080.0, bottom 250.0 (240.0 x 120.0 px).
- **should** packages/party_host/test/city/art/city_painter_test.dart:150 the old test "tiles inside the screen, none overlapping, centres distinct" (removed in this job, see the diff) has no replacement; nothing checks that the 8 roads' 48 cells (40 outside + 8 Plaza ends) are distinct, which spec (b) line 34 says was verified by script → add a test that the set of all `cityRoadCells` cells has 48 entries.
- **should** packages/party_host/test/city/art/city_painter_test.dart:135 `_diamondTouches` is only ever asserted false, so a helper that always returned false would pass the HUD test → add one positive case: a room centred on `stage.centreOf((gx: 6, gy: 6))` must report true.
- **should** packages/party_host/lib/src/city/art/city_layout.dart:23 the four HUD rooms are bare literals (48, 36, 640, 82, 780, 360, 150, 1440, 830, 420, 64) and the dial centre `Offset(1782, 126)` at line 18 has no name per number → name them (e.g. `_titlePillRoom`, `_legendRoom`) with their spec (a) reason, as §2 requires for tunables.
- **should** packages/party_host/lib/src/city/art/city_layout.dart:71 `(gx: 6, gy: 6)` is the Plaza cell, a bare grid index that §2 does not allow → name it, e.g. `_plazaCentreCell`, with its spec (b) reason.
- **should** docs/briefs/m17/map3/l1-report.md:1 the report has no review-rules part A self-check (A1 to A6, one line each with its test); the rules require it for every job → add the six lines; "not affected" is a valid answer.
- **could** packages/party_host/lib/src/city/art/city_layout.dart:85 the local `first` holds the district's block, not a first anything → rename to `block`.
- **could** packages/party_host/lib/src/city/art/city_layout.dart:22 `cityHudRooms` is a public mutable `final` list; make it an unmodifiable list or write the dial as a const `Rect.fromLTRB(1692, 36, 1872, 216)` so the list can be `const`.

## Decisions to confirm
- `tileSize` and `tileRect` change meaning: they were a square's side and square rect, and are now the diamond's width (120) and its bounds (120 x 60). No code in `lib/` calls them (only `city_layout.dart` and the test do), so the name no longer says what it is; confirm the name, or rename, before a painter uses it.
- Each road now ends on its own Plaza tile (cog-hill on (5,5), candy-harbour on (7,5), and so on), so `tileCenter(road, last)` is no longer `plazaCenter`. The old test asserted that equality and was dropped without a replacement; the doc comment says the new rule. Spec (b) says it is intended; confirm.
- The HUD rooms clear the board edges at 1920x1080 (computed from the edge lines): title pill bottom 118 against the apex at y 130; dial (1692..1872 x 36..216) against the upper-right edge, which is at y 496 for x 1692; legend (48..408 x 780..930) against the lower-left edge, which is at y 634 for x 408; locked-in (1440..1860 x 830..894) against the lower-right edge, which is at y 670 for x 1440. Nothing moves.
- The Bolts strip (`city_marks.dart:63-64`, y 930 to 1040) is not in `cityHudRooms` and not tested; it touches the legend's bottom edge at 930 and sits below the locked-in pill (ends 894). Touching is not overlapping, so the job's claim holds by arithmetic.
- The name pills (`paintCityNames` in `city_marks.dart`) have private geometry and are not tested against the HUD rooms. The report says so; confirm whether the owner wants them covered.

## Could not check
- `tools/mine.sh` (the "OK, 109 tests" line in the report) was not re-run: this is a read-only review. The test values above are from the code and the spec, not from a run.
- No runner evidence about this job exists: `run-findings.md` has three lines, none about l1.
- Whether the painters look right on screen: the job leaves them unchanged and nothing renders here.
- The two stray `.txt` files the report names are not in `packages/party_host/test/city/art/` in this worktree, and `git status` shows no untracked files; I cannot tell whether they were ever committed or left elsewhere.

## Commit message
docs: wave5 l1 review (map3 l1), findings only

Reviews the l1 commit (25324a1a) against the coding guidelines, the
review rules and its brief. No code changed.
Findings: 0 must, 7 should, 2 could. The should items are weak test
assertions (tileRect, districtRect, tileSize, _diamondTouches), a
removed road-overlap check, bare literals in city_layout.dart, and a
missing part A self-check in the l1 report.

## Status row
wave5 l1 review: done (small fixes; 0 must, 7 should, 2 could). Open: Claude to decide on the findings and the 4 decisions to confirm.

## Delete
- none
