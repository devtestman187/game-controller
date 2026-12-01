# guards1 g2a report: tools/run-refusals.sh and its test

## Summary

- Job: copy the two new files from `evidence-g2-try3` (script and test). Nothing sources them yet; the runner is not touched.
- Files written: `tools/run-refusals.sh` (4 functions: `refusal_worker_log`, `refusal_tree`, `refusals_scan`, `refusal_stop_text`, plus the park, review, start, end and leftover helpers the evidence defines) and `tools/tests/run-refusals-test.sh` (16 groups, 23 cases).
- Copy fidelity: the text is the same line for line as the evidence, with one departure: line endings. The evidence `.txt` files are CRLF; my two files are LF. Every existing `tools/*.sh` in the repo is LF (checked `tools/mine.sh`, `tools/check.sh`), so I kept LF. No other departure. `diff --strip-trailing-cr` against both evidence files is empty.
- `bash -n tools/run-refusals.sh`: OK.
- `bash tools/tests/run-refusals-test.sh`: `RESULT: ok: 23 case(s) passed`, no FAIL line. Two runs; sequential timing 24 s (`date` before and after, one run) — under the 90 s limit.
- `tools/mine.sh`: `RESULT: ok: 0 file(s) formatted, 0 package(s) analyzed, 0 package(s) tested`; no failure lines. Run once, no fix needed.
- Refused commands: none. No write outside `allow:` was attempted.
- Self-check (review-rules part A): 1 host setups — not applicable, shell helpers only. 2 kept state — not applicable; the helpers keep `refusal-stops.txt` per run and `refusals_start` clears it (test 13). 3 combinations with pause, away, get-ready, drop, results, leave — not applicable, no game state. 4 stayed in the folder and inside `allow:` — yes, two files and this report. 5 stops — none needed. 6 looks — not applicable, no UI.
- Tests-first: exempt — the script and its test are new together and copied from evidence (brief header).

## Verdict for the wave review (g2a)

Verdict: **pass as a copy; logic judged on its own: passes the 23 cases, with the notes below.**

Departures from the evidence, line by line:

- `tools/run-refusals.sh` vs `evidence-g2-try3/run-refusals.sh.txt`: 119 lines, identical except line endings (LF in the tool, CRLF in the evidence).
- `tools/tests/run-refusals-test.sh` vs `evidence-g2-try3/run-refusals-test.sh.txt`: 198 lines, identical except line endings.

Logic notes (for the reviewer; nothing changed):

1. `refusals_scan` takes its `kind` from `$3`; the preflight row is written but not added to `refusal-stops.txt`, as the comment says. Matches test 8.
2. `refusal_suffix` has no caller in these two files. It is for a later job (the runner). Not dead in the wave, but it has no test of its own.
3. `refusal_tree` follows "flash.sh's rule" as the comment states; I did not open `tools/flash.sh` (outside `read:`), so the rule itself is unverified here. Test 11 checks only the `FLASH_WORKTREES` branch of the function.
4. `refusal_stop_text` cuts with `${t:0:600}`, which counts characters, not bytes; the test's ASCII input makes the two the same. Not an issue for these tests.
5. Line length: several comment lines in `tools/run-refusals.sh` and `tools/tests/run-refusals-test.sh` are longer than 120 columns (for example the `refusals_scan` header and test 16's `report` line). The shell files are not dart-formatted, but the 120-column rule in the worker extract applies to them. Left as copied, per "copy exactly".
6. The test's `: > "$notes"` resets use the test's own `notes` file; no shared state with the runner.

## Questions

1. Should the two files be stored with CRLF to match the evidence `.txt` copies, or LF as the other `tools/*.sh`? I used LF.
2. Lines over 120 columns in the copied comments: keep as copied (brief says copy exactly), or wrap in a later job?
3. Does `refusal_tree` match `tools/flash.sh`'s worktree rule? Not verified here (outside `read:`); a reviewer should check it when the runner sources the script.

## Suggestions

- The test's `report` detail uses `$r` and `$rc` as globals; harmless here, but a later job could name them locals.

## Commit message — a draft

guards1 g2a: tools/run-refusals.sh and its test, copied from try 3

Adds the refusals helpers (refusal_worker_log, refusal_tree, refusals_scan,
refusal_stop_text and the park, review, start, end and leftover helpers) and
their 23-case test, copied from evidence-g2-try3 without change except line
endings (LF, as the other tools/*.sh). Nothing sources the script yet: the
runner keeps its current behaviour until the next job wires it in.

## Status row

guards1 g2a: done — run-refusals.sh and its test copied from try 3 (23/23 pass, 24 s, mine.sh clean); open: not sourced by the runner yet, LF vs CRLF evidence, the flash.sh worktree rule unverified, lines over 120 columns in the copied comments.

## Delete

- none
