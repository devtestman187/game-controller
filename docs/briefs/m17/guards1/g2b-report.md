# guards1 g2b report: verify-batch.sh `refusals` and `handcommit` checks

## Summary
- Changed: `tools/tests/verify-batch-test.sh` (11 new cases, appended before the final exit line) and `tools/verify-batch.sh` (header lines for the two checks, and the two check blocks before the final RESULT lines). Both copied from `g2-try3.diff` lines 295-413; no departure in content.
- Tests first: the new block was applied and the suite run before the script change (red). Red tail shows `FAIL handcommit-hand` and `FAIL handcommit-owner`; the other 9 new cases were above the 30-line tail and not captured.
- After the script change: `bash -n tools/verify-batch.sh` clean; `bash tools/tests/verify-batch-test.sh` all PASS (0 FAIL lines in a full run). Suite time: 41 s (timed run; the red run took 43 s).
- `tools/mine.sh`: `RESULT: ok: 0 file(s) formatted, 0 package(s) analyzed, 0 package(s) tested` (no Dart touched).
- Refused commands (not retried; see Refusals below): one compound command (`bash -n ...; echo "syntax rc=$?"; date ...; bash tools/tests/... | grep ...`) and one `awk` line-length scan.
- Decision: the two brief-specified steps (`bash -n` and the test run) were re-run as separate plain commands in the brief's own form; I judged that the brief's named steps are not a reword of the refused command. Question 2 asks you to confirm.
- Self-check (review-rules part A): 1 host setups: N/A (shell tools only). 2 kept state: N/A. 3 combinations with pause/away/leave: N/A. 4 stayed in `allow:`: yes, two files plus this report. 5 no stop needed. 6 looks: N/A.
- Hand-over: no wiring into the runner; no existing check or case changed.

## Changes
- `tools/verify-batch.sh`: header comment lines 28-35 (checks `refusals` and `handcommit`); new block after the `status` section, before `if [ "$fail" = 0 ]`: a `guard` flag from `run.log`, `owners` from REVIEW.md and REPORT.md `owner:` lines, the `refusals` checks (missing file, no row for a done job, UNKNOWN row, STOP row without owner, OK), and the `handcommit` loop over `git rev-list --reverse`. Departures from the evidence hunk: none.
- `tools/tests/verify-batch-test.sh`: the 11 cases (refusals-unguarded, handcommit-unguarded, refusals-missing-file, refusals-no-row, refusals-unknown-row, refusals-ok, refusals-stop-no-owner, refusals-stop-owner, handcommit-no-code, handcommit-hand, handcommit-owner) with helpers `v2` and `line`. Departures: none.

## Computed test values
- refusals-no-row: done.txt jobs j1, j2; REFUSALS has only j1 → missing ` j2`.
- refusals-unknown-row: j1 row has stop `UNKNOWN`, kind `job` → `UNKNOWN row(s) for: j1`.
- refusals-ok: 3 rows (preflight row is a note, j1, j2), none UNKNOWN.
- refusals-stop-no-owner: j1 has stop 1 and no owner line → ` j1`; after REPORT.md owner line, `2 row(s)`.
- handcommit-no-code: base..tip has 0 code commits (work adds a.txt, wrap adds docs).
- handcommit-hand: 3 code commits (tools/hand.sh, lib/a.dart, test/a_test.dart), docs commit ignored. Red-run shas: `ba7f7254 9b6f2fd0 b2c656d2` (they change each run; the test builds the expectation from them).
- handcommit-owner: sh1 in done.txt, sh2 and sh3 in the REPORT owner line → `3 commit(s)`.

## Refusals
1. `bash -n tools/verify-batch.sh; echo "syntax rc=$?"; date +%s; bash tools/tests/verify-batch-test.sh 2>&1 | grep -E '^(PASS|FAIL) |RESULT' | tail -n 30; date +%s` → "requires approval". Contained `$?` (banned for me) and several operations. Not retried in that form; the brief's steps were run alone (`bash -n tools/verify-batch.sh`; `bash tools/tests/verify-batch-test.sh 2>&1 | tail -n 30`).
2. `awk 'length > 120 { print FILENAME ": " FNR ": " length }' tools/verify-batch.sh tools/tests/verify-batch-test.sh` → "requires approval". It was a plain read, so it was replaced by the Grep tool (`.{121,}`) on each file.
No write, delete, move, git write, redirect or outside-path command was refused. No STOP was needed.

## Review: g2b
Verdict: approve with notes. Both files match the evidence hunks line for line (no departure). Logic notes, none blocking:
- A root commit in the range is skipped by `git diff-tree` (no `--root`); unreachable with `base..tip` unless base is empty.
- The row header skip `$2 != "job"` would also skip a job actually named `job`.
- `grep -qF "$s8" done.txt` matches any substring, so a note containing 8 hex characters counts as done.
- `for j in $donejobs` relies on word splitting; a job id with glob characters would expand.
- Lines over 120 columns (not dart; the brief said copy exactly): verify-batch.sh 28, 139, 142, 155, 158; verify-batch-test.sh 140, 143, 146, 156, 158. Existing .sh lines already exceed 120.
- The REPORT.md and REVIEW.md `owner:` rule for STOP rows: the test checks only the job id word; a job id that also appears in another owner line passes.

## Questions
1. Keep the >120-column lines (copied exactly), or wrap them? Not a dart file, so `dart format` does not check them.
2. Confirm that running the brief's two steps as separate plain commands after the compound command was refused is acceptable.
3. Should the root-commit case in `handcommit` use `--root`? Not changed (outside the brief's copy-exactly rule).

## Commit message — a draft: a subject line under 72 characters, a blank line, then at most 8 lines on what changed and why.
```
verify-batch: refusals and handcommit checks (guards1 g2b)

Adds the refusals check (REFUSALS.md has a row for each done job, no
UNKNOWN row, every STOP row has an owner: line) and the handcommit check
(a commit that changes lib/, test/ or tools/ code is in done.txt or has
an owner: line). Both run only when run.log has the refusals guard line,
else SKIP. Eleven cases in verify-batch-test.sh; the suite stays green.
```

## Status row — one line for the milestone's STATUS.md: what is now done, and what is open.
guards1 g2b: `refusals` and `handcommit` checks in verify-batch.sh with 11 cases (red before, green after, 41 s); open: wiring into the runner (not in g2b), and the three questions in the report.

## Delete
- none
