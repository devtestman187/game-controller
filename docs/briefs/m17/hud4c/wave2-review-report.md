# hud4c wave 2 review (f1, f2)

## Summary

- Verdict: **needs Claude**
- Counts: must 3, should 2, could 1
- 1. The phone pill test named "its left edge clears x 526" never reads the pill's width; it asserts a constant (city_marks_test.dart:306-309), and it passes on the base.
- 2. The city_marks.dart:57-58 comment says "Measured" for a Fredoka width of 288 units; no Fredoka measurement exists (288 is the SPEC estimate that REVIEW.md:36 calls wrong).
- 3. The four ring tests in city_hud_dial_test.dart pass on the base: the dial painter is unchanged by f2, so the review rule makes them a must; the brief exempted them, so Claude must decide.
- Guidelines: no leftovers, no print, TODO or commented code; no line over 120 columns in the changed lines (city_marks_test.dart:224 is over, a string outside this diff); file sizes and `CityHud.build` (14 lines) and `_HudPieces.build` (52 lines) are within limits.
- Self-check claims in f2-report.md: one is wrong (the file count), see the should finding.
- Checks run: none; this review reads code and runs only `git show` and `git diff`.

## Findings

- **must** packages/party_host/test/city/art/city_marks_test.dart:297-309 The test is named "its left edge clears x 526 units", but it asserts `pill.center.dx - 144 * stage.unit >= x of 526`, so the pill's width never enters the check; it would pass for any width, and it passes on the base (centre 672 is unchanged, and `git diff edcdce9 d8b37e02 -- city_marks.dart` changes only the comment) → rename it to say it checks centre 672 and a 144-unit half width, and say in the test that the real width is unverified; or check the width on a Fredoka render.
- **must** packages/party_host/lib/src/city/art/city_marks.dart:57-58 The comment says "Measured: with Fredoka the pill is about 288 units wide", but nothing measured Fredoka: 288 is the SPEC estimate that REVIEW.md:36 calls wrong, and the only measurement is 482 units under Ahem (m-report.md:51) → write "Estimated: SPEC's 288 units, not measured on Fredoka" and state that the real-font clearance is open.
- **must** packages/party_host/test/city/city_hud_dial_test.dart:88-136 The four ring tests pass on the base: `git diff 1691e9df d8b37e02 -- city_hud_dial.dart` shows only the export and the removed tile, so the dial painter is unchanged, and the review rule makes a new test that passes on the old code a must (the brief's exemption is Claude's call) → either show a mutation that fails them (for example, flip the arc's start or sweep) or record the exemption in run-findings.md.
- **should** packages/party_host/lib/src/ui/city_hud.dart:63, packages/party_host/lib/src/ui/city_hud_dial.dart:25, packages/party_host/lib/src/ui/city_hud_tile.dart:7 `_minOutlinePx = 1.0` is copied into three files (the f2 report names only two) → move it to one shared constant in a later job, or log it in docs/code-health.md.
- **should** docs/briefs/m17/hud4c/f2-report.md:35 The self-check says "only the four files in `allow:`", but f2.md's allow lists three files (line 14) → change the line to three files plus the report.
- **could** packages/party_host/test/city/city_hud_dial_test.dart:41-42 The comment says the round caps reach 30 px past each end (about 16 degrees); that holds at the 360 px side only, where the stroke is 60 px; at 240 px the cap is 20 px (stroke 40 / 2) → say "half the stroke: 30 px at 360, 20 px at 240"; the 30-degree clearance still holds.

## Decisions to confirm

- f1 dropped the old comment's "left of the board's bottom corner" claim without a check (f1-report.md Decisions, line 29): confirm the claim is not needed.
- f1 chose 144 units (half of 288) for the test's constant, where f1.md step 3 says "a Fredoka half width of 288 units": the code follows the intent, but the brief's words differ; the 288 is itself unverified (finding 2).
- f2 re-exports the tile from city_hud_dial.dart (export at city_hud_dial.dart:6), so city_hud.dart gets `CityHudTile` through the dial: this is what f2.md step 2 asked; confirm it stays.
- f2 split the painter into three methods (`paint`, `_paintFace`, `_paintMarkings`), where f2.md named two; the stud went into the markings method: acceptable, confirm.
- f1's status row reads "phone pill left-edge clearance test (528 >= 526)" as done; it is a check of a constant, not of the real pill (finding 1): the open item should stay open.

## Could not check

- The real-font clearance (Fredoka, phone): no render was read and no width was measured; the 288 and 528 values are the brief's and the SPEC's estimate.
- Test counts and results claimed by the workers (f1: `tools/mine.sh`, 73 tests; f2: 8 tests): docs/briefs/m17/hud4c/run.log records only "result 0" for f1 and f2 (lines 84-85); I did not run tests, and this review is read-only.
- Pixel equivalence of the tile painter after the move: compared by reading the base and the new code only; no render or test.
- `dart format` and `dart analyze` on the changed files: not run.

## Commit message — a draft

review: hud4c wave 2 (f1, f2) review report

Reviews f1 (CityHudInfo, _HudPieces, phone pill test) and f2 (tile move,
dial ring tests) against the guidelines, the review rules and their briefs.
Three must findings: the pill test checks a constant, not the pill's width;
the city_marks comment calls an unmeasured Fredoka width "measured"; the ring
tests pass on the base. Findings only; no code changed.

Co-Authored-By: Claude Haiku 5.5 <noreply@anthropic.com>

## Status row

hud4c wave 2 (f1, f2) reviewed, verdict needs Claude: 3 must, 2 should, 1 could. Done: the CityHud and tile moves read clean. Open: the real-font phone clearance (needs a Fredoka render), the pill test and comment (must), the ring tests' tests-first exemption (must), `_minOutlinePx` in three files, the f2 report's file count.

## Delete

- none
