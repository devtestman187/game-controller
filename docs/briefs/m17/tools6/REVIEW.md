# tools6 run review (read as one change, 3ffdf955..43746e1c)

## Summary
- Verdict: **one fix batch**. No must is open. Three calls for Claude before the batch: the MISSING-guard handcommit wording (`tools/verify-batch.sh:171`), the HEAD-only refusals guard (`tools/run-wave.sh:196`), and where `job_orphans` sits (`tools/run-wave.sh:174`).
- Counts (open): must 0 · should 14 · could 16.
- Top five: (1) `tools/run-scope.sh:16,62` exports `SELFTEST_ONLY` into the runner's shell; (2) `docs/briefs/m17/guards1/refusals-rules.md:22` says a `..` climb below 0 is both STOP and COUNTED; (3) `tools/verify-batch.sh:171` prints `OK handcommit` when run.log says MISSING; (4) `tools/run-wave.sh:196` guard is off when a commit deletes the file; (5) `tools/run-wave.sh` is 249 lines against the 250 gate.
- Closed since the wave reviews (checked in the files, not listed): verify-batch killed-row must x2 and its fixture; turn-cap and refusals guard labels; grep-only gate test; brief-check non-digit and no-model turns cases; driver-kit Haiku sizes; run-stop header and cut case; refusals-rules git forms; run-refusals header; run-wave-refusals4 case name.
- Hand-fixes: none. `run.log` has no `HAND-FIX` line, so no tests-first proof or review report is due.
- Fixed, unverified: needs device check: the `fmt.sh` symlink refusals (`tools/fmt.sh:30,:32`, tests SKIP here). Also unverified: `job_orphans` kill (`tools/run-guard.sh:50`, no test).
- Phone: no finding is pinned by controller_app tests; all are `tools/` or `docs/` files (`check: tools` or none).
- Owner question that matters most: `tools/tests/run-stops-test.sh` ran past the 120 s foreground limit (fx3); see Open questions.

## Findings
- **should** tools/run-scope.sh:16 `export SELFTEST_ONLY` (again at :62) puts the narrowed list into the runner's main shell, where the over-cap verify runs `tools/check.sh $suites` (tools/run-wave.sh:79) → keep it a plain shell variable and pass it on the check.sh line, as CHECK_SKIP is passed (from: wave2-fx1)
- **should** tools/run-scope.sh:37 `scope_selftest` runs even under `RUN_CHECK_FULL=1`, which the header at :9 says skips none → call it only when `RUN_CHECK_FULL` is not 1, and add the case to tools/tests/check-scope-test.sh (it has no RUN_CHECK_FULL case) (from: wave2-fx1)
- **should** tools/verify-batch.sh:171 with run.log MISSING and no hand commit, the handcommit line prints `OK` (:183), while fx2's brief reads FAIL → make MISSING fail the handcommit line, or have the owner accept OK (design call) (from: wave3-k14a)
- **should** tools/run-wave.sh:174 `job_orphans` runs right after `wait`, before refusals_park (:178), apply_safe (:182) and turn_cap (:187); brief item 5 asked for it after the last use of the job folder → confirm the placement or move it (design call) (from: wave1-k10a)
- **should** tools/run-guard.sh:50 `job_orphans` and its `orphans killed` run.log line have no test (no test names it) → a new test file with a fake LOGS holding a `job worktree` line and a PROC_SWEEP_LIST; check one note per killed pid (from: wave1-k10a, k11)
- **should** tools/run-wave.sh:196 the guard reads `git cat-file -e HEAD:tools/run-refusals.sh` only, so a commit that deletes the file and its copy turns the guard off with no line in run.log → Claude decides: check the history (`git log --all -- tools/run-refusals.sh`) or state the limit in the header at :19-20 (from: wave1-k4)
- **should** tools/refusals.dart:1-2 the header still says COUNTED means "routine, inside the job's worktree"; k14a made any refused Read, Glob or Grep COUNTED → reword the two lines (from: wave3-k14a)
- **should** tools/refusals_files.dart:40 the `_tree == null` branch of `_isOutsideTree` runs in no test: every call passes `--tree` (tools/tests/refusals-read-test.sh:25, tools/tests/refusals-test.sh:27) → add a case in its own block that runs without `--tree` and expects STOP for `cat /etc/hosts` (from: wave4-k14b)
- **should** tools/tests/refusals-test.sh:110 no case pairs an outside path with another STOP rule (the only `sed -i` case is in-tree) → add `denial stop-sed-i-outside-path STOP 'sed -i s/a/b/ /etc/hosts'` after :110 (from: wave4-k14b)
- **should** docs/briefs/m17/guards1/refusals-rules.md:22 "going below 0 is STOP" for a `..` climb, and in the same line a `..` climb below 0 is COUNTED → say a climb below 0 is COUNTED as an outside path and only `cd ..` at depth 0 stays STOP (from: across jobs, k14a/k14b)
- **should** tools/tests/refusals-test.sh:182-187 the block of find `-fls`, sed `-nf`, grep `--file=` and git `--out` cases passes on the old checker (wave1 says so) and is not labelled a regression guard → add the label to the comment at :182-183 (from: wave1-k10a)
- **should** tools/tests/run-refusals-test.sh:211-216 case 17 passes on the current guard and has no regression-guard label; the hand-written stop fixtures at :219-230 still bypass real stops → label the case; convert the loop to real stops (k10b Q2) (from: wave1-k10a, k10b)
- **should** tools/fmt.sh:30,:32 the symlink refusal and the outside-by-symlink check have no live test: tools/tests/fmt-test.sh:63,:68 print SKIP here → Fixed, unverified: needs device check; run the two cases where symlinks are real, or add a junction case (from: wave1-k3)
- **should** tools/run-wave.sh:249 the file grew 234 → 240 (k4) → 244 (k9) → 246 (k11) → 249 (k13), against the 250-line gate → the next job that touches it breaks the gate; Claude to split the refusals or turn-cap helpers into their own sourced file (from: across jobs)
- **could** tools/tests/refusals-test.sh:65 and :169-170 comment lines over 120 columns → rewrap (from: wave1-k10a)
- **could** tools/run-guard.sh:50 header over 120 columns → rewrap (from: wave1-k10a)
- **could** tools/proc-sweep.sh:3 header over 120 columns → rewrap (from: wave1-k10a)
- **could** tools/run-refusals.sh:98 `refusals_end` header over 120 columns → rewrap (from: wave1-k10a)
- **could** tools/brief-check-rules.sh:25,:26,:36 `fail` messages over 120 columns → wrap each across two lines (from: wave2-fx1)
- **could** tools/run-wave.sh:102 comment over 120 columns → rewrap (from: wave2-fx1)
- **could** tools/tests/proc-sweep-test.sh:53,:55-57 new lines over 120 columns → rewrap the new lines only (from: wave1-k10a)
- **could** tools/verify-batch.sh:171 line about 170 columns (also :183 wording, see the should above) → split after `&&` (from: wave3-k14a)
- **could** tools/run-guard.sh:30,:44,:46 `${RUN_JOB_IDLE_MIN:-10}` in three places; :35 and :52 write the same `sed` for the job worktree → one named default and one helper (from: wave1-k10a, wave2-k11)
- **could** tools/run-wave.sh:195 the "by design" wording and the deletion-commit note the k13 brief asked for are gone → restore them when the :196 guard changes (from: wave2-fx1)
- **could** tools/tests/refusals-read-test.sh:37 and :44 `read-no-path` and `read-path-not-string` pass on the old code and are unlabelled → add `# Regression guard` above :37 (from: wave3-k14a)
- **could** tools/tests/refusals-read-test.sh:50 brief item 3's `for f in /etc/passwd; do cat $f; done` case is not in this file (it is STOP in tools/tests/refusals-test.sh:122) → add a STOP line here or name :122 in the report (from: wave4-k14b)
- **could** tools/tests/run-pause-test.sh:31 case 4 covers only a missing report; the brief asked for "no report (or unreadable)" → add a directory-as-report case expecting rc 7 (from: wave2-fx1)
- **could** tools/run-scope.sh:55 `git status --porcelain` plus `sed 's/^...//'` misreads renames and quoted paths, and `tools/sub/x.sh` matches no pattern → use `-z`, or name the limit in the header (from: wave2-fx1)
- **could** tools/verify-batch.sh:168 the OK wording still says "none UNKNOWN" although killed UNKNOWN rows pass → reword (from: wave2-k5)
- **could** tools/tests/verify-batch-test.sh (the `cases=38` count is by hand; no RESULT line) → count at runtime, or print a RESULT line (from: wave3-fx2, k5)
- **could** docs/briefs/m17/tools6/k1-report.md and f1-report.md have no `## Summary` block (f1 has no Hand-over either) → committed reports are records; note only, no rewrite (from: across jobs)

## Open questions
1. verify-batch `handcommit` with MISSING and no hand commit: OK or FAIL? Suggest FAIL, as the fx2 brief reads, because a MISSING guard can hide a hand commit.
2. Refusals guard and a deleting commit: check history or state the limit? Suggest the history check (`git log --all -- tools/run-refusals.sh`).
3. `$HOME/x` (k14b), a path in a `for` header and an outside `cd` stay STOP, not COUNTED as the brief said? Suggest keep STOP: rule 8 and `refusals_parse.dart` are outside allow:.
4. `job_orphans` before apply, or at the end of `finished_job` as brief item 5 says? Suggest keep the current placement and confirm (the worker has exited, so nothing writes to the folder).
5. `run-stops-test.sh` over the 120 s foreground limit (fx3): raise the limit or split the script? Suggest split; no result was seen in the foreground run.
6. `turns: 35 ` with a trailing space FAILs (fx1 Q1)? Suggest the field helper trims the value, so the rule keeps its meaning.
7. `RUN_CHECK_FULL=1` and "nothing matches" (k12 Q1): any unnamed changed file runs the whole suite? Suggest yes, the stricter reading.
8. `kind` `killed` for review jobs (f1 Q3)? Suggest keep it: the row is accurate.
9. Shared `refusal-stops.txt` in run-refusals-test.sh (f1 Q2, k10b Q2): per-case file? Suggest yes.
10. Does `mine.sh` run the bash tests (fx1 Q2, k9 Q2)? No; the combined check runs them only when a tools file changed. Suggest accept, and add the .sh tests to a suite only if the owner wants them every wave.
11. k13 Q2: the dropped "by design" wording and the 250-line gate: restore on an extra line or split the file? Suggest split (see the gate finding).

## Numbers against targets
- `tools/run-wave.sh`: 249 lines against the 250 gate (k13): met, with no room for the next change.
- `tools/tests/run-stops-test.sh`: ran past 120 s in the foreground (fx3): missed; its 28 PASS came from a background run and is not checked here.
- Haiku turns: k12 used 37 turns against the cap of 35 (WARN, accepted by the runner): missed.
- Seconds per run: not measured in k2, k3, k12, k14b; k2 and k4 asked for them (wave1 could): missed.
- Combined check of wave 6: 542 s (k14a); no target stated.
- `tools/refusals_parse.dart`: 378 lines against the ~300 target (not a lib file, so no gate): missed, advisory. `refusals.dart` 280, `refusals_files.dart` 180: met.
- `tools/verify-batch.sh:171`: about 170 columns against 120: missed.

## Could not check
- Nothing was run: this review is read-only, and every test result is a report's claim.
- Not read: docs/coding-guidelines.md and docs/review-rules.md (the rules extract was used).
- Not read in full: tools/proc-sweep.sh, tools/fmt.sh, tools/selftest.sh, tools/refusals_parse.dart, tools/run-steps.sh, tools/check.sh, tools/flash.sh; the whole diff was too large to read in one pass, so the findings name the files read.
- Questions of k7 and k14a: no `## Questions` heading was found in those reports, so they are not collected.
- The background output of run-stops-test (task bxw0xwme5) was not read.
- STATUS.md does not exist in the folder: no status row was compared against it.
- Symlink behaviour on this PC was not checked.

## Commit message — a draft
review: tools6 run review, findings for Claude (no code change)

Read the run's 98-file change as one unit against the per-job reviews and
the rules. No must is open. Fourteen should and sixteen could findings
remain, most in tools/run-scope.sh, tools/run-wave.sh and the refusals
rules. Several earlier findings were checked and closed. Verdict: one fix
batch, with three calls for Claude first. Report only; no code changed.

## Status row
tools6 run review: done, one fix batch (0 must, 14 should, 16 could); open: SELFTEST_ONLY export and RUN_CHECK_FULL scope, MISSING handcommit wording, HEAD-only refusals guard, job_orphans test and placement, refusals-rules.md:22 contradiction, run-wave.sh at 249/250 lines, symlink cases untested (needs device check).

## Delete
- none
