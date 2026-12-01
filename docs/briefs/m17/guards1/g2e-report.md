# g2e report: refusals guard, cases (e), (f), (f2) in a new test file

## Summary

- Added `tools/tests/run-wave-refusals2-test.sh`: header, unsets, `cd`, `loc`, `tmp` (mktemp name `run-wave-refusals2-test-XXXXXX`), trap, `source run-wave-lib.sh`, `wave_init`, `build_template || exit 2`, helpers `brief` / `stop_text` / `row_has` copied from `run-wave-refusals-test.sh`, then three cases copied from the evidence hunk (diff 254-294) and the closing RESULT block copied from `run-wave-refusals-test.sh:83-87`.
- Cases: 1 = (e) review STOP parks nothing (evidence 254-268); 2 = (f) debug leftover parks only the job whose `allow:` holds the file (269-280); 3 = (f2) leftover in a file no job allows stops the wave (281-294).
- No change to `run-wave-lib.sh`, `run-wave-refusals-test.sh`, `run-jobs.sh`, `run-wave.sh`, `run-refusals.sh` or any other file. No lib change was needed; all three cases finish well within the 30 s limit (the run took under the limit; no timeout seen).
- Decisions: header comment adapted to the (e)/(f)/(f2) subject and to the guards1 g2e job; case numbers renumbered 9/10/11 to 1/2/3; the `(e)`, `(f)`, `(f2)` tags kept in the labels; the `tmp` mktemp name changed as the brief asks. The `export STUB_REVIEW_REFUSE` line of case (e) is kept as in the evidence.
- Tests-first: exempt — a test-only job whose runner wiring is already in the runner, so the new file is green on its first run (brief: "no red-first"). Red-first line: case (f2) passes on the unwired runner by design; the red control is main's, in a scratch copy, later. Not run here.

## Checks

- `bash tools/tests/run-wave-refusals2-test.sh 2>&1 | tail -n 30` → `RESULT: ok: 3 case(s) passed` (PASS for "a review's STOP parks nothing…" was in the cut-off head; the file's RESULT line shows 3 of 3; PASS lines for (f) and (f2) seen).
- `bash tools/tests/run-wave-refusals-test.sh 2>&1 | tail -n 30` → `RESULT: ok: 4 case(s) passed` (4 of 4 unchanged).
- `tools/mine.sh 2>&1 | tail -n 40` → `RESULT: ok: 0 file(s) formatted, 0 package(s) analyzed, 0 package(s) tested`. mine.sh only covers Dart files, so the new bash file was not formatted or analyzed by it; nothing was run after a fix because no fix was needed.
- Not run: `tools/check.sh` (as the brief asks), and the other test files (the runner's combined check runs them).

## Review of g2e against the evidence hunk (diff 254-294)

Verdict: matches the evidence hunk. Departures, listed:

1. Case numbers: 9, 10, 11 in the evidence became 1, 2, 3 in the new file (the brief's renumbering; labels `(e)`, `(f)`, `(f2)` kept).
2. The `+` diff prefix removed from every line; no other text change in the three cases: commands, assertions, `report` labels and the expected RESULT strings (`cut -c1-69`, `cut -c1-60`) are identical.
3. Header comment of the file: new text (adapted); the unsets, `cd`, `loc`, trap, source, `wave_init`, `build_template` lines and the helpers are copied from `run-wave-refusals-test.sh:1-39`, with the `tmp` mktemp name changed as the brief asks.
4. Closing RESULT block: identical to `run-wave-refusals-test.sh:83-87`.
5. Only `tools/tests/run-wave-refusals2-test.sh` (new) and this report were written. `run-wave-lib.sh` is untouched.

No assertion was weakened or added.

## Questions

1. Lines 14-15 of the new file (the copied comment about `WORKER`/`MAX_JOBS`) are longer than 120 columns; they are copied from the existing file, which has the same lines. Keep them, or wrap both files together in a later job?
2. `mine.sh` skips bash test files, so the 120-column and format checks do not cover this file. Should the bash tests get a check of their own?

## Suggestions

- The `export STUB_REVIEW_REFUSE` in case (e) could be a `STUB_REVIEW_REFUSE=... run_jobs` form if the lib supports it; left as in the evidence.

## Commit message — a draft

Add refusals2 test: review STOP and debug-leftover parking (guards1 g2e)

Adds tools/tests/run-wave-refusals2-test.sh with three cases from the g2 evidence hunk (diff 254-294):
(e) a review's STOP parks nothing and ends the run STOPPED naming the command; (f) a debug leftover
parks only the job whose allow: holds the file and commits its sibling; (f2) a leftover in a file no
job allows stops the wave with nothing parked or committed. No wiring or lib change: the runner
already has the wiring, so the file is green on its first run (red control is main's, later).

## Status row

guards1 g2e: done — tools/tests/run-wave-refusals2-test.sh (cases e, f, f2; 3 of 3 PASS) added; refusals-test still 4 of 4. Open: the red control of the new file on main's unwired runner in a scratch copy; the runner's combined check.

## Delete

- none
