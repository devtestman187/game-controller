# tools6 report (stage A waves 1-3, stage B waves 4-7; main, Dec 2)

## Result
DONE: 19 jobs committed through the runner, 2 hand commits by main (worker prompt and allow list), no job committed by hand. Stage A run review: REVIEW-stageA.md (must 2, fixed in stage B: fx3, k10a). Stage B run review: REVIEW.md (must 0, should 14, could 17; verdicts below). Range a40431c4..tip.

## Jobs
- Stage A: k3 03635a37 (tools/fmt.sh), k2 24f5b227 (run-wire WORKER, Haiku turns 35), k4 f82926cc (guard fails closed), k6 701782d9 (STOP.md TIMEOUT lines), k1 4c53019f (killed-job row), k5 353f676a (last row per job, superseded STOP), k9 75d442bd (turn cap), k7 95b2706a (checker: -O, --op, --outp), f1 0bccba08 (verify-batch kind column).
- Stage B: k10a ddb205bc (checker cases, `--ou*` STOP), k10b 76fa993c (run-refusals tests), k11 f7318fd9 (orphaned test processes of job folders), k12 b00e8b65 (tools tests by touched file), k13 d49cc198 (no pause after a clean review), fx1 36d9e9a6 (brief-check turns), k14a 58e49080 (refused Read/Glob/Grep COUNTED), fx2 0d98c2a9 (verify-batch handcommit with MISSING), fx3 58eff061 (run-stop header, cut case, turn-cap guards), k14b 517f09c2 (read-only Bash outside the tree COUNTED).
- Hand commits (main): 4f8ec286 workers format with tools/fmt.sh (prompt test 27/27, mutation red, live Haiku probe); fe3fd63c the worker prompt names its folder, review templates name the allowed read tools, driver kit read policy (prompt test 29/29, mutation red, tools suite 61/61).

## Check
Serial full check `tools/check.sh --no-cache -j 1` at 60cb2071 (main, Dec 2): "All checks passed (971s, 0 cached)", every suite PASS, tools 513 s (tools log: "RESULT: ok: 63 script(s) passed", no SELFTEST_ONLY in that shell) (the scoping folder/fullcheck-tools6-j1.txt).

## Refusals
Stage A: 12 refusals, all in three review logs (wave2 3, wave2-try2 2, run-review 7); every coding job 0. Causes and instruction fixes: REFUSAL-LESSONS.md. Stage B (after fe3fd63c): every job and review log 0, except k13 1 COUNTED (a `;` chain with plain grep). fx3 ran as resumed sessions twice (runner WARN): both logs show empty permission_denials; a resumed log covers its last resume only, so fx3's first part is not proven refusal-free.

## Owner answers
owner: wave2: 2 STOP refusal(s), reads of a misspelled path outside the tree; accepted and the review re-run: "C. Show me the log lines as well." (Dec 1, after Fable)
owner: run-review: 7 STOP refusal(s): 6 are Grep reads of a misspelled path outside the tree, covered by "Yes, A refused read should be recorded but shouldn't stop a job or need sign off." (Dec 1 late); 1 is the refused redirect `git diff 3ffdf955..14e57182 -- tools/tests/ > "$TEMP/tdiff.txt"` (never ran): "Yes" (Dec 1 late)
owner: 4f8ec286 (fmt.sh switch in tools/flash.sh): hand commit by main as planned in tools6-spec.md after "All your picks" (Dec 1; tools6 Q2 the fmt.sh wrapper; guards1 close 1A: dart format off the allow list after a tested tools6 job) The owner's words cover the content; committing it by hand was main's choice, made before the spec named a hand commit.
owner: fe3fd63c (worker folder line and review read rules): hand commit by main on "We should go back and try to ascertain what the worker was attempting to do and try to provide better instructions." (Dec 1 late)

## Stage B run review verdicts (main)
No fix batch: no must. Real but small, to the tools backlog (the scoping folder/tools-backlog.md): S2 run-scope narrows the tools tests even under RUN_CHECK_FULL=1 (run-scope.sh:36-37; the batch-end check.sh never narrows); S3/Q1 verify-batch handcommit prints OK when run.log says MISSING and no hand commit exists (the refusals check already fails such a batch); S10 refusals-rules.md:22 contradicts itself on a `..` climb below 0; S14 run-wave.sh is 249 of 250 lines (the next change must split it); Q3 an outside `cd` and a path in a `for` header still STOP (owner policy says reads never stop; rare); Q5 run-stops-test.sh near the 120 s limit (split, limits stay); Q6 `turns: 35 ` with a trailing space FAILs. Test gaps S5, S8, S9, S11, S12, C11-C13 and the 120-column coulds: next touch of those files. S1 (export SELFTEST_ONLY) is not a bug: check_scope resets it on every call (run-scope.sh:14-15). S4, S6, S13, Q4, Q7-Q11: keep as built (S6 and S13 were noted before: REVIEW-VERDICTS.md).

## Not done / notes
- The runner's tests-first proof covers new *_test.dart files only, so the bash tests of tools jobs are proven red by the worker's report and main's mutation controls (each of the 10 stage B code changes put back in a scratch clone of 60cb2071 turns its own test red for the right reason: k10a 4 FAIL, k10b n/a (tests and comments), k11 4, k12 1+6, k13 2, fx1 1, k14a 7, fx2 5, fx3 n/a (header, names, test cases), k14b 4+8; controls green).
- k12 ran 37 turns on its third try (cap 35; ladder 2 resume), accepted with its checks green.
- fmt.sh symlink refusal has no live test on this PC (no symlinks).
