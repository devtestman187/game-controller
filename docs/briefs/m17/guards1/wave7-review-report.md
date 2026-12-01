# guards1 wave 7 review: g2b2 and x2fix

## Summary

needs Claude: x2fix has a must-pass suite failing that its report does not confirm as pre-existing; g2b2 is clean as a copy.
Counts: must 1 · should 4 · could 4.
g2b2 `tools/verify-batch.sh` and its test hunk are byte-identical to the evidence (blob ids d7a58fa9 and 2e028816 match the diff headers in g2-try3.diff), so the code is the evidence code.
1. x2fix: run-wire-test is 5 of 12 failing, reported as an environment issue, not checked against base (x2fix-report.md:37).
2. g2b2: the UNKNOWN check reads only the stop cell, but the header says "no UNKNOWN row" (verify-batch.sh:29, :142).
3. Both reports lack the `## Summary` block that run-findings.md lists; g2b2 gives no seconds for the test script.

## Findings

- **must** docs/briefs/m17/guards1/x2fix-report.md:37 run-wire-test, a must-pass suite in x2fix.md, fails 5 of 12 and the status row (line 76) still says done; the cause (`result 127`) is unconfirmed → confirm the 5 failures also occur at the parent of x2fix's commits in a clean worktree, or stop x2fix and report it.
- **should** tools/verify-batch.sh:29 the header says "no UNKNOWN row", but line 142 tests only the stop cell (`$4`), so a row with UNKNOWN in total or counted and 0 in stop passes → test all three cells in line 142 and add a case to verify-batch-test.sh, or narrow the header to "stop cell".
- **should** docs/briefs/m17/guards1/g2b2-report.md:1 no `## Summary` block, which run-findings.md lists as a finding → add the block as the brief template requires.
- **should** docs/briefs/m17/guards1/x2fix-report.md:1 no `## Summary` block, which run-findings.md lists as a finding → add the block as the brief template requires.
- **should** docs/briefs/m17/guards1/g2b2-report.md:35 the brief asks for the test script's seconds (under 90 s) and the report gives none → measure it with the wave's timer and write the seconds in the report.
- **could** tools/verify-batch.sh:158 the regex `(^|/)(lib|test)/.*\.dart$` also matches a `test/` folder anywhere in the tree (e.g. `docs/x/test/y.dart`), wider than the header's "lib/ or test/ (any package)" → anchor it to package roots, e.g. `^(packages/[^/]+|controller_app|tv_test_app)/(lib|test)/.*\.dart$`.
- **could** tools/verify-batch.sh:161 `grep -qF "$s8"` on done.txt is a substring match → use `grep -qwF` so an 8-character sha must match a whole word.
- **could** tools/verify-batch.sh:28 the new header line is 121 columns (the only line over 120 in the file) → rewrap to 120.
- **could** tools/verify-batch.sh:131 and tools/tests/verify-batch-test.sh:119 the comments name the job label "guards1 g2", which goes stale → say why the check is guarded, not which job added it.

## Decisions to confirm

- tools/verify-batch.sh:142 a preflight row whose log says `no log` is exempt from UNKNOWN; this is written only in the header, so confirm it is wanted.
- tools/verify-batch.sh:145 and :162 an `owner:` line in REVIEW.md or REPORT.md waives a STOP row (by job name, whole word) or a hand commit (by any 8-character sha in the line), with no check on what the owner line says → confirm free-text waivers are intended.
- tools/verify-batch.sh:131 both checks are SKIP unless run.log has the guard line, so they run only on batches the runner marks; wiring stays open, as the brief says.
- tools/tests/run-wave-lib.sh:145 run_jobs limit is 30 s; case 1 took 16 s and 19 s (x2fix-report.md:29), an 11 s margin → confirm 30 s is wanted at that margin.

## Could not check

- No test was re-run by me; all red and green outputs and the seconds are from the workers' reports.
- x2fix cases 1-4 against 039fc63d: I compared the printed text by eye and found no difference; I did not diff the whole lib against 039fc63d.
- Owner decisions "1A, 2B, 3A" are cited in both briefs but their text is not written in them, so I could not check that the code matches them.
- g2b2's logic was judged by reading; the evidence code was never run here.
- I used the extracts of coding-guidelines.md and review-rules.md, not the full files.

## Commit message — a draft

guards1 wave7 review: report on g2b2 and x2fix

Reviews the guards1 g2b2 (verify-batch refusals and handcommit checks) and
x2fix (run-wave-lib fixture exit, run_jobs 30 s, case 5) jobs against their
briefs, the coding guidelines and the review rules.
Findings: x2fix run-wire-test 5 of 12 failing, not confirmed against base
(must); g2b2 UNKNOWN header and code disagree; both reports lack a Summary.
No code changed; this report is the only file written.

## Status row

guards1 wave7 review: done, verdict needs Claude. Open: confirm x2fix run-wire-test failures predate x2fix; fix g2b2 UNKNOWN header/code mismatch; add Summary blocks to both reports; measure g2b2 test seconds.

## Delete

- none
