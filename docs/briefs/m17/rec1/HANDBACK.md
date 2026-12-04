# rec1 hand-back (batch session, Dec 3)

## FINAL (Stage 10, Q47 A): DONE, batch closed
tip: 62cf66c1 | range: f0fc47ac..62cf66c1 | RESULT: DONE: 11 jobs, 7 min | full check: All checks passed (batch-close, 34 s, 11 cached) | nothing pushed | tools.frozen/ removed | no runner alive
- F2: report.md removed (753024d0, two calls). F3: no report.md in any case remains. F4: REPORT.md restored from the backup; sha256 b3c4773f... on both.
- F5: `report` was dropped from waves.txt. F6/F7: r1.md committed (6c9e9cd1, two calls; no case clash; owner lines quoted verbatim).
- r1 ran and was committed as 762dc68c with exactly REPORT.md and r1-report.md. All three backup owner: lines are verbatim in the committed REPORT.md (lines 1-3, checked line by line). Wave-8 review: 0 must; its two wording shoulds went to code-health (Q45: no missing owner line, no wrong figure).
- F9: batch-close committed nothing (62cf66c1 before and after). It added the full-check line to run.log and set the STATUS line's tip to 62cf66c1.
- Facts the spec asks for:
  - save() is at tools/run-jobs.sh:170, save_extras at :181 and the commit-job call at :343; the file is 376 lines.
  - tools/commit-record.sh is mode 100755 (5fa734dd).
  - Wire-test times in the full selftest: run-wire 68 s, run-wire-record 45 s.
  - All five run-review musts are fixed (f3, f4, f5), and each is proven on the old code.
- Owner lines in REPORT.md: wave1, f1, wave4. Driver faults recorded: the HANDBACK mid-file insert (Q40) and the report.md / REPORT.md clash (Stage 9 section).
- Uncommitted paths, all records: every one of these, and nothing else, is in `git status`:
  - docs/briefs/m17/rec1/DRIVER-NOTES.md
  - docs/briefs/m17/rec1/HANDBACK.md
  - docs/briefs/m17/rec1/PRE-RESTART.md
  - docs/briefs/m17/rec1/RELEASE-NOTES.md
  - docs/briefs/m17/rec1/REVIEW-VERDICTS.md
  - docs/briefs/m17/rec1/waves.txt
  - docs/briefs/m17/rec1/run.log
  - docs/briefs/m17/rec1/REPORT.md (Q48 owner: line appended at :61, after r1's commit)
  - docs/code-health.md
  - docs/briefs/m17/STATUS.md
  Nothing under tools/ or packages/ is uncommitted.
- Command main runs last, as one call, after the trial PASS (Q44 part 2):
  `tools/commit-record.sh docs/briefs/m17/rec1/DRIVER-NOTES.md docs/briefs/m17/rec1/HANDBACK.md docs/briefs/m17/rec1/PRE-RESTART.md docs/briefs/m17/rec1/RELEASE-NOTES.md docs/briefs/m17/rec1/REVIEW-VERDICTS.md docs/briefs/m17/rec1/waves.txt docs/briefs/m17/rec1/run.log docs/briefs/m17/rec1/REPORT.md docs/briefs/m17/STATUS.md docs/code-health.md`
- Release note for testers: "No change you will notice."
- Left in place: the backup E:/AI/backups/rec1-REPORT-owner-lines.md, the parked `report` job's worktree, f1's kept worktree, and scratchpad temp copies (proofs/).

no background command of mine is still running

## Stage 9 scope ruling + stage 7 part 2: report job PARKED; DRIVER FAULT (report.md = REPORT.md)
tip: 0571cc67 | range: f0fc47ac..0571cc67 | RESULT: STOPPED: jobs that failed or passed their limit (parked, not committed): report | my git writes: report.md brief 3ac200a0 (two calls) | tools.frozen/ in place | no runner alive
- E1: all four scope conditions hold, so D6's scope check is PASSED.
  - The forced run ran on 1ca541f5, with no tools/ change since.
  - Its command was exactly `bash tools/selftest.sh -j 4`, with no env override.
  - `RESULT: ok: 70` matches the 70 *-test.sh files at 1ca541f5.
  - The full list is in DRIVER-NOTES.md, with no FAIL and no timeout.
- B1: the backup E:/AI/backups/rec1-REPORT-owner-lines.md matched the working REPORT.md (sha256 b3c4773f..., git 51f30aa0). B2/B3/B4: the brief was written, brief-check ok, committed as 3ac200a0.
- DRIVER FAULT: I named the job `report`, so its brief is `docs/briefs/m17/rec1/report.md`.
  - This checkout has `core.ignorecase` true (NTFS), so report.md and REPORT.md are the same file.
  - My Write of the brief at 15:50 replaced the working REPORT.md that held the three owner: lines. The Write tool said "updated", and I did not stop on it.
  - The commit 3ac200a0 records that file as report.md (the brief).
  - The report job then wrote into the same file. The runner counts that as its brief, which is outside allow, so it gave result 4 and parked the job. The parked change is gone from the tree.
  - There is no REPORT.md on disk now; the one file is report.md, which equals HEAD.
- The three owner: lines survive in the backup (the last good copy, checked at B1), verbatim in report.md's brief text, and in DRIVER-NOTES.md. Restoring the backup is a hand restore that needs the owner's word (Q44). Not done.
- Not done: B6-B8 (no batch-close, no cleanup). STATUS.md has an uncommitted "Resume here (rec1" line added at 15:51.
- A fix needs a job name that doesn't collide with REPORT.md (for example `r1`), plus a decision on the committed report.md (3ac200a0) and on restoring REPORT.md. That's for main and the owner.

## Stage 9 (Q46 A): f5 DONE; D6 checks recorded; WAITING on the owner's scope-wording answer (not a park)
tip: 1ca541f5 | range: f0fc47ac..1ca541f5 | RESULT: DONE: 10 jobs, 6 min | my git writes: f5.md 6ad522ae (two calls) | tools.frozen/ in place | no runner alive
- D2 prototype, before f5: the case-2 line `[ "$(origin_sha)" = "$(git -C "$repo" log -1 --format=%H --grep='^job: ')" ]` FAILed on the 07bee01e runner (41 s) and PASSed on the current tree (35 s, 7/7). Case 1 already asserts origin unchanged and fails on 07bee01e, so it was not changed. Case 3 is unchanged.
- f5: committed 42521f66 with exactly its three paths. REVIEW.md:19 reads "fixed (f5)".
- Wave-7 review: 0 must; it confirms :19 ("the stub commits `job: <name>` ... so the grep matches the job commit"). Its should and could went to docs/code-health.md.
- :19 old-code proof: f5's committed test, run against the 07bee01e runner in a temp copy, rc 1 in 35 s:
  - `FAIL RUN_PUSH=1 passes --push to the job commit and origin moves (exit 0)` (case 2, :55);
  - `FAIL the default run commits the job without --push and leaves origin unchanged (exit 0)` (case 1).
  So :19 is proven. With stage 8's :18, :20, :21 and :22, all five musts are now proven on old code.
- Forced full selftest (`bash tools/selftest.sh -j 4`, committed limits, no override): `RESULT: ok: 70 script(s) passed (601s)`, with 70 PASS lines, no FAIL and no timeout. Some times: run-stops 279 s (limit 420), run-wire 68 s, run-wire-record 45 s, commit-record 19 s, commit-record-paths 37 s. The complete list is in DRIVER-NOTES.md.
- The scope check is NOT marked passed. The literal "selftest scope: every script" line is written only by the runner's check_scope (tools/run-scope.sh:64); a direct selftest run doesn't print it. Main has put that wording to the owner.
- verify's must check: all five must lines carry a fixed mark.
- Stage 7 part 2 is not started; it waits for the owner's answer.

## Stage 8 (Q45 A A): f4 DONE; rec1 PARKED, must :19 unproven on the old code
tip: 97f985bc | range: f0fc47ac..97f985bc | RESULT: DONE: 9 jobs, 7 min | my git writes: f4.md 2c12667b (two calls) | tools.frozen/ in place | no runner alive
- f4 committed 22cb2d65 with exactly its three paths. REVIEW.md:18 now reads "fixed (f4)". Wave-6 review: 0 must; it confirms the exact compare is correct and that lock_take writes nothing to STOP.md. Its should and could went to docs/code-health.md.
- The old-code proofs were run by the driver, because the worker's rules refuse writes outside its folder (flash.sh:272), which is the owner's fallback case. They ran on temp copies under the scratchpad, outside the worktree, each 120 s or less:
  | must | old code | result | time |
  |---|---|---|---|
  | :18 | run-steps.sh without the removal save | FAIL `the next start removes the last stop's STOP.md and commits the removal` (1/12) | 60 s |
  | :19 | 07bee01e runner | case 2 PASSES on the old runner (old record commits are pushed with "runner: ..." subjects, so the `batch records` grep at run-wire-record-test.sh:55-56 can't see them) | 35 s |
  | :20 | no commit-record.sh | FAIL `origin refs unchanged after a run` | 10 s |
  | :21 | c1 core 2035f88e | FAIL `docs/code-health.md alone is refused` | 26 s |
  | :22 | c1 core 2035f88e | FAIL `a never-tracked missing batch file is refused` | 26 s (same run) |
- Parked: must :19 is unproven. Q45 says a missing proof parks. A likely fix, for main: case 2 could assert that origin's tip is the job commit (it holds no record commit at all) instead of grepping one subject.
- Not done: the full selftest was not forced (the wave check was scoped to run-wire-test.sh, PASS 63 s). No report wave, no batch-close.

## Stage 7, part 1 (Q43 A): RESULT DONE; rec1 PARKED on an unconfirmed must mark
tip: 537b2088 | range: f0fc47ac..537b2088 | RESULT: DONE: 8 jobs, 10 min | no git write by me | REPORT.md untouched (no refused read this run) | tools.frozen/ in place | no runner alive
- f3 ran: 39 turns over its cap of 35, accepted by the runner's own checks; 4 min. Committed 09eafaf0. Wave-5 review 5ba3ac01; the run review was not re-run. No refusal (f3 0, wave5 0).
- Z7 checks:
  - Scope: the runner's check ran only f3's four tests ("selftest scope: only ..."). Per Q41 (3), I forced the full selftest myself (`bash tools/selftest.sh -j 4`, committed limits): `RESULT: ok: 70 script(s) passed (601s)`, no FAIL, no timeout. The complete list is in DRIVER-NOTES.md.
  - Times, from the full run: run-stops 299 s (limit 420) · run-wire 72 s · run-wire-record 57 s · commit-record 21 s · commit-record-paths 38 s, each 120 s or less. The wave's own scoped check gave 66 s, 47 s, 20 s and 36 s, all PASS.
  - f3 commit 09eafaf0 holds exactly its allow paths (four tests, REVIEW.md, f3-report.md).
  - REVIEW.md:18-22 each read `- **must** fixed (f3) ...`. verify's must check (committed verify-batch.sh:103-114 logic): "OK musts: no open must finding".
  - MISS: the f3 wave review does not confirm must :18 (run-wire-test.sh:143). `head -n 1 ... | grep -qF -- "$batch/STOP.md"` still passes without the removal, because save_stop (run-steps.sh:194-199) also records `$batch/STOP.md`. The review's suggested fix is an exact compare (the removal's save passes STOP.md alone, run-steps.sh:211). Musts :19-22: "read as correct against the code and the diff; their old-code failure is not verified".
- Parked per Q42 ("an unconfirmed must stays open and parks rec1"). verify's mechanical check is green only because of the mark on :18. No report brief, no report wave, no batch-close, no commit-record.

## Stage 6 (Q42 A): f3 committed; stopped before the restart (no pause possible after f3)
tip: e56d00bd (rec1: fix brief 3) | waves.txt last line `f3` | 64 frozen hashes equal | runner not restarted | tools.frozen/ in place
- Z1: REPORT.md now has three owner lines (wave1, f1, wave4).
- Z2: no commit-record.sh change is needed for must :21. :64 refuses a named file alone with "commit-record: give at least one path under docs/briefs/m17/<batch>/", so the allow is not widened and there is no owner line for it.
- Z3/Z4: f3.md is committed (e56d00bd). allow: the four tests (with a dirty: line), REVIEW.md and f3-report.md. No allow path matches churn; brief-check ok.
- Why I stopped before Z6, the restart:
  - The frozen runner pauses only "after every wave but the last" (tools.frozen/run-wave.sh:231-238, :234 `[ "$1" -lt "${#WAVES[@]}" ]`).
  - With f3 alone in the last wave, the runner would not pause after it. It would go straight on to the run's review and RESULT: DONE, before Z7's mark check and verify's must check.
  - The owner said "if f3 is not in the paused wave, stop and ask me".
- Also open for Z8: the REPORT job is a runner job with its own committed brief (driver-kit.md:151). Stage 6 allows only Z4's commit, so a REPORT brief cannot be committed.

## Stage 5, part 2 (Q41 A): all jobs committed; run STOPPED on a review's refused read; rec1 PARKED
tip: 606b1136 | range: f0fc47ac..606b1136 | RESULT: STOPPED: owner decision: refused commands: wave4: git check-ignore -v -- pubspec.lock analysis_options.yaml .gitignore | no git write by me this part | tools.frozen/ in place (not the final hand-back) | no runner alive
- f1 f2 wave (since 1796326811): f1 resumed and f2 ran (19 turns, 7 min). Scope "every script", no limit override. Full selftest: `RESULT: ok: 70 script(s) passed (585s)`, no FAIL (tools.log %TEMP%/thumbparty-check-20261203-134852).
  - f1 tests: process3-fix1 32 s · run-base 34 s · run-gate 50 s · run-limits-wire 39 s · run-stops 282 s (limit 420).
  - f2 scripts: run-wave-refusals 54 s · refusals2 55 s · refusals3 79 s · refusals4 53 s · run-wave 59 s · run-worker-switch 46 s (each 120 s or less).
  - Also: run-wire-record 45 s · commit-record 19 s · commit-record-paths 34 s. All 70 scripts with their times are in DRIVER-NOTES.md.
- Commits:
  - f1 b8b4afdd: exactly the five tests plus f1-report.md; run-base-test.sh blob 3ff57c9f (matches U4).
  - f2 bfe47d2e: exactly run-wave-lib.sh, run-worker-switch-test.sh and f2-report.md.
- Wave-3 review: 0 must; verdicts in REVIEW-VERDICTS.md. The 64-hash re-check of tools.frozen/ against 07bee01e: all equal.
- c3-c5 wave (since 1796328069):
  - f1 was rechecked as hand-fixed (fe50aaed); c3, c4 and c5 resumed.
  - The tools check was CACHED (the same tree passed the full run at 13:58).
  - Committed c3 43515006 · c4 ec6cf3db · c5 101ba5a9. Runner finding: c4's report has no Summary block in its first 40 lines.
  - Wave-4 review f8fd88a9: 2 must, 5 should, 3 could. Its worker's `git check-ignore -v ...` was refused, which left the REFUSALS row `| wave4 | review | 1 | 0 | 1 |`.
  - Run review 68acff07 (REVIEW.md): 5 must, 7 should, 8 could.
    - Its top musts: run-wire-test.sh:141 · run-wire-record-test.sh:53/:63 (pass on the old runner) · commit-record-test.sh:78 · commit-record-paths-test.sh:139/:147 · run-jobs.sh:185-187 (save_extras ignores a failed add or commit).
    - Its owner questions: records are not pushed even with RUN_PUSH=1; save_extras's route; save_extras's error policy.
- Why parked: the runner stopped on a refused read in a review, as at wave 1 (Q33). That STOP row needs an `owner:` line in REPORT.md or REVIEW.md before verify-batch.sh passes. The run review also has 5 musts that would need fix jobs (new briefs, new commits). Per the stage rules, any other unplanned stop parks rec1, so there was no restart, no REPORT job and no batch-close.
- Failing scripts in the last check: none (cached pass; the 13:58 full run had 70/70 PASS).

## Stage 5, part 1 (Q41 A): f2 brief committed; no restart
tip: 1daa7329 (rec1: fix brief 2, f2.md only) | waves.txt not edited | runner not restarted | tools.frozen/ in place
- Last check's complete failing list (tools.log, not "+N more"), with failed cases per script:
  - run-wave-refusals-test.sh: 2
  - run-wave-refusals2-test.sh: 3
  - run-wave-refusals3-test.sh: 2
  - run-wave-refusals4-test.sh: 4
  - run-wave-test.sh: 4
  - run-worker-switch-test.sh: 5
  - total: 20 failed cases
- X2: refusals 1 and 2 fail alone the same way (41 s each; 2/4 and 3/3 cases fail on `record commit refused ... tools/commit-record.sh`).
- The cause: both do source run-wave-lib.sh (:24 in each; refusals3 :23, refusals4 :24, run-wave :30). That lib's stubs() (:86-104) writes no commit-record.sh. run-worker-switch-test.sh writes its own stubs (:72-98) and has none either.
- f2 allow: tools/tests/run-wave-lib.sh · tools/tests/run-worker-switch-test.sh · docs/briefs/m17/rec1/f2-report.md. Its worker runs only the six scripts, 120 s each at most.

## Stage 4, W4 restart: rec1 PARKED (W7)
tip: cc0d70d4 (runner commits 0659300d, cc0d70d4 only) | range: f0fc47ac..cc0d70d4 | RESULT: STOPPED: checks failed twice on the combined tree after f1 | no git write by me | f1 not committed | tools.frozen/ in place | no runner alive
- W1-W3 done. The 64 frozen hashes match, the tree is unchanged since the stage-4 stop, and live check.sh is unchanged.
- The restart resumed f1 (`resume f1 (applied by hand, not committed yet)`). The combined check failed twice.
- Flip, after (the runner's full check: the five f1 tests all pass):
  | Test | Before (driver, 120 s cap) | After (runner check) |
  |---|---|---|
  | process3-fix1-test.sh | FAIL 2/4, 27 s | PASS, 34 s |
  | run-base-test.sh | FAIL 4/4, 28 s | PASS, 33 s |
  | run-gate-test.sh | FAIL 4/8, 46 s | PASS, 51 s |
  | run-limits-wire-test.sh | FAIL 4/4, 30 s | PASS, 38 s |
  | run-stops-test.sh | not shown (accepted, Q37) | PASS, 280 s (420 s limit) |
  Also: run-wire-record PASS 47 s · run-wire PASS 67 s · commit-record PASS 19 s · commit-record-paths PASS 35 s.
- New failures, same missing-stub cause:
  - Six scripts: run-wave-refusals, -refusals2, -refusals3, -refusals4, run-wave, run-worker-switch.
  - Reproduced run-wave-test.sh alone (37 s, 120 s cap): every case ends `record commit refused (see run-commit.log): tools/commit-record.sh`.
  - The stub is missing in two more fixture builders: tools/tests/run-wave-lib.sh:95 (sourced by run-wave and run-wave-refusals 1-4) and tools/tests/run-worker-switch-test.sh:80.
  - Neither file was in c3's or f1's allow. The 11:02 STOP.md named only five failing scripts. Class: brief.
- U7 not reached: f1 isn't committed, so its six-path and run-base-hash checks are open. f1's result stays applied and uncommitted in the tree, with c3-c5's output.
- Parked per W7, with no repair and no exception proposed. Facts for main's consolidated proposal: the stub-less fixture builders left are run-wave-lib.sh and run-worker-switch-test.sh. A grep of tools/tests for files that write a commit-job.sh stub but no commit-record.sh found exactly these two, plus run-wire-test.sh, which uses run-wire-lib's stub.

## Stage 4 amended again (Q40 A)
- DRIVER FAULT: rec1's driver inserted a line mid-file in HANDBACK.md (line 126, 12:22), against rec1-resume-brief.md:156 (owner, Q40).
- Old V1/V2 are now H1/H2; H1 is settled by Q40.

## Changed record lines
(From Q40 on, any removed or changed earlier line in DRIVER-NOTES, HANDBACK, REPORT, REFUSALS or run.log is listed here.)
- HANDBACK.md FINAL section, Q48: the uncommitted list gained the line `docs/briefs/m17/rec1/REPORT.md (Q48 owner: line appended at :61, after r1's commit)`, and the commit-record.sh command line changed from `... docs/briefs/m17/rec1/run.log docs/briefs/m17/STATUS.md docs/code-health.md` to `... docs/briefs/m17/rec1/run.log docs/briefs/m17/rec1/REPORT.md docs/briefs/m17/STATUS.md docs/code-health.md`.
- HANDBACK.md heading, Q40 rename: old `## Stage 4 amended (Q39 A): STOPPED at V1; no restart` → new `## Stage 4 amended (Q39 A): STOPPED at H1 (was V1); no restart`.

## Stage 4 amended (Q39 A): STOPPED at H1 (was V1); no restart
tip: a8284fe5 (unchanged) | no git write | runner not restarted | tools.frozen/ in place | f1's result applied, uncommitted (as at U5)
- V1 found that f1's kept HANDBACK.md (CR stripped, 9869 bytes) is not a suffix of the main copy (CR stripped, 15801 bytes). Both `tail -c 9869 | cmp` and md5sum give DIFFER.
- `diff` shows the main copy is the kept copy plus two pure insertions; no line was changed or removed:
  - `2a3,41`: new sections are inserted after the title line, so the title stays above them;
  - `78a118`: one line added at 12:22 in the uncommitted-records list.
- Details are in DRIVER-NOTES.md. This section, too, is inserted after the title, as before.

## Stage 4 (Q38 A): STOPPED at U5, after the apply; no restart
tip: a8284fe5 (unchanged) | no git write | runner not restarted | tools.frozen/ in place | kept worktree untouched
- U2 passed. tools.frozen/churn.sh:81 is the only revert in the runner path. It skips any path in the wave-start snapshot (:77), and that snapshot is taken at run-jobs.sh:300, before every unchurn of the wave (:336, run-steps.sh:124/137/142/147). R, dirty before the restart, is in it, so it can't be reverted before :347. The live scripts have no revert. The owner's :91/:332 are not unchurn lines in the frozen copy.
- U3 done, once: apply-job applied exactly the dry run's 5 files, with the same SKIPPED lines. It wrote a `HAND-FIX f1:` line to run.log.
- U4 done, once: R copied from the kept worktree; git hash-object 3ff57c9f... is equal on both sides.
- U5 FAIL: of the 20 skipped files, 15 match and 5 differ: DRIVER-NOTES, HANDBACK, REPORT (driver writes after f1's 12:06 snapshot), REFUSALS and run.log (runner writes). The kept copies are also CRLF. With CR stripped, the kept copy is an exact prefix of the main copy for 4 of them; HANDBACK differs because new sections go at its top. None is a job file. The table is in DRIVER-NOTES.md.
- State now: f1's whole result (5 applied files + R) is in the tree, uncommitted. The next start would resume f1 (frozen run-jobs.sh:311) and commit it at :347 if the check passes.
- To decide: whether the 5 later-written record files are an accepted difference, so the run can go on to U6.

## Stage 3 (Q37 A): STOPPED at T3, the dry run; no apply, no restart
tip: a8284fe5 (unchanged) | no git write | apply-job.sh not run for real | runner not restarted | tools.frozen/ in place
- T1 done (owner's words in DRIVER-NOTES.md). T2 done: verify-batch.sh reads `^owner:` lines from REVIEW.md and REPORT.md (:136), and a killed row needs one naming the job (:157-159, :168). The f1 line is appended to REPORT.md.
- T3 dry run (full output in DRIVER-NOTES.md):
  - Without --tree it refused: flash-f1.log has no "the worktree is kept:" line.
  - With `--tree E:/AI/game-controller-m17-jobs/flash-20261203-120625-563525 --dry` it would apply 5 files: f1-report.md, process3-fix1, run-gate, run-limits-wire and run-stops tests.
  - It also printed 20 `SKIPPED outside allow:` lines: the kept tree's copies of records and of c3-c5's output.
  - And `SKIPPED churn: tools/tests/run-base-test.sh`.
- The stop: the list misses run-base-test.sh, and there are SKIPPED lines. The owner's "must equal ... exactly" makes both a stop.
- Cause of the missing file: tools/churn.sh:30 CHURN_REGEX holds `([^/]+/)*run-base[^/]*`, meant for run-base output, and it also matches tools/tests/run-base-test.sh. Any route that filters churn (apply-job, and the runner's own unchurn and result-4 handling) would drop f1's change to that test. A plain runner re-run of f1 likely meets the same filter: unconfirmed, not tested.
- The 20 outside-allow lines come from the kept tree also holding the uncommitted state the job started from; none would be copied.

## Stage 2 amended (Q36 A): f1 wave STOPPED, handed back before c3-c5
tip: a8284fe5 (runner commits only: 3170d224 removal of the last stop's STOP.md, then a8284fe5 log and STOP.md at the stop) | range: f0fc47ac..a8284fe5 | RESULT: STOPPED | no git write by me | tools.frozen/ left in place (not an end-of-batch hand-back)
- Restart at 12:04:53 (`start at 5fa734dd`), the PRE-RESTART.md:8 command unchanged, since 1796321086; c1 and c2 skipped as done; `start f1` 12:06:24.
- 12:21:51 `job f1 hung: no file of its worktree or log changed for 10 min (RUN_JOB_IDLE_MIN) (parked, siblings continue)`; REFUSALS.md row `| f1 | killed | UNKNOWN | UNKNOWN | UNKNOWN |`; RESULT `STOPPED: jobs that failed or passed their limit (parked, not committed): f1`.
- What f1 did (its kept worktree /e/AI/game-controller-m17-jobs/flash-20261203-120625-563525, read only, nothing copied): it wrote the stub into all five tests (12:11:09-12:11:14). Then it ran them and stopped itself, as its brief says (f1.md:9), because run-stops-test.sh took about 240 s against the brief's 120 s. Its report (f1-report.md in that worktree, mtime 12:21:51, the minute of the kill) says "STOPPED on the time cap". The idle guard killed the worker while it was between its last file change and the end.
- Class: brief/gate. f1.md:9's 120 s line predates the Q36 ruling (run-stops has 420 s committed); the brief text was written in stage 1, before the ruling. Not repaired: the kept worktree and its patch are untouched and nothing is applied.
- To decide (main and owner): how f1 goes on. For example a brief change to the Q36 limits (run-stops 420 s) and a re-run, or applying the kept result through the runner's route. The second check (64 frozen hashes, S5) was not reached.

## Flip (Q32 condition 4)
| Test | Before (driver, step 3, tree with c3, `timeout 120`) | After (f1 worker's own runs in its job worktree; runner did NOT verify) |
|---|---|---|
| process3-fix1-test.sh | FAIL 2/4, 27 s, `record commit refused ... tools/commit-record.sh` | `RESULT: ok: 4 case(s) passed`; total not measured (cases about 12 + 6 + 5 s) |
| run-base-test.sh | FAIL 4/4, 28 s, same line | `ok: 4 case(s) passed`; total not measured |
| run-gate-test.sh | FAIL 4/8, 46 s, same line | `ok: 8 case(s) passed`; total not measured |
| run-limits-wire-test.sh | FAIL 4/4, 30 s, same line | `ok: 4 case(s) passed`; total not measured |
| run-stops-test.sh | TIMEOUT at 120 s (6 FAILs before it, same line) | `ok: 28 case(s) passed`, about 240 s (within the committed 420 s; over f1.md's 120 s) |
run-wire-record-test.sh: not run in this wave (no combined check happened). The flip is shown only by the worker's report; the runner's combined check never ran on f1's change ("never trust the worker's report").

## Stage 2 (Q35 B): handed back at S1, before any restart
tip: 5fa734dd (unchanged) | no git write | waves.txt unchanged | runner not restarted | tools.frozen/ left in place (owner: it stays)
- S1 fails condition (1): c3's tools/selftest.sh picks up all five tests (:119 `for f in "$dir"/*-test.sh`), default limit 120 s (:79), but run-stops-test.sh gets 420 s from the per-script default at :87 (`SELFTEST_TIMEOUTS:-...run-stops-test.sh=420...`). That limit was already at 07bee01e (identical line); c3 changed only :31. So run-stops can run past 120 s in the runner's check. Not edited, nothing set.
- Condition (3) count: tools.frozen/ has 64 files (07bee01e's tools/*.sh, the g2f method); 07bee01e has 77 top-level files under tools/ (13 not .sh). Neither is 81: the owner's number needs settling before S5.
- Flip (Q32 condition 4): no "after" yet. Before (step 3, 120 s cap each): process3-fix1 FAIL 2/4 27 s · run-base FAIL 4/4 28 s · run-gate FAIL 4/8 46 s · run-limits-wire FAIL 4/4 30 s · run-stops TIMEOUT 120 s.

## Resume stage 1, second pass (after Q34 A): done up to PRE-RESTART.md; runner NOT restarted
tip: 5fa734dd (rec1: fix brief: f1.md plus mode change 100644 => 100755 on tools/commit-record.sh; staged summary checked before, `git ls-tree` 100755 and an empty index after; outputs in DRIVER-NOTES.md) | git writes this pass: step 6 b, c, e only | no refusal
- f1.md: allow is the five tests plus f1-report.md (brief-check alone: ok). Not in waves.txt yet.
- Frozen runner rebuilt from 07bee01e with `git show` (tools.frozen/, 64 scripts; run-jobs.sh identical to 07bee01e, 380 lines). Kept on purpose for the restart (resume brief step 7); not started; hidden by the scratchpad exclude file.
- PRE-RESTART.md: docs/briefs/m17/rec1/PRE-RESTART.md (resume, not re-run; proposed waves `c1 / c2 / f1 / c3 c4 c5`; nothing to clear by hand; run-stops 120 s risk; the restart command).

## Resume stage 1 (11:30): STOPPED at step 4, before f1
tip: 07bee01e (unchanged) | no git write made | runner not restarted | no frozen copy built | PRE-RESTART.md not written
- Done: owner's Q32/Q33 words copied into DRIVER-NOTES.md; the Q33 `owner:` line is in REPORT.md (new file); the breach is recorded (flash-wave1-review.log:16); the 100644 finding is re-derived with `git ls-files -s` (100644 e920b54a) in REVIEW-VERDICTS.md.
- Condition 4 reproduced (tree as it stands, `timeout 120` each): process3-fix1 FAIL 2/4 (27 s) · run-base FAIL 4/4 (28 s) · run-gate FAIL 4/8 (46 s) · run-limits-wire FAIL 4/4 (30 s) · run-stops TIMEOUT at 120 s (6 FAILs before the cap). Every failing case ends `record commit refused (see run-commit.log): tools/commit-record.sh`: the missing stub.
- Condition 2 blocks f1: the job route cannot set +x. core.filemode=false; a job reaches the tree as `git diff --binary` + `git apply` of trees built by `git read-tree HEAD` + `git add -A` into a scratch index (tools/flash.sh:479-488, :609-610), so every mode stays 100644; workers may not chmod (flash.sh:272); commit-job.sh:179 is plain `git add -A`. Only a `git update-index --chmod=+x` (or `git add --chmod=+x`) write can set it, and this session may not make it. Per the brief, f1 was not written around it.
- Owner decision needed: who sets the mode, and how (for example an owner git write, or a runner or commit-job change in a later batch), before f1 is written. Also open: run-stops-test.sh's time on a green tree (262 s in the failing combined run).

## First hand-back (11:05)

tip: 07bee01e | range: f0fc47ac..07bee01e | RESULT: STOPPED | report: none (stopped before DONE; no REPORT.md job ran) | owner questions: 2
- Q-a (main and Fable first, kit 7: a stop caused by a wrong brief): c3's allow: missed five runner-fixture tests, so the combined check failed twice. Fix route needs a brief change and a commit, which rec1 may not make (Q30: one brief commit). Main and Fable to agree the route (see "Stop").
- Q-b: REFUSALS.md has a STOP row for the wave-1 review (a refused read: `git ls-tree 2035f88e tools/commit-record.sh tools/tests/commit-record-test.sh`). verify-batch.sh fails a STOP row without an `owner:` line, so V1 would fail on more than `tree` (Q31's exception). The owner's `owner:` line is needed (read policy says a read is never a stop; the runner's guard still marks it).

## Stop
- Run log: `STOPPED: checks failed twice on the combined tree after c4 c5 c3` (11:02). c3, c4, c5 all finished result 0 (c3 47 turns over its cap of 35, accepted by the runner's own checks); the combined tools check then failed in five scripts, every failing case ending `RESULT: STOPPED: record commit refused (see run-commit.log): tools/commit-record.sh`.
- Cause (class: brief, L2): c3's new save() has no fallback (as the spec asks), but these tests build their own runner fixture (a commit-job.sh stub, a copy of run-jobs.sh) with no tools/commit-record.sh stub: tools/tests/process3-fix1-test.sh:91,108 · run-base-test.sh:86,102 · run-gate-test.sh:81,99 · run-limits-wire-test.sh:69,85 · run-stops-test.sh:74,81. c3 added the stub only to run-wire-lib.sh:136. The brief's allow: did not name these files.
- Likely fix (for main and Fable): a c3 re-run (or a fix job) whose allow: adds those five tests, each fixture getting the same stub as run-wire-lib.sh:136-140 (or sourcing one shared stub builder). That brief needs a commit: not allowed to this session.
- run-stops-test.sh took 262 s in the failing run (over the 120 s per-script limit); its time on a green tree is not known.
- Wave-3 job output is still in the working tree, uncommitted, left by the runner (not records; never cleared by hand): M docs/driver-kit.md · M tools/run-jobs.sh · M tools/selftest.sh · M tools/tests/run-wire-lib.sh · M tools/tests/run-wire-test.sh · ?? tools/tests/run-wire-record-test.sh · ?? docs/briefs/m17/rec1/c3-report.md · ?? docs/briefs/m17/rec1/c4-report.md · ?? docs/briefs/m17/rec1/c5-report.md · ?? docs/briefs/m17/rec1/running-thumb-batch-SKILL-draft.md.

## Facts the spec asks for (from the files)
- tools/commit-record.sh index mode (`git ls-files -s`): `100644 d8758fbb... 0 tools/commit-record.sh` at c1 (a fact, not a gate; spec point 5). The c1 test chmods its copy (+x), a no-op on this Windows checkout.
- After c3 (uncommitted tree): `save()` at tools/run-jobs.sh:170, `save_extras()` at :181, the commit-job call (old :347) at :343; run-jobs.sh is 376 lines.
- Wire-test seconds (c3 report): run-wire-test.sh 12/12 PASS, 58 s; new run-wire-record-test.sh 7/7 PASS, 42 s (c3 put the new cases in their own file).

## Commits in range
- 424e772c rec1: job briefs (the driver's one Q30 commit, two calls)
- 2035f88e c1 (13 turns, 3 min, ladder 1) · 79923d7d c2 (21 turns, 5 min, ladder 1): both job commits by the runner (commit-job.sh, no push)
- runner record commits: 746a1aee, f736d0aa, 15d54442, 2408bfb4, b8b76dd4, 8774ff51, d1100b9d, 07bee01e
- Nothing pushed (NO_PUSH=1 on every start); no tag, no build, no thumb-verify.

## Reviews
- Wave 1: 6 findings, wave 2: 7; verdicts in docs/briefs/m17/rec1/REVIEW-VERDICTS.md. No fix job (none can be committed in rec1); test and header gaps went to docs/code-health.md ("rec1 review leftovers"). The run review did not run.

## Refusals (docs/briefs/m17/rec1/REFUSALS.md)
| job | kind | total | counted | stop |
|---|---|---|---|---|
| preflight | preflight | UNKNOWN | UNKNOWN | UNKNOWN |
| c1 | job | 0 | 0 | 0 |
| wave1 | review | 1 | 0 | 1 |
| preflight | preflight | UNKNOWN | UNKNOWN | UNKNOWN |
| c2 | job | 0 | 0 | 0 |
| wave2 | review | 0 | 0 | 0 |
| preflight | preflight | UNKNOWN | UNKNOWN | UNKNOWN |
| c4 | job | 0 | 0 | 0 |
| c5 | job | 0 | 0 | 0 |
| c3 | job | 0 | 0 | 0 |

wave1 | `git ls-tree 2035f88e tools/commit-record.sh ...` | reading the committed mode of the new script | read-only git command not on the worker allow list | add `git ls-tree` to the review worker's allowed reads, or tell reviewers to use `git show --summary` (it did, without retrying).
Restarts: the start after the wave-1 pause stopped once on that row (`noted after the last stop was written`, kit section 4); the driver restarted once more per the read policy. The driver itself had no refusal.

## Runner and cleanup
- Starts: 4, all `WORKER=claude NO_PUSH=1 RUN_PAUSE_AFTER_WAVE=1 MAX_JOBS=3 nohup bash tools.frozen/run-jobs.sh docs/briefs/m17/rec1` with the exclude export.
- No runner process alive (checked). tools.frozen removed (`test ! -e tools.frozen` true). A `tail -F .../kit1/run.log` process from before this session is not mine; left alone.
- Calls: driver about 45; waiters 3, 4 and 12 wait-run.sh calls; one thumb-haiku context pack (4 calls).

## Uncommitted records (for tools/commit-record.sh later, after the trial)
- docs/briefs/m17/rec1/DRIVER-NOTES.md
- docs/briefs/m17/rec1/HANDBACK.md
- docs/briefs/m17/rec1/RELEASE-NOTES.md
- docs/briefs/m17/rec1/REVIEW-VERDICTS.md
- docs/briefs/m17/rec1/waves.txt
- docs/briefs/m17/rec1/REPORT.md (new in stage 1: the Q33 owner: line only)
- docs/briefs/m17/rec1/PRE-RESTART.md
- (waves.txt now has the `f1` line, stage 2 S2; docs/code-health.md also has the Q36 run-stops 420 s item)
- docs/code-health.md
Not yet written because the batch stopped: REPORT.md, the batch-close edits (run.log full-check line, STATUS.md line, STOP.md removal), the docs/briefs/m17/STATUS.md "Resume here" line, flash-lessons Proposed lines. The run's own run.log and STOP.md are committed by the runner (07bee01e).

Command main runs last (one call, files only), once the batch is finished and the trial has passed; extend it with the records still to come:
```
tools/commit-record.sh docs/briefs/m17/rec1/DRIVER-NOTES.md docs/briefs/m17/rec1/HANDBACK.md docs/briefs/m17/rec1/RELEASE-NOTES.md docs/briefs/m17/rec1/REVIEW-VERDICTS.md docs/briefs/m17/rec1/waves.txt docs/briefs/m17/rec1/REPORT.md docs/briefs/m17/rec1/PRE-RESTART.md docs/code-health.md
```

no background command of mine is still running
