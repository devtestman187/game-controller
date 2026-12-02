# tools6 k1: a job killed by its limit or by idleness gets a REFUSALS.md row of kind killed

STATUS: done. All checks listed below pass; no .dart file changed.

## Files changed

- `tools/run-refusals.sh` (130 → 137 lines): new `refusals_killed <job> <why>`. It creates the REFUSALS.md header as `refusals_scan` does, appends `| job | killed | no log | UNKNOWN | UNKNOWN | UNKNOWN |`, and notes `REFUSAL UNKNOWN <job>: killed: <why>`. It never writes refusal-stops.txt.
- `tools/run-wave.sh` (240 → 241 lines): `limit_stop` gets one guarded call, `declare -F refusals_killed > /dev/null && refusals_killed "$j" "passed its limit"`, after `kill_tree` and before `park`. Added 1 line, under the 250 limit.
- `tools/run-guard.sh` (47 → 48 lines): `idle_stop` gets the same guarded call with why `no file changed for ${RUN_JOB_IDLE_MIN:-10} min`, after `kill_tree` and before `park`.
- `tools/tests/run-wave-refusals4-test.sh` (99 lines): header line for cases 3 and 4; `RUN_JOB_IDLE_MIN RUN_IDLE_POLL_S` added to the top `unset`; case 3 (limit) and case 4 (idle) added. Case 4 copies `tools/run-guard.sh` into its fixture repo, because `build_template` in `run-wave-lib.sh` does not copy it.

## Test values (computed)

- Case 3, limit: brief `expected-min: 2`, so the limit is 2 × 1.5 = 3 "minutes" at `RUN_LIMIT_UNIT_S=1` (3 s). The stub sleeps 30 s. Sibling `kc` has no sleep. Both are in one wave (`ka kc`).
- Case 4, idle: `RUN_JOB_IDLE_MIN=2` and `RUN_IDLE_POLL_S=1`, so idle is 2 × 1 s = 2 s. `expected-min: 60` keeps the limit (90 s) out of the way. The stub sleeps 30 s and writes nothing. Sibling `kc`, same wave.
- Each case checks: `rc = 1`; last line `RESULT: STOPPED: jobs that failed or passed their limit (parked, not committed): ka (...)`; `kc` committed and in done.txt; `ka` not in done.txt; REFUSALS.md has the exact row `| ka | killed | no log | UNKNOWN | UNKNOWN | UNKNOWN |`; no line starting `ka:` in `$work/refusal-stops.txt`. Case 4 also checks the run.log line `job ka hung: no file of its worktree or log changed for 2 min`.

## Checks

- Red, before the code change: `bash tools/tests/run-wave-refusals4-test.sh 2>&1 | tail -n 30` → `RESULT: FAILED: 2 of 4 case(s) failed`. Cases 1 and 2 passed; cases 3 and 4 failed on the missing row. Case 4's output showed the run ending `STOPPED: jobs that failed or passed their limit (parked, not committed): ka`, with `job ka hung ... (parked, siblings continue)` and `committed kc`.
- Green, after the change: the same command → `RESULT: ok: 4 case(s) passed`. The PASS lines for cases 3 and 4 were shown; the output was cut to the last 30 lines, so cases 1 and 2 showed only in the count.
- `bash tools/tests/run-limits-wire-test.sh 2>&1 | tail -n 30` → `RESULT: ok: 4 case(s) passed`. PASS lines shown: `turns: 140` raises the cap (DONE), the 130-turn `backstop` case, and the 130-turn WARN case (exit 0). The PASS line for the over-limit case (case 1) was cut by `tail`, so its seconds are not quoted.
- `wc -l`: `tools/run-wave.sh` 241, `tools/run-refusals.sh` 137, `tools/run-guard.sh` 48, `tools/tests/run-wave-refusals4-test.sh` 99.
- `tools/mine.sh 2>&1 | tail -n 40` → `RESULT: ok: 0 file(s) formatted, 0 package(s) analyzed, 0 package(s) tested` (no .dart file changed, so nothing to format or analyze).
- `tools/check.sh` not run (the brief leaves it to the script).
- The brief's separate review step was not run by me.

## Choices made

- The limit why text is `passed its limit` with no minutes: `limit_stop` already logs the minutes in its own note.
- The `refusal-stops.txt` check in the tests is `grep "^ka:"` against `$work/refusal-stops.txt`. `WORK` is `${RUN_WORK:-...}` (run-jobs.sh:138) and the fixture sets `RUN_WORK="$work"`, so the path is right. If that ever changed, the check would pass without looking at the file.
- Guard form: `declare -F refusals_killed > /dev/null && refusals_killed ...` as the brief specifies. `tools/run-*.sh` has no `set -e`, so the `&&` returning 1 when the function is missing only skips the note.

## Questions

1. Should `build_template` in `tools/tests/run-wave-lib.sh` copy `tools/run-guard.sh` too? Every wave fixture would then get the idle guard. The lib is outside this job's allow list, so I copied it only in case 4.
2. Should the two new cases move to their own file? The brief put them in `run-wave-refusals4-test.sh`, which is what I did.

## Suggestions

- The `killed` row carries `no log` and UNKNOWN counts, as the brief asks. A reader of REFUSALS.md cannot tell a limit kill from an idle kill except by the note in run.log. A `why` column would help, but that changes the table shape of `refusals_scan`, so I left it out.

## Commit message — a draft: a subject line under 72 characters, a blank line, then at most 8 lines on what changed and why.

runner: a limit- or idle-killed job gets a killed REFUSALS.md row

A job parked for passing its limit or for idleness was never in
REFUSALS.md, so a run that killed a job showed no refusal row for it.
refusals_killed writes one row of kind killed with UNKNOWN counts and a
note, and never touches refusal-stops.txt (its commands were not read).
limit_stop and idle_stop call it, guarded for stand-in workers, before park.
run-wave-refusals4-test.sh gets a limit case and an idle case; both failed
on the old code and pass now. The park and the run's end state are unchanged.

Co-Authored-By: Claude Haiku 5.5 <noreply@anthropic.com>

## Status row — one line for the milestone's STATUS.md: what is now done, and what is open.

tools6 k1: done — a job killed by its limit or idleness gets a REFUSALS.md `killed` row (4/4 refusals4 cases, limits wire 4/4); open: none.

## Delete — the files to delete, one `- path` line each (only files you may change), or `- none`. You can't delete files: the script deletes these after you finish.

- none
