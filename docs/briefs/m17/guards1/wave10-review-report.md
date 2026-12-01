## Summary

Verdict: needs Claude (the must is a red-first decision; the rest are small fixes).
Counts: must 1 · should 2 · could 5.
Scope: one job (g2e). Commit aba48978 changed two files, both in its allow:.
Read: g2e.md, g2e-report.md, the new test file (whole, from the commit diff), coding-guidelines.md, review-rules.md, run-findings.md.
Top three:
1. Case (f2) passes on the unwired runner by design, and no case has a red control, so the file does not yet show it guards the wiring.
2. Cases (f) and (f2) compare only a cut prefix of the RESULT line (`cut -c1-69`, `cut -c1-60`).
3. The g2e report has no review-rules part A self-check.

## Findings

- **must** tools/tests/run-wave-refusals2-test.sh:71 Case 3 (f2) passes on the unwired runner by design (g2e-report.md:9) and no case was run against the old code, so none is shown to guard the wiring → run the red control of all three cases on main's unwired runner in a scratch copy and attach the RESULT lines, or record an owner decision that the file is exempt.
- **should** tools/tests/run-wave-refusals2-test.sh:61 Cases 2 and 3 check only a prefix of the last line (`cut -c1-69` at :61, `cut -c1-60` at :72), so the job names and the rest of the STOPPED text are never checked → compare the whole last line with its full expected string, as case 1 does at :48.
- **should** docs/briefs/m17/guards1/g2e-report.md:11 The report has no review-rules part A self-check (A1 to A6, one line each with its test), which coding-guidelines §11 asks for → add the six lines, "not affected" where true, each with the test that shows it.
- **could** tools/tests/run-wave-refusals2-test.sh:14 The comment line is 129 columns, over the 120-column limit → wrap it onto two lines.
- **could** tools/tests/run-wave-refusals2-test.sh:42 `export STUB_REVIEW_REFUSE` is never cleared, so it stays set for cases 2 and 3 (harmless now, as they pass `--no-review`) → clear it at the end of case 1.
- **could** tools/tests/run-wave-refusals2-test.sh:9 The header says "the fixture of run-wave-test.sh", but the fixture lives in run-wave-lib.sh (sourced at :24), and the job tag "guards1 g2e" at :3 is history, not why → name run-wave-lib.sh and drop the job tag.
- **could** docs/briefs/m17/guards1/g2e-report.md:7 "the run took under the limit" is not measured anywhere in the report → say it was not timed, or give the measured seconds.
- **could** docs/briefs/m17/guards1/g2e-report.md:41 The commit subject (already in aba48978) is 72 characters, not under 72 → shorten it in the next commit message for this change; no rewrite of history.

## Decisions to confirm

- Red-first exemption for the whole file (g2e-report.md:9): accepted because the runner already has the wiring. This is why the first finding is a must; Claude or the owner decides.
- Renumbering the cases 9/10/11 to 1/2/3 and keeping the (e)/(f)/(f2) tags (g2e-report.md:8): cosmetic, fine if Claude agrees.
- No format check on the bash file (g2e-report.md:15): no formatter covers it, so the job accepted that.
- The `/tmp` fallback in the mktemp line (test :21): copied from the existing file; it is dev tooling, so accepted.

## Could not check

- The unsets, cd, trap, source and helpers (test :16–:35) match run-wave-refusals-test.sh:1–39: that file was not read.
- The three cases match the evidence hunk g2-try3.diff:254–294: not read.
- Any red result: no test was run, so no case is shown to fail on the old code.
- run-wave-lib.sh: the stub behaviour (STUB_REVIEW_REFUSE, leftover:, src/a.dart fixture) and the 30 s limit: not read.
- run-findings.md: its 4 lines are about other jobs; none is about g2e.
- The 25-call budget of the job: not visible from here.

## Commit message — a draft

Add wave10 review report for guards1 g2e

Records the review of guards1 g2e (commit aba48978) against the coding guidelines, the review rules
and its brief. Verdict: needs Claude. Must: cases (e), (f) and (f2) have no red control, and (f2)
passes on the unwired runner by design. Should: cases (f) and (f2) check only a prefix of the
RESULT line; the g2e report has no part A self-check.
Co-Authored-By: Claude Haiku 5.5 <noreply@anthropic.com>

## Status row

guards1 wave10 review (g2e): done, report written, verdict needs Claude (1 must: no red control, f2 passes unwired by design; 2 should: prefix-only RESULT checks, no part A self-check); open: owner decision on the red-first exemption, red control on main's unwired runner, the fixes.

## Delete

- none
