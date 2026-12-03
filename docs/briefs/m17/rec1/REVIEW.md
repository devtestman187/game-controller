## Summary

Verdict: one fix batch (all changes are shell tests and docs; no phone or Dart file in the run).
Counts: must 5 · should 7 · could 8.
Dropped as closed by the final code: wave1 must 1 (tools/commit-record.sh is 100755 at f8fd88a9: `git diff --summary` shows `create mode 100755`), wave1 should 3 (every argument is checked now, `..` refused), wave3 should 2-4 and wave4 should 3 (owner decisions Q36/Q37, or the c3 mode claim is wrong at f8fd88a9).

Five findings that matter most:
1. tools/tests/run-wire-test.sh:141 case 13 greps `batch records (stub)`, which the stop's own STOP.md commit also carries, so the removal is not proven.
2. tools/tests/run-wire-record-test.sh:53 and :63 cases 2-3 pass on the old runner, so they do not test the new push switch.
3. tools/tests/commit-record-test.sh:78 the origin check passes with the script absent (red run 1 of 19).
4. tools/tests/commit-record-paths-test.sh:139 and :147 the ride-along and tracked-deleted accept cases pass on the c1 core; no refusal case for docs/code-health.md alone.
5. tools/run-jobs.sh:185-187 save_extras ignores failed git add/commit, so the run reports DONE with extras uncommitted.

Owner questions: records are no longer pushed even with RUN_PUSH=1 (is that wanted?); should save_extras commit route go through commit-record.sh; which error policy for save_extras.

## Findings

- **must** fixed (f4) tools/tests/run-wire-test.sh:141 Case 13 greps the stub subject `batch records (stub)`, which the same run's STOP.md commit also carries, so it passes even if the removal is never committed → assert the first record-args line names `$batch/STOP.md` (from: wave4)
- **must** fixed (f3) tools/tests/run-wire-record-test.sh:53 and :63 Cases 2 (RUN_PUSH=1 moves origin) and 3 (NO_PUSH=1 wins) pass on the old runner, which also pushed and honoured NO_PUSH → in case 2 also assert origin has no `batch records` commit, so the case fails on the old code (from: wave4)
- **must** fixed (f3) tools/tests/commit-record-test.sh:78 "origin refs unchanged after a run" has no `[ -f "$SCRIPT" ]` gate (lines 79-81 have one), so it passes with the script absent → add the same gate on line 78 (from: wave1)
- **must** fixed (f3) tools/tests/commit-record-paths-test.sh:139 The ride-along accept case (batch file + docs/code-health.md) passes on the c1 core, so it does not test the path rules → add a refusal case: `docs/code-health.md` alone is refused with "at least one path under" (from: wave2)
- **must** fixed (f3) tools/tests/commit-record-paths-test.sh:147 The tracked-deleted accept case also passes on the c1 core → name it as a preserved-behaviour guard in its comment, and add a never-tracked missing path refusal (from: wave2)
- **should** tools/run-jobs.sh:185-187 save_extras does not check `git add`, `git commit` or `git push`; a failed add or an ignored extra (plain `git add` refuses it) is skipped silently and the run still ends DONE → `|| stop "save_extras could not commit: $*"` on each call (guidelines §2: no swallowed error) (from: wave4)
- **should** tools/tests/run-wire-record-test.sh:93 The sed range copies `save_extras` but not `pushing()` (defined at run-jobs.sh:189), so in case 7 `pushing || return 0` returns early and the push branch never runs → add `/^pushing()/p` to the sed (from: wave4)
- **should** tools/commit-record.sh:2-3 The header says "m17 rec1 c1" and "no -A, no -f", but line 75 runs `git add -f` for run.log, and lines 2-7 do not name the three allowed files or the rules → reword the header to name the one force-add and the path rules (from: wave2)
- **should** tools/tests/commit-record-paths-test.sh:135 No accept case for docs/briefs/m17/STATUS.md or docs/flash-lessons.md alone, and no refusal for a named file with no batch path (rule at tools/commit-record.sh:64) → add one accept and one refusal case for each (from: wave2)
- **should** tools/run-jobs.sh:50-64, :181, :184, :187, :343, :350 New or changed lines are over 120 columns (grep `.{121,}` also hits :56; check :35) → rewrap to 120 (from: wave4)
- **should** docs/dev-tools.md:464 Says the runner "commits and pushes each job"; now it pushes only with RUN_PUSH=1 and records are never pushed → reword that sentence (from: across jobs)
- **should** docs/briefs/m17/rec1/f2-report.md:27 Says the `STUB_RECORD_FAIL=1` refusal path is exercised by the wave cases; only tools/tests/run-wire-record-test.sh:76 sets it → say no wave case covers it (report only; history) (from: wave3)
- **could** tools/run-jobs.sh:170-173 save() shifts away its message argument, and every caller still passes one → drop the parameter from save() and its callers, or say in the comment why it stays (from: wave4)
- **could** tools/tests/commit-record-test.sh:121 The `2>/dev/null` covers only `chmod`; `cp` is not silenced, although c1-report.md:51 says the copy is → move the redirect onto the `cp` (from: wave1)
- **could** docs/briefs/m17/rec1/running-thumb-batch-SKILL-draft.md:24 The `:50` block says batch-close's records go through tools/commit-record.sh; tools/batch-close.sh:14 says it commits nothing itself (the wave4 reading; not re-checked here) → reword after the owner checks the close-out sequence (from: wave4)
- **could** docs/flash-digest.md:28 The start line still says `WORKER=claude NO_PUSH=1`; still works, but the default is now no push → drop `NO_PUSH=1` in a docs job (from: across jobs)
- **could** docs/briefs/m17/rec1/c4-report.md:1 No `## Summary` block; run-jobs.sh:341 logs a finding for it on every run → history; no fix needed (from: wave4)
- **could** docs/briefs/m17/rec1/c1-report.md:33 and :73, c2-report.md:54, f1-report.md:15 Report wording: "fresh mktemp -d", "refuses the bash call forms", "five files", the :82 line → history; leave as is (from: wave1, wave2, wave3)
- **could** tools/tests/run-stops-test.sh:75 Heredoc stub next to a printf stub → keep (correct) (from: wave3)
- **could** across jobs: the same four-line commit-record stub is copied into seven fixtures (run-wave-lib.sh, run-worker-switch-test.sh, five f1 files) → a shared helper later; the brief forbade one now (from: across jobs)

## Open questions

- Do records need a push under RUN_PUSH=1? (c3 Q2, wave4) → keep as built: records are never pushed; the owner confirms.
- Is any batch outside docs/briefs/m17 still in use? (c3 Q3) → no; the script refuses it at its first record commit, which is the intended stop.
- Is "no spaces" dropped from the driver-kit rule on purpose? (c4 Q1) → keep c4's wording: no chain with other commands, since the call takes paths.
- Should c5 `:63` and `:66` get a commit-record route? (c5 Q1) → no; neither line has commit wording.
- Does batch-close commit anything? (c5 Q2) → no per tools/batch-close.sh:14 (wave4 reading); reword `:50` before the owner applies the draft.
- Does commit f0fc47ac exist? (c5 Q4) → not checked; the owner confirms.
- What is "replaced ladder level ?" in run.log:103 (HAND-FIX-EVENT f1)? → the level is unrecorded; the owner says what it was.
- REFUSALS.md has stop rows for wave1 and wave4 reviews (refused git commands) and f1 killed after 10 min idle → the owner decides whether these count as stops; no change here.
- Hand-fix f1 (run.log:102: 5 files applied by apply-job.sh): the tests-first proof exists in f1-report.md, but the run-stops red run is not clean (f1-report.md:27); review exists (wave3-review-report.md) → accept; the owner's Q37 already took this.
- save_extras error policy (wave4) → stop on failure, not a silent skip.

## Numbers against targets

- tools/tests/run-stops-test.sh: about 240 s (282 s in the full check) against the brief's 120 s limit → miss, accepted by the owner (Q36/Q37, committed 420 s limit); the split is open.
- tools/tests/run-wire-test.sh 58 s, tools/tests/run-wire-record-test.sh 42 s, run-wave-refusals3 61.5 s, others 38-49 s → all under 120 s (from reports; not re-run).
- Whole-file seconds from the verdicts: process3-fix1 32 s, run-base 34 s, run-gate 50 s, run-limits-wire 39 s → under 120 s (from the runner's full check).
- tools/run-jobs.sh 376 lines (was 380) → within the 380 guideline for lib files; not a lib file.
- tools/commit-record.sh 91 lines, commit-record-paths-test.sh 160, commit-record-test.sh 138, run-wire-record-test.sh 116 → all within limits.
- Red counts: commit-record-test 1 of 19 (the false pass), paths test 8 of 36, run-wire-record 5 of 7 (cases 2-3 not red, see must).
- Green counts: commit-record-test 19 of 19, paths test 36 of 36, run-wire-test 12 of 12, run-wire-record-test 7 of 7 (reports only).

## Could not check

- No test was run (read-only job); every RESULT line and every second is taken from the reports.
- `git check-ignore -v` was refused in wave4, and `git ls-tree` in wave1 (both `not read`); whether save_extras' plain `git add` silently skips an ignored always-fine file is not checked.
- not read: docs/coding-guidelines.md, docs/review-rules.md (the checks above used the worker extract's rules, plus the wave reviews' citations).
- not read: docs/briefs/templates/COMMON.md and tools/run-steps.sh, tools/run-review.sh (not in the change list).
- docs/driver-kit.md section 12 (the "runner commits REPORT.md" claim), and tools/batch-close.sh:14, were not read.
- Symlink cases in commit-record-paths-test.sh were skipped on this machine (c2 report).
- A fresh Windows clone keeps the exec bit of tools/commit-record.sh: the index mode is 100755 at f8fd88a9 (`git diff --summary`), but a clone with core.fileMode false was not tested.
- Fixed, unverified: needs device check — tools/run-jobs.sh:177 `[ -x tools/commit-record.sh ]` guard and the mode fix (the 100644 mode was read from the index, not reproduced through a real runner record commit).
- Fixed, unverified: needs device check — run-stops fixture stub (f1): the red run was contaminated by a mid-run edit, so the cause was not reproduced (f1-report.md:27).
- Fixed, unverified: needs device check — records no longer pushed under RUN_PUSH=1 (c3): the old push was not measured against a real remote; cases 2-3 pass on the old runner too.
- Fix sizing (no phone-pinned findings: no controller_app file in the run, so no `phone` check: lines):
  - Job 1: tools/tests/run-wire-record-test.sh (findings :53, :63, :93) — 3, one file.
  - Job 2: tools/tests/run-wire-test.sh:141; tools/tests/commit-record-test.sh:78 and :121 — 3, two files.
  - Job 3: tools/tests/commit-record-paths-test.sh:139, :147, :135 — 3, one file.
  - Job 4: tools/run-jobs.sh:185-187 (save_extras), :170-173 (save shift), and the long lines — 3, one file.
  - Job 5 (docs): tools/commit-record.sh:2-3 header, docs/dev-tools.md:464, docs/flash-digest.md:28 — 3, disjoint files.
  - Job 6 (optional, history): the report wording lines and f2-report.md:27 — owner may skip.
  - Jobs 1-5 share no file, so they run in one wave.

## Commit message — a draft

review: rec1 run findings for Claude (read-only)

Read-only review of the rec1 run's commits as one change. Five must
findings: run-wire-test case 13 and run-wire-record cases 2-3 do not
prove the new behaviour, commit-record-test's origin check passes
without the script, and two accept cases in commit-record-paths-test
guard nothing new. Also: save_extras swallows git errors, stale docs,
long lines, and missing named-file tests. No code changed.

## Status row

rec1 run review: done, 5 must, 7 should, 8 could; open for Claude: one fix batch in five jobs (run-wire-record, run-wire-test + commit-record-test, commit-record-paths-test, run-jobs save_extras, docs), plus owner questions on record pushes and save_extras' error policy.

## Delete

- none
