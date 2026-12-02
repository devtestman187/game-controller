# Review of wave2 (t0): tune5 t0, tools/sim/*_test.dart run with `dart run`

Read-only review of commit range 2e98ed6c..30d2ac3e: tools/mine.sh, tools/run-steps.sh, tools/tests/sim-steps-test.sh (new), against docs/briefs/m17/tune5/t0.md, t0-report.md and run-findings.md. No code changed; the three test suites were not run by this review.

## Summary

Verdict: small fixes. Counts: 0 must, 2 should, 3 could.
Top findings:
1. should: tools/mine.sh:13-15 header still describes the test run without the new sim path (the header the t0 report flagged).
2. should: tools/run-steps.sh:87 is a one-line `case` in a subshell, about 200 columns; readable only by reading it closely; a helper would need lines the 250-line limit does not allow.
3. could: tools/mine.sh:315 prints the count of sim files as `package(s) tested`, and the new test asserts that label (tools/tests/sim-steps-test.sh:79-80).

## Findings

- **should** tools/mine.sh:13-15 The header says tests run are the touched `*_test.dart` files and the package test/ matches, one `flutter test`/`dart test` per package; the new `tools/sim/*_test.dart` path runs `dart run` from the root and is not mentioned → add one sentence naming tools/sim scripts and `dart run` (pass = exit 0).
- **should** tools/run-steps.sh:87 The sim choice is a 200-column one-line `case` inside `if ! ( ... )`, the only line of this kind in the change; the reader must parse the nested `&&` and `;;` to see the two branches → split it over lines or move the choice into a helper; the file is at 249 of 250 lines (Grep count), so the owner must decide whether the split limit moves first (see Decisions).
- **could** tools/tests/sim-steps-test.sh:79-80 Case 1 asserts `1 package(s) tested` for a sim file, but mine.sh:315 counts sim files in `tested` (run_sim_test, mine.sh:261), so the label overstates → change the RESULT label wording in mine.sh:315 and the assertion with it.
- **could** tools/mine.sh:282 and tools/run-steps.sh:87 The pattern `tools/sim/*_test.dart` in a shell `case` also matches nested folders (`tools/sim/a/b_test.dart`), while tools/tests/sim-test.sh:10 `for f in tools/sim/*_test.dart` does not → use the same match in all three, or state the difference in the header.
- **could** tools/run-steps.sh:86 For a sim path `$t`, `pkg=${t%%/test/*}` is the whole path (run-steps.sh:83), so `grep -q 'sdk: flutter' "$pkg/pubspec.yaml"` reads a file that cannot exist; it is silent and harmless, but it is dead work → move the grep into the non-sim branch, or leave it with a note.


## Decisions to confirm

- tools/run-steps.sh:87: the one-line choice (about 200 columns, brief item 3 and t0 report decision) was kept to hold the 250-line limit. Why it matters: the shell has no 120-column rule in the guidelines, but the line is hard to review; the owner should decide whether the split limit or the line length wins.
- tools/mine.sh:315 and tools/tests/sim-steps-test.sh:79-80: a sim file counts as one `tested` (brief item 2 asked for it). Why it matters: the RESULT line says `package(s)`; the label now overstates what was counted.
- Nested-folder match (see could finding above): the brief named the glob `tools/sim/*_test.dart` from sim-test.sh; the nested match in mine.sh and run-steps.sh goes beyond it. Why it matters: a nested file would run in mine.sh and the runner but not in sim-test.sh.
- No hidden decision found. The decisions in t0-report.md are all listed; a package whose only touched tests are sim files runs no `dart test` (mine.sh:286) is listed in its Summary.

## Could not check

- The three suites (sim-steps-test 5/5, mine-test 17, run-jobs-split-test 13) were not run; the red run (4 of 5 FAIL on the old code) and the counts are unverified.
- run-jobs-split-test.sh's "fewer than 250 lines" limit was not read; the 249 count is from Grep.
- Test-style comparison with mine-test.sh and the sourcing pattern in run-gate-test.sh / run-wave-lib.sh were checked only by Grep for the header and the `pass`/`fail`/`report` helpers.
- not read: docs/coding-guidelines.md (searched with Grep for column, shell and leftover rules only); docs/review-rules.md was read in full.
- docs/project-notes.md: not read (not in this job's read list).

## Commit message — a draft

(None: this review changes no code. The report is the only change.)

## Status row

wave2 t0 reviewed: 0 must, 2 should (mine.sh header; run-steps.sh:87 long line), 3 could; verdict small fixes. Open: header sentence, the sim choice's layout, and the owner's decisions on the 250-line limit and the RESULT label.

## Delete

- none
