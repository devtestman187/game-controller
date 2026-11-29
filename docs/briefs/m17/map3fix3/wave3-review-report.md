# wave3 review of gate1 (map3fix3)

Read-only review of commit d2fe3abb (gate1) against gate1.md, the coding guidelines, review-rules.md and run-findings.md. No code or document was changed; this report is the only file written. Line numbers are the current files unless marked "old" (git 301799aa).

## Summary

- **Verdict: needs Claude.** Counts: must 2, should 6, could 6.
- Must: two checks were deleted from `city_gate_test.dart` (previous-tile head clearance and the Plaza-name overlap, old lines 173-220) although gate1.md item 5 says update, not delete.
- Must: `gate1-report.md` has no review-rules part A self-check, which guidelines §11 requires.
- Should: the sign clearance test measures a second copy of the pole corners (`city_gate_art.dart:53-58`), not the drawn pole, so the report's "checks what is drawn" is untrue for the pole.

## Findings

- **must** `packages/party_host/test/city/art/city_gate_test.dart:302` The previous-tile token-head clearance and the Plaza-name overlap checks (old file lines 173-220, `git show 301799aa:…/city_gate_test.dart`) are deleted and nothing replaces them, though the brief says update, not delete → restore both against the placeholder table, or get Claude's decision to drop them.
- **must** `docs/briefs/m17/map3fix3/gate1-report.md:1` The report has no answer to the review-rules part A self-check (hosts, kept state, combinations, folder, stop, every look), which guidelines §11 requires → add those six one-line answers, each with its test.
- **should** `packages/party_host/lib/src/city/art/city_gate_art.dart:53` `cityGateSignPoints` recomputes the pole's top, half-width and four corners (lines 54-57) that `_paintPole` (lines 161-167) draws, so a change to the painted pole does not move the tested points, though the report says the test "checks what is drawn" → have `_paintPole` and `cityGateSignPoints` share one corner helper.
- **should** `packages/party_host/lib/src/city/art/city_gate_art.dart:113` The hanging plank's `length` is its v-extent (the plank's width, 0.047 of a tile edge), not its length along the span (u-extent, 0.6 of an edge), so the drop is about 0.019 edge instead of the 0.24 that "40% of a plank's length" (line 18, and the report) gives; the reach is 0.037 edge → use the u-extent, or correct line 18 and the report, which is Claude's decision (see Decisions).
- **should** `packages/party_host/test/city/art/city_gate_test.dart:100` No test fails if the red sign, the "!" or the hanging plank is not painted: closed ≠ open still holds from the planks alone → add pixel probes: `CityPalette.bad` inside the sign triangle, and `CityPalette.woodDark` at the hanging plank's free end.
- **should** `packages/party_host/test/city/art/city_gate_head_test.dart:86` The head test still models the deleted tail (`_tailShare`, the triangle `a`/`b`/`tip` at lines 88-98, and the "tail" reason at line 100), so it checks a shape that no longer exists → remove the tail branch; the file is not in gate1's allow list, so this needs Claude's OK.
- **should** `packages/party_host/test/city/art/city_gate_test.dart:179` The test name uses "centre" (also comments at lines 21, 24, 110, 120); MUSTHAVES.md line 17 says "center" → rename to "center" in these lines.
- **should** `docs/briefs/m17/map3fix3/gate1-report.md:11` The report says "I did not print computed values", but guidelines §9 requires every computed expectation to be reported → list the values, e.g. the tile-0 sign corner at 37.8 stage units from the head center against the 37-unit ring, for every road and frame.
- **could** `packages/party_host/lib/src/city/art/city_gate_art.dart:53` `cityGateSignPoints` is public in `lib/` and its only callers are the tests (`city_gate_test.dart:291`, `:360`), which is a test hook → make it private if the test can reach it another way, or keep it and say why.
- **could** `packages/party_host/test/city/art/city_gate_test.dart:213` The size tests re-derive the font and spacing formulas from copies of the constants (`_spacingShare` line 46, `_fontShare` line 49), so a wrong constant in both places passes → assert literal values computed by hand (e.g. phone 42 × 0.5 = 21 units).
- **could** `packages/party_host/test/city/art/city_gate_test.dart:120` The "paints at the centre" test asserts only that the pixel at the pill's center is not the backdrop, which any filled shape passes → assert the fill colour there (as the test at line 363 does) or drop it as duplicate.
- **could** `packages/party_host/test/city/art/city_gate_test.dart:172` The no-tail test probes two single pixels, so a tail that misses both passes → scan the band between the pill's bottom and the tile center.
- **could** `packages/party_host/lib/src/city/art/city_gate_anchors.dart:31` The anchor table checks `tiles.length`, while `city_gate.dart:21` keeps a second copy of the 5-tile limit (`cityGateLastTile`) → use one constant for both.
- **could** `docs/briefs/m17/map3fix3/run-findings.md:2` The report has no Summary block in its first 40 lines, as run-findings already records; it is still missing → add one.

## Decisions to confirm

- The hanging plank is sized from the plank's width, not its length (`city_gate_art.dart:113`). Either reading may be what Claude meant; the drawn hang is a sliver at this size.
- The tile-0 sign clearance is 37.8 stage units against the 37-unit ring, a margin of 0.8 units. It holds for every road and frame because every offset scales with `stage.unit`, but the margin is thin.
- All 40 anchor entries are one placeholder (`city_gate_anchors.dart:12`). The previous-tile and Plaza-name checks cannot be trusted until anchors1 replaces it, which is why finding 1 matters.
- Four tests were dropped, not updated: previous-tile clearance, Plaza-name overlap (old 173-220), below-tile cover (old 253-283) and outward half-width (old 284-318). The last two pinned removed geometry; the first two still apply to the new pill.
- `cityGateSignPoints` is public (see the could finding above).

## Could not check

- No tests or analyzer were run; this review is read-only and runs no checks. Whether each new test fails on the old code is unverified.
- `city_gate_head_test.dart` and `city_overlay_painter_test.dart:328` were not run; the report's "passes" is unverified.
- The look against the mockup (MUSTHAVES 1A) was not checked; no artifact access.
- Gate tests use only the TV look (`city_gate_test.dart:68`). The code reads no look-dependent size for the pill or sign, so rule A6 looks unaffected, but the menu look was not exercised.
- Format conflict: the brief asks for four sections only; the task asks for three closing sections too. Both are written.

## Commit message — a draft

review: map3fix3 wave3 gate1 findings (report only)

Read-only review of gate1 (d2fe3abb) against its brief and the guidelines.
Two musts: deleted previous-tile and Plaza checks, and no part A self-check.
Six shoulds and six coulds are listed in the report. No code changed.

## Status row

wave3 review of gate1: needs Claude (2 must, 6 should, 6 could); open: restore the deleted checks, add the self-check, decide the hanging-plank size, remove the tail from the head test (outside allow).

## Delete

- none
