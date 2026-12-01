# guards1 spec (owner "A, A, A" Dec 1 05:39: P1 P2 P5 P7 P8 of rca-k1-k6.md). Base a00be3d0 + 7c928226 (docs).
Rules: Haiku workers, a self-test that fails first per guard, American spelling, no app code, no protocol, no push/tag/build, no sync-agents.sh (both HELD for the owner). Never export CHECK_*. The allow list is not widened. The existing self-tests in tools/tests must stay green and no case may be loosened.
Not here: P3, P6, P4, any change to the allow/deny lists.

## g1 (P1) tools/refusals.dart + self-test + fixtures
- Reads one flash log (the JSON result, text before it allowed) and prints one line per refused tool call: job, class, the exact command on one line (truncated at 300 chars), and a total line `refusals: <n> stop <s> counted <c>`.
- Class is fail-closed. COUNTED only when every command of the pipeline (split at | || && ; newline, inside $( ) too) starts with grep egrep rg sed(no -i) cat head tail awk find(no -delete/-exec) cut sort uniq wc echo ls tr diff file stat printf cd true xargs(with one of these) git grep|log|diff|show|status|ls-files (no --output, no -c) flutter test, dart test|analyze, tools/*.sh; no redirect other than 2>&1 or to /dev/null; no NAME=value; no path outside the job's worktree (absolute, ~, $HOME, /tmp, or .. climbing past it). Everything else is STOP, including a refused Read/Glob/Grep/Write/Edit call and anything the parser does not understand.
- UNKNOWN (never zero): no result JSON, a JSON without the field, or num_turns <= 2 while the run lasted over 5 min (a resumed session's JSON covers its last resume only). UNKNOWN on a job is STOP.
- Fixtures: trimmed real logs of k1 (12), k2 (7), k5 (13), k6 (13): only tool_name and tool_input of the refusals, plus num_turns/subtype; no IDs, addresses, pairing codes. Synthetic: one per class, a quoted '>' inside grep (counted), awk '{print > "x"}' (stop), `grep x | tee y` (stop), `find . -delete` (stop), `env K=1 flutter test` (stop), $(rm x) (stop), `cd ..; cd ..; cat ../x` (stop), empty list, broken JSON, missing file.

## g2 (P1 + P5) the runner uses it
- finished_job: after the worker ends, before apply/ok, it reads the job's OWN worker log (the `log` path flash.sh prints, not the wrapper output). Any STOP: the job is parked (its files out of the tree, the worktree kept), run.log gets one line per refusal with the exact command, STOP.md names job and command and says "owner decision". COUNTED: one line with the number. Review jobs: same read; a STOP in a review parks nothing, but its line goes to the table and STOP.md.
- The result of flash.sh 4 (outside files), the turn-cap acceptance and the churn acceptance can never turn a STOP into ok.
- Table: <batch>/REFUSALS.md, one row per job run INCLUDING reruns, reviews and the preflight, appended, committed with run.log: job, log name, total, counted, stop, or UNKNOWN. A job with 0 has a row too.
- Switch: RUN_REFUSALS=park|record, default park (what the owner approved). `record` writes the same lines and table but parks nothing; run.log says which was used. See "Open question".
- P5: leftovers() parks only the jobs whose own allow: files hold a leftover; siblings are checked and committed; an unattributed leftover stops the wave as today. Siblings' combined check runs AFTER the parked files are out.
- verify-batch.sh FAILs when REFUSALS.md is missing a row for a job in done.txt, has an UNKNOWN, or a STOP without a line `owner: <quoted words>` in the batch REVIEW.md/REPORT.md. It also FAILs when a commit of the batch touching app/test code has no done.txt row (the driver committed by hand), unless the report carries an `owner:` line for it. Batches with no REFUSALS.md dated before guards1 keep passing (old fixtures).
- Self-tests: stand-in worker (FLASH_CMD) logs with each case, a sibling that must still commit, the mutation of each rule recorded.

## g3 (P2) tools/brief-check.sh: new rules in their own sourced file
FAIL when a worker brief's do: lines ask for: git apply/add/commit/checkout/restore/reset/stash/rm/mv; a NAME=value prefix or export or "set the variable"; rm/mv/cp/tee/redirect/sed -i/patch; print/debugPrint/"print the number" in a test; reading or looking at a file or picture outside the worktree without --read for that folder; a .patch to be applied; a kill command. Negated lines ("never run git apply", "no print") pass; a fenced quote passes. Tested on the real k1, k2, k6 lines (must FAIL) and every other brief of 1a2 and of the three batches before (list the hits; each false hit fixed or explained in the report).

## Main by hand (workers may not edit these files): P7, P8
- tools/flash.sh standing prompt: "These always get refused, so don't try them: output redirects (other than 2>&1 and /dev/null), VAR=value before a command, rm, mv, cp, tee, sed -i, git apply or any git write, anything outside this folder. Change files only with Edit. If any command of that kind is refused, STOP: write the report with the exact command and end; don't try another way. A refused search may be reworded."
- thumb-batch, thumb-verify, thumb-release agent files and docs/driver-kit.md: paste REFUSALS.md; "no refusals" or "not worked around" only from it; a driver never commits a job by hand (park and re-run); release checklist line; notes limit 467.

## Evidence from this morning (probe, read by main: guards1-probe/)
- Inside its own folder a worker can already redirect, mv, touch, mkdir, cp unrefused (acceptEdits): that is how k1run.tmp got there. Outside it, >, touch, mv, cp are refused.
- HOLE: `git diff --output=../q3.txt` and `git log --output=../q13.txt` wrote OUTSIDE the folder, unrefused. Not fixable by reading refusals. Also a worker may run any test it writes, and a test can write anywhere: the permission list is not a sandbox.
- Calibration (guards1-calib.py, regex estimate, Nov 29-Dec 1): 120 job runs, 75 (63%) had at least one refusal of a STOP class; 58 if `sed -i` were only counted, 52 if outside reads and odd read tools were too. Reviews 14 of 69.

## Open question for the owner (with the held push, or now)
Parking at once would have parked about 6 of 10 recent jobs. Building is the same either way (RUN_REFUSALS).

## Amendments (Fable Dec 1; override)
- NO switch: RUN_REFUSALS is dropped. A STOP parks the job, always (what the owner approved). No env variable, flag or brief line turns it off. First batch to run under it: tune5 (a study, no build behind it), so the real rate is measured before any app batch.
- Waves: wave 1 = g1 and g3; wave 2 = g2, last, so no job of this batch runs under an unreviewed runner. g2 allow list, exactly: tools/run-wave.sh, tools/run-jobs.sh, tools/run-review.sh, tools/run-steps.sh, tools/run-refusals.sh (new), tools/verify-batch.sh, tools/debug-leftovers.sh, tools/tests/run-refusals-test.sh (new), tools/tests/run-wave-test.sh, tools/tests/verify-batch-test.sh, tools/tests/debug-leftovers-test.sh, docs/driver-kit.md, its report. No existing case is loosened or removed; a changed expectation is listed in the report with its reason.
- Refusals with no command (real: four in k5, three in k6) are classed by tool name and path: Read/Glob/Grep inside the job's own folder = counted; outside it, or any Write/Edit/other tool = STOP. The real k5 log is a fixture.
- Fixtures added: an allowed command followed by `> file`, and one followed by `; other command` (counted only if that other command is in the list).
- The deny rules for `--output` are NOT in this batch unless the owner says so (asked Dec 1). "Record every command a worker runs" is the recommended first item of the second group (asked/told Dec 1).
- The exact sentences added to the agent files and the worker prompt are shown to the owner with the held push.
