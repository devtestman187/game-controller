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
