# kit1 review verdicts

## Wave 2 (k5)
- brief-check-test.sh:149-152 case 12 passes on the old code - invalid - negative control of the pair; dirty-missing (case 11) is the red case and fails on the old code, and the spec's red-first pair is exactly this (fixture dirty-named: no line). No fix job.
- brief-check-imports.sh:54-70 dirty_check is a second rule in the imports file - minor - the spec allowed the same file while it stays under 80 lines (70 lines); code-health.
- brief-check-imports.sh:1-2 header sentence breaks mid-clause - minor - code-health.
- brief-check-imports.sh:5-6 header list omits warn, jobs, job_wave - minor - code-health.
- brief-check-imports.sh:62,67 flag name hit - minor - code-health.
- k5-report.md:63 "Nothing is staged or committed" is stale - invalid - worker report, a record of what the worker saw.
- k5-report.md:29 line count 69 vs 70 - invalid - worker report.
- Decision: folder allow vs file inside it is not flagged (exact match, as briefed) - noted, owner call, not fixed in kit1.

## Wave 3 and the run review (REVIEW.md; wave 1 and 3 findings together)
- thumb-batch-draft.md:15-52 still holds the protocol - must - fix job f2.
- check.sh:104 count misses systestWidgets( (prints 2, folder holds 30) - must - fix job f1 (decision: count systestWidgets, testWidgets and test calls; flagged to main). check-summary-test.sh:98 same-pattern test and driver-kit.md:62 clause - should - f1.
- test-imports-missing/test/a_test.dart has no test( call (mine.sh red) - must - fix job f3 (adds a test( line to both fixture test files; no mine.sh change, no rename; flagged to main).
- brief-check-imports.sh:41 package: branch untested - must - f3. read_of note/range forms untested - should - f3.
- sync-agents.sh:64 failed skill cp is silent - should - deferred, code-health (needs its own test; sync-agents is not run in kit1).
- ke-report.md:1 no part A self-check; k4-report.md:30 HIT count; run.log:155-157 "applied by hand" wording - invalid or minor - worker reports and runner wording; the resume lines are the runner's own text for a job whose files were applied and whose check was re-run (no hand edit was made by the driver).
- brief-check-imports.sh:47 read: folder form; :38 double quotes; :35 test folders; brief-check-workers.sh:6 line width, :9 header, :48 constant; brief-check.sh header and 318 lines; tests header; check.sh:276 path var, Logs text repeated; sync-agents-test.sh cases; proc-mask.sh:8 backslash; ka-report line number; run-jobs.sh:285 stale comment - should or could - code-health.
- Open questions 4-13 of REVIEW.md - minor or owner calls; reported in REPORT.md. Open question 2 (worker-cmd rule FAILs real older briefs) - owner call, rule kept as the spec says.

## Wave 4 (f1, f2, f3; wave4-review-report.md)
- Five fixture test( calls missing (must x5) - closed by decision, not by edit: the owner chose Q16/Q18 "mine.sh skips tools/tests/fixtures" over adding test( calls, so the fixtures stay text; fixed in f4 (cd4b8929). No fixture change.
- brief-check-test.sh cases 13-15 pass on the old code (must) - accepted as regression guards, not red-first tests: f3 changed no code, it only covered branches that already worked; the driver's tests-first proof (run.log, 00:28) shows the read-forms fixture fails on the old code. No fix job; code-health.
- f3-report.md:19-22 mine.sh account does not match disk (should) - superseded by f4-report.md (the real mine.sh behavior is tested in mine-test.sh).
- check.sh:276 plays= over 120 columns, check-summary-test.sh:91, brief-check-test.sh:157 (should) - code-health.
- f2-report.md:10 says 14 lines, file has 13 (could) - invalid: a worker report, a record.
- f2 decisions (inline-read allowance, skill install step, owner rationale and kit tags dropped from the draft) - owner calls; the skill is still a draft under docs/briefs/m17/kit1 and no .claude/skills file exists; reported in REPORT.md.
- f1 check-summary-test.sh hard-codes real=30 - accepted; the literal moves with the systest folder (Q17: count is 30 or more).

## Wave 5 (f4; wave5-review-report.md)
- mine.sh:206-207 fixture .dart path still adds package "" so dart analyze may run on the root (should) - deferred, code-health (needs its own test; the owner's decision named the test step only).
- f4-report.md:1 no part A lines, no Summary block (should) - minor, worker report; the runner logged it. code-health.
- f4-report.md:17,41 real-repo run printed 0 files, Status row says done (should) - noted: the self-test (mine-test.sh) is the proof; real-repo run open. REPORT.md.
- mine.sh:235,241 literal repeated (could) - code-health.
- Decision to confirm: root package prints NO TESTS . for root-only changes - accepted, owner call, not changed.
- No must in wave 5; no fix round 3.

## Wave 6 (f5; wave6-review-report.md)
- run-jobs.sh:145-146 raw-line fallback when log-mask.sh is absent (must) - accepted as built: the fixture suites copy run-jobs.sh into a temp repo without log-mask.sh, and the first run stopped on it; fixed by an exact in-place hand edit (HAND-FIX f5 in run.log, main and Fable agreed). A missing filter now logs unmasked; code-health.
- verify-batch-test.sh:219 six-cell stop case passes on the old code (must) - deferred by the driver; main and Fable agreed Dec 3; code-health.
- verify-batch.sh:145 other cell counts skipped silently (should) - deferred, code-health.
- log-mask.sh:11 drive rule masks any one-letter token with a colon (should) - deferred, code-health.
- run-stop.sh:183 pipe status, run-jobs.sh:146 and log-mask-test.sh:61 line width, f5-report.md no Summary (could) - code-health or minor.
- Decisions: console also shows masked lines; the six-cell row may have no current writer; both noted for the owner.
