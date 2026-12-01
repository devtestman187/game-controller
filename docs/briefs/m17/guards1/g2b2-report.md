# guards1 g2b2 — verify-batch.sh: `refusals` and `handcommit` checks, with their 11 cases

Brief: docs/briefs/m17/guards1/g2b2.md. Evidence: evidence-g2-try3/g2-try3.diff lines 295-413. Owner decisions: 1A, 2B, 3A.

## Files changed

- `tools/tests/verify-batch-test.sh`: the test hunk (diff lines 303-351) added after `expect bad-use` and before the last line `[ "$fails" = 0 ] || exit 1`. 11 new cases, all in the copied hunk. Nothing else in the file changed.
- `tools/verify-batch.sh`: the header hunk (diff lines 361-367, after the `status` entry) and the check block (diff lines 375-410, before `if [ "$fail" = 0 ]`). Nothing else changed.
- `docs/briefs/m17/guards1/g2b2-report.md`: this report (new file).

## Tests first (red, before the script change)

Run: `bash tools/tests/verify-batch-test.sh 2>&1 | grep -E '^(PASS|FAIL) '`. The 19 old cases were PASS. The 11 new cases were FAIL, for example:

```
FAIL refusals-unguarded (want: SKIP refusals: no 'refusals guard: park' line in docs/briefs/m1/b2/run.log)
FAIL handcommit-unguarded (want: SKIP handcommit: no 'refusals guard: park' line in docs/briefs/m1/b2/run.log)
FAIL refusals-missing-file (want: FAIL refusals: missing docs/briefs/m1/b2/REFUSALS.md)
FAIL refusals-no-row (want: FAIL refusals: no row for done job(s): j2)
FAIL refusals-unknown-row (want: FAIL refusals: UNKNOWN row(s) for: j1)
FAIL refusals-ok (want: OK refusals: 3 row(s), none UNKNOWN, every STOP row has an owner: line)
FAIL refusals-stop-no-owner (want: FAIL refusals: STOP row(s) with no owner: line in REVIEW.md or REPORT.md: j1)
FAIL refusals-stop-owner (want: OK refusals: 2 row(s), none UNKNOWN, every STOP row has an owner: line)
FAIL handcommit-no-code (want: OK handcommit: 0 commit(s); every code change is in done.txt or has an owner: line)
FAIL handcommit-hand (want: FAIL handcommit: commit(s) change code and are not in done.txt: 33212a33 d7803a11 eb085aac)
FAIL handcommit-owner (want: OK handcommit: 3 commit(s); every code change is in done.txt or has an owner: line)
```

The script ended `RESULT: FAIL` and exited 1. The SHAs in the `handcommit-hand` line vary between runs because the test makes new commits each time. The FAIL and PASS lines are the case results, and the `| ` lines under each FAIL are the output of the script that case ran.

## Tests after (green)

- `bash -n tools/verify-batch.sh`: no output (syntax OK).
- `bash tools/tests/verify-batch-test.sh 2>&1 | grep -E '^(PASS|FAIL) '`: all 30 cases PASS, the 19 old ones and the 11 new ones, in the order above.
- Time of the whole test script: not measured. `time` and `date` are not allowed for this job, so I have no seconds to report. The brief asks for them under 90 s; please measure with the wave's timer.
- `tools/mine.sh`: `RESULT: ok: 0 file(s) formatted, 0 package(s) analyzed, 0 package(s) tested`. It covers Dart only, so it did not check the two shell files. Their syntax was checked with `bash -n`; the two shell test runs above are the functional check.

## Refused commands

None. No command was refused, and none was reworded.

## Departures from the evidence hunks

None in code. Both hunks were copied line for line from g2-try3.diff, and I checked each against the diff text. Only the placement is my own, as the brief says: the test hunk goes after line 118 (`expect bad-use`) and before the last line; the header hunk goes after the `status` lines; the check block goes before the final `if [ "$fail" = 0 ]`.

Git noise: the test's temp repo prints `warning: in the working copy of ... LF will be replaced by CRLF` for four files on the commits it makes. That comes from git in the test's temporary repo, not from this repository; no tracked file changed.

## Review verdict for g2b2 (wave review)

**PASS** as a copy: the code matches the evidence hunks. Logic judged on its own (the evidence code was never reviewed), with these points:

1. The `UNKNOWN` check (`refusals`) reads only the stop column (`$4` after the row is cut). A row whose total or counted cell says `UNKNOWN` but whose stop cell is `0` passes. The header comment says "no UNKNOWN row", which is wider than the code. Suggestion: check all three cells, or fix the comment. Not changed (copy-exact rule).
2. The `handcommit` code regex `(^|/)(lib|test)/.*\.dart$` also matches a `test/` folder anywhere in the tree, such as `docs/x/test/y.dart`. The brief says "lib/ or test/ (any package)", which is close enough, but it is broader than that. Not changed.
3. `grep -qF "$s8"` on `done.txt` is a substring match. Eight hex characters make an accidental match very unlikely; a whole-word match would be stricter.
4. Line 28 of `verify-batch.sh` (the new header line about `refusals`) is 121 columns. Other shell lines in the file are longer than 120 too, and no tool enforces the limit on shell, so I kept the copy exact.
5. The `owner:` line match for `refusals` uses `grep -qwF`, a whole-word match. A job name that is a prefix of another (`j1` and `j10`) is not confused, since `-w` needs a word boundary. Good.

## Questions

1. Should the `UNKNOWN` check cover all cells (point 1)? I left it as the evidence has it.
2. Is 121 columns in the header comment acceptable for shell? (point 4)
3. Please measure the test script's time for the 90 s limit.

## Commit message — a draft

verify-batch: refusals and handcommit checks (guards1 g2b2)

Adds two checks to tools/verify-batch.sh, both SKIP unless run.log has the
`refusals guard: park` line:
- refusals: REFUSALS.md exists, has a row for every done.txt job, no UNKNOWN
  row, and an owner: line for every row with a stop count above 0.
- handcommit: a commit that changes lib/ or test/ Dart or tools/ .sh/.dart is
  in done.txt or named by an owner: line in REPORT.md or REVIEW.md.
Adds 11 cases to tools/tests/verify-batch-test.sh; they failed before the
checks existed and pass now (30 of 30).

## Status row

guards1 g2b2 done: verify-batch.sh `refusals` and `handcommit` checks, 11 cases (red then 30/30 green). Open: not wired into the runner; UNKNOWN check reads only the stop column; test seconds not measured; header line 28 is 121 columns.

## Delete

- none
