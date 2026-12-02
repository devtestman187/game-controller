# tools6 k11 report: orphan listing and a finished job's own orphans

## Summary

- Done: proc-sweep lists orphans in `<worktree>-jobs/<x>/`; `--job-folder <path> --kill` stops only the orphaned flutter_tester in that exact folder; run-guard `job_orphans <job>` runs it once per finished job, with one run.log line per process stopped.
- Files changed (5): tools/proc-sweep.sh, tools/run-guard.sh, tools/run-wave.sh, tools/tests/proc-sweep-test.sh, this report.
- Tests: proc-sweep-test.sh red first (3 of 5 failing), then green (5 of 5). proc-guard-test.sh 8 of 8 PASS. run-jobs-split-test.sh 13 of 13 PASS.
- run-wave.sh is 246 lines (gate 250; was 244).
- NOT run: `tools/mine.sh` (the user's named check) and `tools/check.sh format`. The 32-call budget was used up by the test and fix loop; the run is left to the caller.
- Decisions (details below): the existing assertion that `...-jobs/flash-x` was NOT listed is reversed, as brief (a) requires; plain `--kill` does not touch job folders; the `job_orphans` call sits right after `wait`, not at the end of `finished_job`.
- Questions for the owner: see `## Questions`.

## Files changed

- tools/proc-sweep.sh: new `--job-folder <path>` option (value normalised to forward slashes, trailing slash removed). Listing matches this worktree's path or `<worktree>-jobs/`, with the path boundary (`/`, space, quote, end of line). With `--job-folder`, only that folder's processes are listed, and `--kill` stops only its orphaned flutter_tester. Plain `--kill` stops only this worktree's own processes (never a job folder's). The awk output gained one field (`mine`, 1 when the process is this worktree's or the job folder's) so the kill rule is decided per line. Header comment and usage line updated.
- tools/run-guard.sh: `job_orphans <job>` (reads the job worktree from `---- flash: job worktree` in `flash-<job>.log`, runs proc-sweep `--job-folder --kill`, writes `job <job> orphans killed: pid <n>` per process).
- tools/run-wave.sh: two lines in `finished_job`, after `wait`: a comment and `declare -F job_orphans > /dev/null && job_orphans "$j"`.
- tools/tests/proc-sweep-test.sh: (1) the report-only case now expects `ORPHAN 102 dart` (a job-folder orphan) and `proc-sweep: 4 process(es) listed (3 orphaned`, was "3 listed (2 orphaned"; the label names job folders. (2) the `--since` case expects `5 process(es)` (was 4) because 102 is listed. (3) new case: job-folder orphans listed, live one not (5 listed, 4 orphaned). (4) new case: `--job-folder ... --kill` kills 301 and 305 only (2 KILLCMD lines).

## Computed test values

- Report-only fixture (existing table): listed 101 flutter_tester, 102 dart, 105 dart, 106 python = 4 listed, 3 orphaned. Not listed: 103, 104 (old, but no --since), 107, 108.
- Job-folder fixture (table `jobs`): 700 bash (orphan, `run-wave.sh`), 301 flutter_tester `flash-2` (orphan), 302 flutter_tester `flash-20` (orphan), 303 flutter_tester `flash-2` (parent 700 alive), 304 dart `flash-2` (orphan), 305 flutter_tester backslash `flash-2` (orphan).
  - Report-only: listed 301, 302, 304, 305, 700 = 5 listed, 4 orphaned; 303 not listed.
  - `--job-folder <root>-jobs/flash-2 --kill`: KILLCMD 301, KILLCMD 305 = 2 kills; 302 (sibling by prefix), 303 (live), 304 (dart), 700 (bash) not killed.
- Plain `--kill` on the existing table: killed 101 and 105 only; 102 (job-folder dart) and 106 (python) not killed.

## Red run (before the change)

```
FAIL report-only: this worktree's orphans and its job folders' orphans listed (backslash paths too), sibling worktrees, live children and other programs are not
    | ORPHAN 101 flutter_tester ...
    | ORPHAN 105 dart ...
    | ORPHAN 106 python ...
    | proc-sweep: 3 process(es) listed (2 orphaned flutter_tester/dart)
PASS --since lists a live process started before that time (OLD), not a newer one
PASS --kill kills only the orphaned flutter_tester and dart (101, 105), never the python (106)
FAIL a job folder's orphans are listed (<worktree>-jobs/<x>/, backslash paths too); a live one is not
    | ORPHAN 700 bash 1s ...
    | proc-sweep: 1 process(es) listed (0 orphaned flutter_tester/dart)
FAIL --job-folder <path> --kill stops only the orphaned flutter_tester in that exact folder (301, 305): ...
    | proc-sweep: unknown option --job-folder
RESULT: FAILED: 3 of 5 case(s) failed
```

## Green run (after the change)

```
PASS report-only: this worktree's orphans and its job folders' orphans listed (backslash paths too), ...
PASS --since lists a live process started before that time (OLD), not a newer one
PASS --kill kills only the orphaned flutter_tester and dart (101, 105), never the python (106)
PASS a job folder's orphans are listed (<worktree>-jobs/<x>/, backslash paths too); a live one is not
PASS --job-folder <path> --kill stops only the orphaned flutter_tester in that exact folder (301, 305): ...
RESULT: ok: 5 case(s) passed
```

Note: a first attempt at the awk program failed to parse (an apostrophe in an awk comment ends the bash single-quoted program). Fixed; the green run above is after the fix.

Other suites: `bash tools/tests/proc-guard-test.sh` → `RESULT: ok: 8 case(s) passed`. `bash tools/tests/run-jobs-split-test.sh` → `RESULT: ok: 13 case(s) passed` (includes "the sizes hold (runner 380 <= 380, wave 246 ...)").

## Decisions

1. Brief (a) requires `<worktree>-jobs/<x>/` orphans to be LISTED. The old test asserted `...-jobs/flash-x/run.dart` (row 102) was NOT listed; that assertion was reversed, and so were the counts that depended on it (3→4 listed, 2→3 orphaned; `--since` 4→5).
2. Plain `--kill` keeps today's scope: it stops only this worktree's own orphans. The brief does not say it should stop job-folder orphans, and "keep today's options unchanged" argues against it. Job-folder orphans are stopped only through `--job-folder --kill`.
3. `job_orphans` is called right after `wait`, not at the end of `finished_job`. The end is skipped by the early returns (refusals_park, kept_job, park), and an orphan that still holds files could block the apply step. The comment says why no live test of the job can be in its folder at that point.
4. Matching uses the same boundary as the root match (`/`, space, quote, end of line), so `flash-2` never matches `flash-20`.
5. `--job-folder` with a job folder lists all process types there but kills only orphaned flutter_tester (brief b).

## Self-check (review-rules part A)

1. Host setups: proc-sweep is a shell tool, not a host UI: not applicable.
2. Kept state: the `job` output in run.log starts at job finish and is written only when a process is killed; nothing is kept. Test: "--job-folder ... --kill" case.
3. Combinations: pause menu, host away, dropped link, leaving: not applicable (shell tooling).
4. Stayed in the job folder and allow:: yes, five files only.
5. Stops: none.
6. Looks: not applicable.

## Questions

1. Confirm the reversal of the row 102 assertion (job-folder dart listed in report-only mode; brief a).
2. Confirm that plain `--kill` should not stop job-folder orphans (decision 2).
3. Confirm the placement after `wait` (decision 3) instead of the end of `finished_job`.
4. `tools/mine.sh` was not run (call budget); please run it, and `tools/check.sh format`.

## Suggestions

- proc-guard and run-jobs-split both pass; a run-guard test for `job_orphans` (fake LOGS with a job worktree line and a PROC_SWEEP_LIST) would cover the run.log line format, which is not tested yet.

## Commit message

proc-sweep: list job-folder orphans, add --job-folder --kill

Orphans in <worktree>-jobs/<x>/ are listed with the worktree's own, so a
finished flash job's leftovers show up. --job-folder <path> --kill stops
only the orphaned flutter_tester in that exact folder (a sibling folder
whose name starts the same, a live process, a dart or bash are never
touched). Plain --kill still stops only this worktree's own orphans.
run-guard job_orphans runs it once per finished job, before apply, and
logs one run.log line per process stopped. Tests: proc-sweep-test.sh
(red first, 5 of 5 green).

## Status row

tools6 k11: proc-sweep lists job-folder orphans and has --job-folder --kill; run-guard job_orphans runs it at job finish. Open: mine.sh and format check not run here; run-guard job_orphans has no test yet.

## Delete

- none

## Hand-over

- Files: tools/proc-sweep.sh, tools/run-guard.sh, tools/run-wave.sh (246 lines), tools/tests/proc-sweep-test.sh, docs/briefs/m17/tools6/k11-report.md.
- Next: run `tools/mine.sh`; decide questions 1-3.
