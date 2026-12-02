## Summary

Verdict: small fixes
Counts: must 2 · should 7 · could 2
1. Two new-test sets pass on the old code: run-turn-cap-test.sh cases 2 and 3 (:55, :62) and refusals-test.sh :168-171 (must; label as guards or add red-first cases).
2. The grep-only gate in refusals.dart:283 (`isGrep &&`) has no test; removing it keeps all nine k7 cases green (should).
3. f1-report.md has no `## Summary` or `## Hand-over`, and its green claim for verify-batch-test.sh covers only the last 30 lines (should).

## Findings

- **must** tools/tests/run-turn-cap-test.sh:55 and :62 — cases 2 (31 turns, rc 1) and 3 (30 turns, rc 1) pass on the old code (k9-report.md:17 says so), so they are not red-first tests → say in the report that they are regression guards, or replace them with cases red on the old code (Claude decides).
- **must** tools/tests/refusals-test.sh:168-171 — `stop-git-diff-quoted-output` (168) and the three `counted-git-*` cases (169-171) pass on the old checker too (k7-report.md:17 says so for 168) → label them as guards in the report, or Claude decides.
- **should** tools/refusals.dart:283 — the `isGrep &&` gate on the `-O` and `--op` checks has no test, so removing it leaves all nine cases green and `git log -O x` would STOP → add `denial counted-git-log-O COUNTED 'git log -O x'` after refusals-test.sh:171.
- **should** tools/run-wave.sh:102 — the header says over the cap with any other result is a park line and 1, but :120-125 applies the over-cap path to rc 1 with a Summary and returns 0 → name the over-cap applied path in the header.
- **should** tools/tests/run-turn-cap-test.sh:48-52 — no case covers at the cap with a result other than 0 or OVER_CAP_RC, which run-wave.sh:114 returns 0 for → add `turn_case at_cap_other 30 30 2` expecting RETURN 0 and no park.
- **should** docs/briefs/m17/tools6/f1-report.md:1 — there is no `## Summary` block and no `## Hand-over` (COMMON.md requires both; run-findings.md already names the missing Summary) → add both to the report.
- **should** docs/briefs/m17/tools6/f1-report.md:22 — the verify-batch-test.sh green claim rests on `tail -n 30` only (the report says so), while the status row says the tests are green → confirm the full output before the row says green.
- **should** docs/briefs/m17/tools6/k9-report.md:9 — "was 243 before" is wrong: `git show 01207b5d:tools/run-wave.sh` has 241 lines and the diff adds 3 (now 244) → correct the figure to 241.
- **should** docs/briefs/m17/guards1/refusals-rules.md:20 — the git rule still lists only `--output`, `--output=` and `-c`, but refusals.dart now also STOPs `--outp*`, grep `-O` clusters and grep `--op*` → update that rule line (outside k7's allow list; Claude decides).
- **could** docs/briefs/m17/tools6/k9-report.md:32 — says the condition is at :111; it is at tools/run-wave.sh:114 (:111 is the `case $cap` line) → correct the location.
- **could** docs/briefs/m17/tools6/f1-report.md:8 — the killed fixture is at tools/tests/verify-batch-test.sh:195, not 194 → correct the line.

## Decisions to confirm

- k9: a job at exactly the cap with rc 1 is now over (owner's Dec 1 rule); the note then reads "used 30 turns, over its cap of 30", which is unchanged and reads oddly (k9-report.md Questions 1).
- k9, k7, f1: none of run-turn-cap-test.sh, refusals-test.sh or run-refusals-test.sh runs in a gate, and mine.sh skips bash tests (k7-report.md:48), so a regression is silent (k9 Questions 2).
- k7: `--out` and `--ou` are not STOP, because the brief said `--outp`; and the `-O` check fails closed on any single-dash grep word containing O, including values such as `-Oops` (k7 Questions 1-2).
- f1: run-refusals-test.sh:72 restores the shared refusal-stops.txt by hand, and writes a blank line when the file was empty; a per-case file avoids both (f1 Questions 2).
- f1: killed rows of review jobs now carry kind `killed` (f1 Questions 3); confirm that the review rows should have it.

## Could not check

- No test was run: this is a read-only review and the test scripts are not in my allowed commands. Test results are the reports' claims, checked only against the code.
- tools/tests/verify-batch-test.sh full output: f1 saw only its last 30 lines, and I did not run it.
- docs/coding-guidelines.md: not opened. In the diff's added lines I found no TODO, print or commented-out code; no line of the eight changed files is over 120 characters.
- docs/review-rules.md: headings and COMMON.md only. Part A is checked against the code; part B does not apply (shell only).
- tools/tests/run-wave-refusals-test.sh, run-jobs-split-test.sh, run-limits-wire-test.sh: their RESULT lines are not checked.
- docs/briefs/m17/tools6/k1-report.md:58-59 and the run-refusals.sh header (lines 1-8), named in f1's suggestions: not checked.
- docs/flash-digest.md:33-34, docs/driver-kit.md:54-57, docs/flash-framework.md:104: read at the matched lines; they do not state the at-cap rule, and I did not judge them wrong.

## Commit message — a draft

docs(m17/tools6): wave 3 review report (k9, k7, f1)

Review of the wave 3 jobs against their briefs, the coding guidelines and the
review rules. Read-only: only this report is new. Findings: two new-test sets
pass on the old code (run-turn-cap cases 2-3, refusals guards), the grep-only
gate in refusals.dart has no test, f1's report lacks Summary and Hand-over,
and two report figures are wrong (k9 run-wave.sh size, k9 condition line).

## Status row

tools6 wave 3 review (k9 k7 f1): done, verdict small fixes (2 must, 7 should, 2 could); open: Claude to act on the findings, label or add the guard tests, the grep-only gate test, the turn_cap header, and f1's Summary and green claim.

## Delete

- none
