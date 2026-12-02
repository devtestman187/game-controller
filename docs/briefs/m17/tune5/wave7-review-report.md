# wave7 review of tune5 t2c (read-only)

## Summary

Verdict: needs Claude
Counts: must 2, should 3, could 3
1. The brokeStops checks pass if every stop counts as broke (tools/sim/arrival_test.dart:245-252); the zero case is untested.
2. tools/sim/night_sim.dart is 527 lines, over the 400 hard limit; the job added 89 lines to a file already at 438 (night_sim.dart:253).
3. simulateNight is 81 lines (night_sim.dart:159-239) against about 40, and the lone-leader check passes on 0 nights (arrival_test.dart:216-219).

## Findings

- **must** tools/sim/arrival_test.dart:245-252 The brokeStops checks (range 0..games and total > 0) also pass if every player is counted broke at every stop, and nothing tests the zero case the brief's item (d) asks for → add a check with a tile price no player can meet (every count must equal the games played) and a check for a player who always holds enough; the second needs a price the rules allow (tileCost 0 throws at packages/party_host/lib/src/city/rules.dart:205), so decide that with the owner.
- **must** tools/sim/night_sim.dart:253 The file is 527 lines (438 before this job, already over the 400 hard limit), and the job added the V3 ranking to it instead of splitting it (coding-guidelines: split along a seam in the same job) → move `PlazaStanding`, `rankPlazaFirst` and `_comparePlazaFirst` (night_sim.dart:241-286) to a new file in tools/sim; that file is outside the allow list, so this needs the owner's OK.
- **should** tools/sim/night_sim.dart:159 `simulateNight` is 81 lines, about twice the 40-line guideline → extract the per-game arrival and broke bookkeeping (night_sim.dart:176-196) and the V3 build (night_sim.dart:203-215) into named helpers.
- **should** tools/sim/arrival_test.dart:216-219 The lone-leader equality check passes with `loneLeaderNights` = 0 (INFO line 228 prints 0 of 300), so it asserts nothing → assert `loneLeaderNights > 0`, or add a hand-built ranking where one player alone has the most tiles.
- **should** docs/briefs/m17/tune5/t2c-report.md:5 The Summary says "no existing value changed", but the only check of existing fields (arrival_test.dart:256-280) compares champions with rankFinal over the same numbers; no test compares against the old outputs → reword to "V0 champions still equal the rankFinal place-1 ids (tested)".
- **could** tools/sim/arrival_test.dart:186 and 209-211 The non-empty check is always true, because a ranking of one or more players always has a place 1 → drop it or check the size.
- **could** tools/sim/arrival_test.dart:188-197 The wiring check runs the same `rankPlazaFirst` expression that `simulateNight` uses, so it checks a copy of the code, not the wiring → keep it only with a comment, or delete it.
- **could** docs/briefs/m17/tune5/t2c-report.md:19-25 The red run fails at compile time (missing symbols), not on assertions → say so next to the red run; it is still a valid red.

## Decisions to confirm

- tools/sim/night_sim.dart:193-196 Arrivals in the same stop tie in V3 and fall to distance, then Bolts. The app's real order within a stop may differ; the owner should confirm that the tie rule is what the V3 chain means.
- tools/sim/night_sim.dart:176-178 brokeStops also counts a player whose road is already complete (no tile left to buy), although the brief said "could afford no tile" for a player who needs a tile. Confirm whether finished players count.
- tools/sim/arrival_test.dart:245-252 The dropped tileCost-0 case (brief item (d)) is not done; the report says so (Question 3). Confirm the gap is accepted or fix it with the findings above.

## Could not check

- Not run: sim-test.sh, dart analyze, fmt, mine.sh. The numbers 142, 0 lone-leader nights, 1344 broke stops and 527 lines are taken from the report and from reading the files; I did not recompute them.
- Why 0 of 300 nights had one player alone on the longest road: not measured (worker Question 2).
- docs/coding-guidelines.md: read by grep and through the worker extract, not whole.
- docs/briefs/m17/tune5/run-findings.md: has entries for wave1-t0b and t1a only; none for t2c, so no "passes on the old code" finding comes from it.
- night_sim.dart: read whole, not as a diff (the diff stat shows 89 added lines and no removed lines).

## Commit message — a draft: a subject line under 72 characters, a blank line, then at most 8 lines on what changed and why.

docs: review of the tune5 t2c wave (sim Plaza arrival, V3, broke stops)

Read-only review of the t2c commits against the coding guidelines, the review
rules and the t2c brief. Findings: brokeStops checks pass on a wrong count;
night_sim.dart is 527 lines (over 400) and simulateNight is 81 lines; the
lone-leader check asserts nothing on 0 nights. No code changed.

## Status row — one line for the milestone's STATUS.md: what is now done, and what is open.

tune5 wave7 review of t2c: done, verdict needs Claude (2 must, 3 should, 3 could); open: brokeStops zero-case test, night_sim.dart split (new file needs owner OK), simulateNight length, lone-leader check.

## Delete

- none
