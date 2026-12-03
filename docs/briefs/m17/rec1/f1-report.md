# rec1 f1 — report

## Summary

STOPPED on the time cap: `tools/tests/run-stops-test.sh` is green (28 of 28 cases) but took about 240 s wall time, over the brief's 120 s limit. Per the brief I did not trim cases; the job stops here for a decision.

The four other tests are green after the change. The stub was added to all five files, as the brief asks.

## Changes

- `tools/tests/process3-fix1-test.sh` (now 222 lines): the fixture writes `tools/commit-record.sh` next to the `commit-job.sh` stub. Same body as `run-wire-lib.sh:137-140`, with `${STUB_RECORD_ARGS:-/dev/null}` for the optional log. `chmod +x "$repo"/tools/*.sh` already covers it.
- `tools/tests/run-base-test.sh` (now 189 lines): same stub, same placement.
- `tools/tests/run-gate-test.sh` (now 269 lines): same stub, same placement.
- `tools/tests/run-limits-wire-test.sh` (now 183 lines): same stub, same placement.
- `tools/tests/run-stops-test.sh` (now 344 lines): the fixture writes its commit-job stub with `printf`, so the record stub is a `cat <<'EOF'` heredoc after that line. Same body. `chmod +x "$repo"/tools/*.sh` (line 76) covers it.

No other file was changed.

## Tests-first (before the change)

Each test was run once before the edit. Red lines:

- process3-fix1-test.sh: `FAIL a wave's second job over its own limit is parked while the first finishes and is committed (15s) (rc=1, last: RESULT: STOPPED: record commit refused (see run-commit.log): tools/commit-record.sh)`. Also red: `FAIL a failed format check stops at once with one check run and no package fetch (...) (rc=1, last: RESULT: STOPPED: record commit refused ...)`. Result line: `RESULT: FAILED: 2 of 4 case(s) failed`.
- run-base-test.sh: `FAIL a base with an analyze error stops before the job with its first failing line (no job started)`, `FAIL a base that passes lets the wave start and the job finish with RESULT: DONE (exit 0)`, `FAIL RUN_BASE_CHECK_SKIP=1 skips the base check ...`, `FAIL a base check over RUN_BASE_CHECK_MAX_MIN (2 s) stops the run ...`. Each shows `RESULT: STOPPED: record commit refused (see run-commit.log): tools/commit-record.sh` in its log.
- run-gate-test.sh: `FAIL a start stops with brief gate: brief-check failed ...`, `FAIL BRIEF_CHECK_SKIP=<reason> ...`, `FAIL a clean batch starts (exit 0) ...`, `FAIL a repo without run-gate.sh runs`, `FAIL a job over its limit (2 min x1.5 = 3 s) is parked ...`, `FAIL a job at 130 turns with result 0 is accepted ...`, `FAIL a brief's turns: 140 raises the cap ...`. Same refusal line.
- run-limits-wire-test.sh: `FAIL a usage row that covers the last resume only gets a WARN with the job's wall time`. Same refusal line.
- run-stops-test.sh: the first run was started in the background before the edit and I edited the file while it ran, so the red set is not clean. The lines it did print: `FAIL rc-4 churn is handled before the turn cap ...`, `FAIL rc-4 churn under the cap is accepted (exit 0)`, `FAIL a parked job's diff is saved ...`, `FAIL a parked job keeps a sibling's shared file ...`, `FAIL a restart after a pause runs the next wave ... (first exit 1, second 1)`, `FAIL a usage row that covers the last resume only ...`, `FAIL a job that keeps writing files ... (exit 1)`. The run did not print a RESULT line (it exited with code 2 in the background). The brief's driver note says this test hit the 120 s cap at 07bee01e, which I did not re-measure before the change.

## Tests after the change

| Test | RESULT line | Seconds |
|---|---|---|
| process3-fix1-test.sh | `RESULT: ok: 4 case(s) passed` | about 12 s + 6 s + 5 s (per-case) |
| run-base-test.sh | `RESULT: ok: 4 case(s) passed` | about 3 s (last case) |
| run-gate-test.sh | `RESULT: ok: 8 case(s) passed` | not measured as a whole |
| run-limits-wire-test.sh | `RESULT: ok: 4 case(s) passed` | not measured as a whole |
| run-stops-test.sh | `RESULT: ok: 28 case(s) passed` | about 240 s (two `date +%s` calls around the run: 1796321851 → 1796322091; includes tool-call latency) |

The only time over 120 s is run-stops. The other four finished inside their foreground call; I did not time them as a whole, so their totals are not measured. Per-case seconds are the only numbers I have for them.

## Checks

- `tools/mine.sh`: `RESULT: ok: 0 file(s) formatted, 0 package(s) analyzed, 0 package(s) tested`. It sees no Dart or package changes, so it verified nothing in these five shell files. The format and analyze checks do not apply to shell files.
- `dart analyze`: nothing to check; no Dart file changed.
- Line counts: process3 222, run-base 189, run-gate 269, run-limits-wire 183, run-stops 344. All under the 400-line test limit.

## Self-check (review-rules part A)

1. Host setups: not applicable (shell test fixture only).
2. Kept state: not applicable.
3. Interaction with other states: not applicable; the stub only affects the record-commit step the runner already calls.
4. Stayed inside the allow list: yes, the five test files and this report.
5. Stopped rather than overstepped: yes, on the run-stops time cap (see below).
6. Looks: not applicable.

## Questions

1. run-stops-test.sh takes about 240 s with the stub in place, over the 120 s limit in the brief. Should it be split into two files (the brief says not to trim cases), or should the 120 s limit be raised for this file? I did not change either.
2. The brief asks for the run-stops "before" RESULT line. My pre-change run was contaminated by my own mid-run edit, so there is no clean red RESULT line for that file. Should I re-run it on a clean tree to capture one? That would take another ~4 minutes.
3. run-gate, run-limits-wire and process3 were not timed as whole files; only per-case seconds came back. If the owner needs whole-file seconds, a timed re-run is needed.

## Suggestions

- Split `run-stops-test.sh` (344 lines, slowest) into two files by case group so each stays under 120 s; that is a separate job.
- `tools/mine.sh` skips shell-only tests entirely. For a job like this one, the five test files were checked only by running them directly.

## Commit message — a draft

Give the runner fixtures the commit-record stub

The runner's save() now calls tools/commit-record.sh and has no fallback,
so the five runner-fixture tests (process3-fix1, run-base, run-gate,
run-limits-wire, run-stops) were refused at the record step and failed.
Each fixture now writes the same commit-record.sh stub that run-wire-lib.sh
already uses, with an optional STUB_RECORD_ARGS log. No runner file changed.
run-stops is green but takes about 240 s, over the 120 s limit; not trimmed.

## Status row

rec1 f1: five runner-fixture tests get the commit-record.sh stub; four green, run-stops green (28 cases) but about 240 s, over the 120 s limit, so the job is stopped for a decision on splitting or the limit.

## Delete

- none
