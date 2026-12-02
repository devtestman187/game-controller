# Review of wave1-k10a: k10a, k11, k10b (tools6)

## Summary

- Verdict: small fixes
- Counts: must 0, should 11, could 3
- 1. `tools/run-guard.sh:50` `job_orphans` and its run.log line have no test, and nothing checks the call at `tools/run-wave.sh:174`.
- 2. `tools/run-wave.sh:174` runs `job_orphans` before the apply steps (`:182`, `:187`), not after the runner's last use of the job folder as brief item 5 asks (k11 lists this as decision 3).
- 3. `docs/briefs/m17/tools6/k10a-report.md:40` quotes no RESULT line for `refusals-test.sh`; the FormatException case at `tools/tests/refusals-test.sh:65` is unseen (k10a's own question 1).
- Five of the should items are 120-column overruns in lines the jobs added (`proc-sweep.sh:3`, `run-guard.sh:50`, `refusals-test.sh:65,168`, `run-refusals.sh:98`).
- Read only: no test or check was run in this review; the RESULT lines are the workers' claims.

## Findings

- **should** tools/run-guard.sh:50 `job_orphans` and its `job <j> orphans killed` run.log line have no test; the job asked for tests of each new behaviour → add a run-guard test in a new file with a fake LOGS holding a `---- flash: job worktree` line and a PROC_SWEEP_LIST, checking that the note is written once per killed process.
- **should** tools/run-wave.sh:174 `job_orphans` runs right after `wait`, before `refusals_park` (:178), `apply_safe` (:182) and `turn_cap` (:187), so it is not after the runner's last use of the job folder as brief item 5 says → move it after the last use of the folder, or confirm the placement (see Decisions).
- **should** docs/briefs/m17/tools6/k10a-report.md:40 says only "0 FAIL in the tail window" for `refusals-test.sh`, with no RESULT line, and its own question 1 says the FormatException case (`tools/tests/refusals-test.sh:65`) was not seen → run the file once and quote its RESULT line in the report.
- **should** tools/tests/refusals-test.sh:181-185 the find -fls, sed -nf and grep --file= cases pass on the old checker, but the comment at :181-182 does not label them as regression guards, which brief item 3 asks for → add the label to that comment.
- **should** tools/tests/refusals-test.sh:179 `counted-git-log-O` also passes on the old checker (k10a's own list) and sits outside the labelled block at :168-169 → label it with the others.
- **should** tools/tests/refusals-test.sh:65 the new comment line is over 120 columns → rewrap to 120.
- **should** tools/tests/refusals-test.sh:168 the regression-guard comment line (and :169) is over 120 columns → rewrap to 120.
- **should** tools/run-guard.sh:50 the new `job_orphans` header comment is over 120 columns → rewrap to 120.
- **should** tools/proc-sweep.sh:3 the new header line is over 120 columns → rewrap to 120.
- **should** tools/run-refusals.sh:98 the rewritten `refusals_end` header is over 120 columns → rewrap to 120.
- **should** tools/tests/run-refusals-test.sh:215 case 17 passes on the current guard (the k10b red was a temporary mutant), and nothing in its comment labels it a regression guard, which brief 3a asks for → add the label to its comment.
- **could** tools/tests/proc-sweep-test.sh:53-57 the new test lines are over 120 columns (and :32-36 changed lines too; the file already had long lines) → rewrap the new lines only.
- **could** tools/run-guard.sh:35 and :52 write the same `sed -n 's/^---- flash: job worktree //p'` extraction twice → move it into one helper that both call.
- **could** tools/tests/run-refusals-test.sh:227 the refusal_tree default check rebuilds the code's own formula from `$PWD` (run-refusals.sh:16) instead of the flash.sh jobs_dir rule the code cites (run-refusals.sh:15) → say in the comment at :222 which flash.sh line the default copies.

## Decisions to confirm

- `tools/run-wave.sh:174`: k11 placed the orphan kill right after `wait` (its decision 3); the brief asked for after the last use of the folder. Claude to confirm or move it (see the should above).
- `tools/proc-sweep.sh` (plain `--kill`): it still stops only this worktree's own orphans, and job-folder orphans need `--job-folder --kill` (k11 decision 2). This matches "keep today's options unchanged"; confirm.
- `tools/refusals.dart:275`: `a.startsWith('--ou')` STOPs every git word starting `--ou`, including words that are not abbreviations of `--output` (e.g. `--ours`). This fails closed and was chosen by k10a; confirm the over-block is accepted.
- `tools/tests/refusals-test.sh:65, 179, 183-185` and `tools/tests/run-refusals-test.sh:215`: these pass on the old code. The job briefs allowed them as regression guards (k10a, k10b), but the review rule calls a test that passes on the old code a must. Claude to confirm the exception.
- `tools/run-refusals.sh:43`: k10b edited this line only as a temporary mutant and reverted it. The final diff of that file shows comment lines only (checked), so no change is hidden.
- k10b question 4 (debug-leftover cases of run-wave-refusals3): the file has no debug-leftover case (grep found none) and the diff changed only its header; the leftover_park case is in `tools/tests/run-refusals-test.sh:196`. Nothing was dropped in this wave, and the new header matches the file.

## Could not check

- Not run: `tools/mine.sh`, `tools/check.sh format`, and every test script. The RESULT lines in the three reports are the workers' claims and were not re-run.
- The FormatException case (`tools/tests/refusals-test.sh:65`) and its `run` helper: the result and the rc expectation were not seen.
- The sixth FAIL line of k10b's mutant run was not seen by anyone (the k10b report says so).
- `refusal_stop_text` (`tools/run-refusals.sh:80`) and `apply_safe` / `turn_cap` were not read, so the `refusals_end` header's "naming all stop lines" and the apply-step order are not verified beyond line order.
- `docs/coding-guidelines.md` and `docs/review-rules.md` were not opened; the rules in the standing extract were used.
- `docs/briefs/m17/tools6/run-findings.md` was read: its entries are about k1, f1, wave2 and run-review, none about these three jobs, so it gives no finding here.
- 120-column checks were done with a regex on character count (`^.{121,}`), not on rendered width.

## Commit message — a draft: a subject line under 72 characters, a blank line, then at most 8 lines on what changed and why.

docs: review of wave1 k10a, k11, k10b (tools6)

Second-pair review of the three tools6 jobs against their briefs and the
coding and review rules. Findings only: no code or test changed. Verdict
small fixes: 0 must, 11 should, 3 could. The main gaps are the untested
job_orphans run.log line, the orphan kill placed before the last use of
the job folder, and the unquoted refusals-test RESULT line.

## Status row — one line for the milestone's STATUS.md: what is now done, and what is open.

tools6 wave1 review (k10a k11 k10b): done, verdict small fixes (0 must, 11 should, 3 could); open: job_orphans untested, orphan-kill placement vs brief item 5, refusals-test RESULT not quoted, 120-column overruns in new lines.

## Delete — the files to delete, one `- path` line each (only files you may change), or `- none`. You can't delete files: the script deletes these after you finish.

- none
