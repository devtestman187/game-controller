# Review of wave4 (g3t): gate pick shows the 6 furthest ahead

## Summary

- Verdict: **small fixes**
- Counts: 1 must, 3 should, 3 could
- Top three:
  1. `g3t-report.md` has no review-rules part A self-check (A1–A6), which guidelines §11 requires.
  2. `stop_controller.dart:178` now refuses a gate pick of a capped-out rival; no test or decision covers it.
  3. `stop_gate_test.dart:110` and the other stop suite were not run, although both files are in `allow:`.
- Code checks: files are 72 and 247 lines; no line over 120 columns; no print, TODO or commented-out code in the diff; the lib diff adds no numeric literal; the tie-break is correct (`gate_round.dart:45`).
- Expected lists in the tests (e.g. `gate_round_test.dart:149-153`) check out by hand against the tile counts in the report.

## Findings

- **must** docs/briefs/m17/gate3a/g3t-report.md:1 The report has no review-rules part A self-check (A1 host setups, A2 kept state, A3 combinations, A4 folder, A5 stop, A6 looks), and guidelines §11 requires one line each → add the six one-line answers, each with its test or "not affected" and the reason.
- **should** packages/party_host/lib/src/city/stop_controller.dart:178 `gateRivals(...).contains(target)` now refuses a pick of a rival the cap dropped (the card was never shown), so no gate is placed and the round still goes on to Build; no test covers this and the report does not mention it → add a test in `stop_gate_test.dart` (allowed) or list it under Decisions in the report.
- **should** packages/party_host/test/city/gate_round_test.dart:107 The test name "are every other player in slot order" states the old rule; `gateRivals` now sorts furthest first and passes only because all rivals have 0 tiles → rename to "are every other player, furthest ahead first, ties in slot order, never the winner" and give it a rival with tiles.
- **should** packages/party_host/test/city/stop_gate_test.dart:110 `expect(..., ['gate:b', 'gate:c', 'gate:d'])` is in an allowed file the worker did not run. I found no tile builds in this file, so the order probably holds, but it is unconfirmed → run the stop suites once and report the result.
- **could** packages/party_host/test/city/gate_round_test.dart:155 The tie test repeats the assertion of the first test (lines 149–153 already require the exact list with `p7` in and `p8` out) → fold it into the first test, or keep it and say it is the tie rule on its own.
- **could** packages/party_host/test/city/gate_round_test.dart:168 The "six or fewer" test uses five eligible rivals; the brief names six (the boundary where the cut does nothing) → add a case with exactly six eligible rivals.
- **could** packages/party_host/test/city/gate_round_test.dart:130 `buildTiles` loops `while (night.bolts(id) < night.rules.tileCost) night.saveBolts(id);`; if `saveBolts` ever added no bolts, the test would hang instead of fail (`city_night.dart:150` adds `rules.saveBonus`) → bound the loop, or fund the player through a direct call.

## Decisions to confirm

- The cap and the furthest-first order live in `gateRivals` (`gate_round.dart:36-48`), not in `gateTargets` in `rules.dart`. Why: `rules.dart` is outside `allow:`. Confirm this is the place the owner wants.
- The tie rule "lower seat" depends on `night.playerIds` being in seat order (`gate_round.dart:45`). The worker says this holds today; no test pins it.
- A pick of a rival outside the 6 is now refused by the host (see the stop_controller finding). The report does not list this.
- The owner rule Q-G (Nov 28: six furthest ahead, ties to the lower seat) is recorded only in the brief. `docs/decisions.md` has no row for it; guidelines §10 asks for decisions with their reason there.

## Could not check

- `docs/briefs/m17/gate3a/run.log` has no tests-first result line for g3t (its g3t lines are 42–48: phases and timings only, no "fails on the old code"). By reading, all five new tests fail on the old `gateRivals`: test 1 returns seven names, test 2 includes `p8`, test 3 includes `p2`, test 4 includes `p2` first, test 5 returns seven cards. I did not run them.
- The report's "OK 43 tests packages/party_host" and "mine.sh failed before the fix" are not verifiable from files here.
- The two stop suites were not run (see finding), so the effect of the new order on `city_stop_gate_pick_test.dart` is unknown.
- Docs: no non-brief document mentions the gate pick's rival list, so no doc is stale. `docs/decisions.md` has no gate row (see Decisions).

## Commit message — a draft: a subject line under 72 characters, a blank line, then at most 8 lines on what changed and why.

review: wave4 (g3t) gate pick rivals, findings only

Read-only review of 783fc58e against g3t.md and the coding and review
rules. Writes only this report. Findings: the g3t report lacks the
part A self-check; the stop controller refuses a pick of a capped-out
rival with no test; two tests are stale or missing a boundary case;
the stop suites named in allow were not run.

## Status row — one line for the milestone's STATUS.md: what is now done, and what is open.

g3t wave4 review: done (1 must, 3 should, 3 could); open: worker fixes for the self-check and stop-controller test, run the stop suites, record Q-G in decisions.md.

## Delete

- none
