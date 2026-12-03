# kit1 f5 report: REFUSALS rows by cell count; run.log and STOP.md masked

Owner Q22 A (Dec 3): verify-batch.sh reads both row formats, and the runner stops writing home paths and log file names
into run.log and STOP.md, each with a test, including that an older six-column row with a real stop still fails; the
run.log readers still parse.

## Files changed

- `tools/verify-batch.sh`: the REFUSALS row awk (line 143) reads a row by its cell count. 5 cells: job, kind, total,
  counted, stop. 6 cells: job, kind, worker log, total, counted, stop; the worker log cell is never printed. Any other
  count is skipped. Output is the same tab form as before. Comment lines added above it.
- `tools/log-mask.sh` (new): stdin filter. Replaces `flash-[0-9]...` (worktree name), `flash-...\.log` (log file name),
  and tokens starting with `/`, `~`, `\` or a drive letter (`X:`) with `[masked]`. `flash-<job>.log`,
  `docs/flash-digest.md` and ordinary lines pass unchanged. `tools/proc-mask.sh` is not changed.
- `tools/run-jobs.sh` lines 145-146: `note()` and `result()` pipe through `bash tools/log-mask.sh` before
  `tee -a "$B/run.log"`. Same line count (no growth).
- `tools/run-stop.sh` line 183: the STOP.md write pipes the lines through `bash "$(dirname "$0")/log-mask.sh"`; the
  `|| bad_input` failure check is kept.
- `tools/tests/verify-batch-test.sh`: new section b4 (3 cases), `cases=38` becomes `cases=41`.
- `tools/tests/log-mask-test.sh` (new): 8 cases.
- `docs/briefs/m17/kit1/f5-report.md`: this report.

## Tests-first (verify-batch)

Written first, then run before the parser change. The 6-cell good case went red:

    FAIL refusals: STOP row(s) with no owner: line in REVIEW.md or REPORT.md: k1

(the old awk read the counted cell, `1`, as the stop cell). After the change the same file passes 41 of 41.

Fixture (b4): run.log with `refusals guard: park (guards1)`, done.txt with `k1 <work>`, REFUSALS.md with these rows:

- (a) `| k1 | job | 3 | 1 | 0 |` (5 cells, total 3, counted 1, stop 0): `OK refusals: 1 row(s), ...`
- (b) `| k1 | job | worker log | 3 | 1 | 0 |` (6 cells, total 3, counted 1, stop 0): `OK refusals: 1 row(s), ...`
- (c) `| k1 | job | worker log | 3 | 1 | 2 |` (6 cells, total 3, counted 1, stop 2): `FAIL refusals: STOP row(s) with no owner: line in REVIEW.md or REPORT.md: k1`

No `owner: k1` line exists in that batch, so (c) is a STOP with no owner, as the owner asked.

## Checks run

- `bash -n` on tools/log-mask.sh, tools/run-jobs.sh, tools/run-stop.sh, tools/verify-batch.sh,
  tools/tests/log-mask-test.sh, tools/tests/verify-batch-test.sh: OK.
- `bash tools/tests/log-mask-test.sh`: 8 of 8 passed. Cases: mask-home-drive-and-flash-names,
  mask-keeps-placeholders-and-ordinary-lines, note-result-mask-run-log, note-result-keep-the-line,
  stop-md-mask-home-and-log-name, readers-lines-pass-unchanged, wait-run-done-exit-0 (exit 0),
  wait-run-stopped-exit-1 (exit 1).
- `bash tools/tests/verify-batch-test.sh`: 41 of 41 passed (red before the parser change, as above).
- `bash tools/tests/proc-mask-test.sh`: 4 cases, 0 failed.
- `bash tools/tests/run-stop-test.sh`: 40 of 40 passed.
- `tools/mine.sh`: `RESULT: ok: 0 file(s) formatted, 0 package(s) analyzed, 0 package(s) tested` (no Dart in this job).

Computed values in the readers case: the `finished:` line, `start at abc1234 on m16`, `HAND-FIX k1: apply` and
`RESULT: DONE: 3 jobs, 40 min` pass through log-mask.sh byte for byte (cmp equal). In the wait-run cases the run.log is
written by note() and result() and wait-run.sh reads it with `--max 5`: DONE gives exit 0, STOPPED gives exit 1.

## Self-check (R part A)

1. Host setups: not applicable; these are runner and verify scripts, and the filter applies to every runner note.
2. Kept state: none added; the STOP.md write is still atomic (temp file, then rename).
3. Combinations: the filter is a pure text step, so pause, away, "Get ready", dropped link and leaving write the same
   masked lines. Covered by the same tests as the note() path (note-result-mask-run-log).
4. Stayed in the job's folder and inside allow:. Yes.
5. Stop: nothing stopped.
6. Look: not applicable.

## Questions

1. The 6-cell row format is taken from the brief. I did not read tools/run-refusals.sh (not in my read list). Does the
   runner write 6-cell rows anywhere today? If not, the 6-cell reader only serves the old rows.
2. run-stop.sh: the pipeline's exit status is log-mask.sh's, so a failed printf is not caught by `|| bad_input`; only a
   failed redirect or a failed filter is. Should run-stop.sh set `pipefail` or write the lines through a file first?
3. log-mask.sh's drive rule masks any single letter followed by a colon at the start of a token (the proc-mask.sh rule,
   kept as the brief says). A run.log line such as `a: b` would lose `a:`. No current line in the tests does this.

## Suggestions

- run-jobs.sh now shows masked lines on stdout as well as in run.log (tee). That follows from the brief; say if the
  console should keep the raw line.

## Commit message — a draft: a subject line under 72 characters, a blank line, then at most 8 lines on what changed and why.

verify-batch reads 5- and 6-cell refusal rows; mask run.log, STOP.md

verify-batch.sh reads each REFUSALS row by its cell count: 5 cells (job, kind, total, counted, stop) or 6 cells with
a worker log cell after the kind (never printed). A 6-cell row with stop 0 is not a STOP; one with stop 2 still fails
without an owner: line. New tools/log-mask.sh masks worktree names, log file names and home, tilde, backslash and drive
paths; run-jobs.sh note() and result() and run-stop.sh's STOP.md write pipe through it, so run.log and STOP.md keep no
home paths or log names. Tests: log-mask-test.sh (new), verify-batch-test.sh b4 cases; readers still parse.

## Status row — one line for the milestone's STATUS.md: what is now done, and what is open.

kit1 f5 done: verify-batch reads 5- and 6-cell REFUSALS rows (41/41 verify-batch cases), run.log and STOP.md lines are
masked by tools/log-mask.sh (8/8 cases), wait-run still reads run.log. Open: whether the runner writes 6-cell rows
(question 1) and the run-stop printf exit status (question 2).

## Delete

- none
