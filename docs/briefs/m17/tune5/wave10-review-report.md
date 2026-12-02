# Wave 10 review of f1 (split night_sim.dart)

## Summary

Verdict: small fixes.
Counts: must 1, should 5, could 1.
1. must: f1-report.md has no review-rules part A self-check (A1 to A6), so the job's report answers none of them.
2. should: three doc links in night_types.dart do not resolve in that file (lines 11, 54, 122); the analyzer does not flag them.
3. should: the test runs are reported as counts only; the brief asked for the green run output before and after.

## Findings

- **must** docs/briefs/m17/tune5/f1-report.md:1 The report has no answers to review-rules part A (host setups, kept state, state combinations, folder, stop-rather-than-overstep, looks); "not affected" is an answer, silence is not → add the six part A lines, one each, each with the test or the reason it is not affected.
- **should** tools/sim/night_types.dart:122 `[rankPlazaFirst]` is not in scope in this file (it lives in plaza_rank.dart and is not imported) → make it plain text, or import plaza_rank.dart for the link.
- **should** tools/sim/night_types.dart:54 `[simulateNight]` is not in scope in this file (it lives in night_sim.dart) → make it plain text. The job's report did not mention this one.
- **should** tools/sim/night_types.dart:11 `[_Night.playGame]` points at a private class in another file, so the link is dead in night_types.dart → make it plain text (for example "the game loop of the night simulator").
- **should** docs/briefs/m17/tune5/f1-report.md:23 The brief (step 5) asks for the green run quoted before and after; the report gives only "13 files PASS, no FAIL" → quote the last lines of the `sim-test.sh` output for each run.
- **should** docs/briefs/m17/tune5/f1-report.md:1 The report has no Summary block in its first 40 lines (run-findings.md lists this for f1) → add a Summary block at the top.
- **could** tools/sim/night_types.dart:1 The header is a `///` doc comment placed before the imports, and plaza_rank.dart:1 does the same; the brief asked for a one-line header comment → use `//` so the line is not read as a doc comment.

The moved code is text-identical to the removed lines in the diff (NightConfig, NightResult, PlazaStanding, rankPlazaFirst, _comparePlazaFirst). night_sim.dart is 358 lines (read at :358). The `strategies.dart` import removed from night_sim.dart is not used there (no `Strategy` in that file). No empty trailing lines in the new files.

## Decisions to confirm

- The job ran `tools/fmt.sh` on the three files only, not on `tools/sim` as the brief's step 4 says (f1-report.md question 2). Confirm that the narrower scope is accepted.
- The job left the unresolved `[rankPlazaFirst]` link in place and asked the owner (f1-report.md question 1). Findings 2 and 3 above propose the fix; confirm which one.
- night_sim.dart now re-exports both new files, so it is the hub for every name in the moved code. This is what the brief asked for; no importer changed.

## Could not check

- The 13-file `tools/tests/sim-test.sh` result: no run output was in the files I could read, and this review runs no tests.
- `dart analyze` and `tools/mine.sh` results: not run (read-only review); the job's report claims "No issues found" and I did not confirm it.
- Test-value checks: none, since the job has no new test (exempt as a pure move).

## Commit message — a draft: a subject line under 72 characters, a blank line, then at most 8 lines on what changed and why.

None. This review changes no code; it writes only this report.

## Status row — one line for the milestone's STATUS.md: what is now done, and what is open.

tune5 wave10 review of f1: done; verdict small fixes (1 must: f1 report lacks review part A self-check; 5 should: three dead doc links in night_types.dart, report lacks Summary block and quoted test runs). Open: those fixes, not yet made.

## Delete

- none
