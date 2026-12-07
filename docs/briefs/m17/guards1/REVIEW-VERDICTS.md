# guards1 wave 1 verdicts (driver, Dec 1)
- g1 refusals_parse.dart:300 -e/-f operand exempt - must - f1 (verified at file:line)
- g1 find -fls / sed w / sort -o / uniq out (review decisions) - must (fail-closed) - f1
- g1 _climbsOk lib/../x stricter than rule text - minor - kept: stricter is fail-closed, noted in report
- g3 ellipsis matches .. - should - f2
- g3 byte vs char offsets - should - f2
- g3 earlier negation exempts later term - should - f2
- g3 patch only with -option - minor - code-health (patch -p1 is the real use)
- g3 report Summary and 34 count - trivial - f2
- g3 seven PASS cases pass on old code - invalid - they are negative controls, brief asked for them
- g3 export/env upper-case only; do: number not file line - minor - report

# guards1 wave 2 verdicts (driver, Dec 1; f1 reverted by 8925326b, its scope redone as f3)
- `grep -ex /etc/passwd`, `grep -f/etc/x` COUNTED (refusals_parse.dart:303) - must - fixed by f3 (fail-closed option list; verified: both STOP at d563a1d8)
- `sed --expression='1w /etc/x'`, `sed -es/a/b/w/etc/x` COUNTED - must - fixed by f3 (verified STOP)
- dots-ellipsis passes on old code claim wrong - invalid - I ran the old rule (ca5d9545) in a scratch copy: `dots-ellipsis`, `parent-path`, `non-ascii-no-read`, `non-ascii-read` all PASS on the old code in this shell, as f2-report says; only `sentence-break` is red-first (and the three real-brief cases FAIL only because the scratch copy lacks the briefs). The reviewer's by-reading claim was wrong.
- g3-report 34 vs 39 - trivial - fixed by hand (lines 15, 47, 64, 89)
- refusals-rules.md rule 4 and 6 stale - should - fixed by hand (rules 3-9 updated before f3)
- f1-report line counts 308/108 - could - moot (f1 reverted)
- byte slice in FAIL text, substring folder match - could - docs/code-health.md
- f2 decisions (cityS1/s1phone and hud4c/r now HIT; LC_ALL=C unproven in UTF-8 shell) - minor - code-health

# guards1 wave 3 verdicts (f3 d563a1d8; each verified by running the probe on the tip)
- xargs inner command: `xargs sed 'w /tmp/x' lib/a.dart` COUNTED (refusals.dart:260-264) - must - f4 (verified COUNTED)
- `sed -f lib/x.sed lib/a.dart` COUNTED, script file never read (refusals_files.dart:22-45) - must - f4 (verified; fix: STOP for sed -f)
- `awk 'BEGIN{system ("touch x")}'` COUNTED (refusals_options.dart:80) - must - f4 (verified)
- `cat $'/etc/passwd'`, `cat $"/etc/passwd"` COUNTED (refusals_parse.dart:157, refusals_files.dart:369) - must - f4 (verified)
- no test for the `grep -E x /etc/passwd` fix; no tests for sed s///w, s///e, sed e command, grep -f FILE as separate word, awk -v - must/should - f4 adds the tests (the code already behaves: `grep -E x /etc/passwd` is STOP, verified)
- 28 of 40 new cases pass on the old code - invalid - they are named guards against regressions (same as wave 1 verdict on negative controls); 12 were red-first (f3-report.md)
- comment at refusals.dart:210, bool names, test names, f3-report cleanup line - could - docs/code-health.md
- tools/tests/*.sh counted as routine; letter sets nrilcEohvwFq / nErs; `${PIPESTATUS[n]}` in any echo word - owner-visible decisions, listed in REPORT.md

# guards1 wave 4 verdicts (f4 5b128de3; probes run on the tip by me)
- nested `xargs xargs find . -delete` / `xargs xargs sed 'w /tmp/x'` COUNTED (refusals.dart:262), a regression of f4 (the old code recursed through _checkCommand) - must, VERIFIED - NOT repaired: f4 was the one ordinary repair the owner allowed; owner decision asked (the fix is a self-call in _checkXargs plus 3 tests). Listed in docs/code-health.md.
- no test for nested xargs; sed -nf / --file= not tested (they ARE STOP, verified); per-case rc dropped by the batched test (total rc still checked) - should - docs/code-health.md
- refusals-rules.md lines 20, 24, 25 stale - should - fixed by hand
- comment over 120 columns at refusals-test.sh:139 - could - docs/code-health.md
- decisions accepted: `filesystem` inside an awk program is STOP (fail closed); `$'`/`$"` STOP anywhere unquoted; `sed -es/a/f/p` STOP (cluster with f)

## Wave 5 (x1 g2a g2b), review verdict small fixes (driver verdicts, Dec 1 12:5x)
Per job vs evidence: x1 pass (no evidence hunk; 2 of its 3 cases fail on 039fc63d, the COUNTED guard passes on both, as its report says). g2a pass (both files match the evidence text; only CRLF vs LF differs, accepted: LF like every tools/*.sh). g2b pass (every + line of the hunks present; no departure found). Departures from the evidence: none besides line endings.
- run-refusals.sh:80 refusals_end stops on any stop line, header says review only - should - minor: by design it is called only when the run would end DONE (g2-design.md line 14), a job STOP has parked the run before; header/comment wording fixed with g2d's wiring - g2d
- refusals_end has no test - should - covered by g2d's case (e) (review STOP ends the run STOPPED) - g2d
- refusal_tree default branch (FLASH_WORKTREES unset) untested - should - open: add a case to g2e (cases there use the same lib) or code-health; main decides -> tools6 (owner 4A, Dec 1 18:15; see main's section)
- 600 bare number, refusal_suffix without caller, `e:` expectation, parked=() reset, --root, substring grep of done.txt, `$2 != "job"`, lines over 120 columns - could - docs/code-health.md (evidence copies kept exact on purpose)
- decision: LF vs CRLF - accepted. decision: g2b split a refused compound command (held `$?`) into plain commands - the brief forbade `$?`; listed under refusals in the hand-back, main to judge. decision: brief said 71 old cases, there are 72 - nothing to do.

## Wave 6 (g2c), review verdict small fixes (driver verdicts, Dec 1 13:2x)
Per job vs evidence: g2c case bodies verified byte-identical to 039fc63d by the driver's own diff (from `# 1.` to the end: empty diff). Stub changes that touch old cases: the flash stub now prints `---- flash: worker exit ...` after every run, `timeout -k 5 90` (was 30), the dart stub forwards only `*tools/refusals.dart`, the template copy list grew (debug-leftovers.sh, refusals*.dart, run-review.md template); all are try 3's form, all 4 old cases PASS (run-wave-test 47 s). Departures from evidence: (1) `fixture` ends `|| return 2` where the old file and the evidence context have `|| exit 2` (a real departure); (2) run-refusals.sh copy guarded by `[ -f ]` (required by the brief).
- fixture `return 2` ignored by callers, a case can PASS on a missing repo - should - fix job before g2d (restore `|| exit 2`, name it in the lib header; own file run-wave-lib.sh): main decides
- wave_init 69 lines - should - docs/code-health.md (split later, g2e touches the lib)
- unexercised stub branches, unescaped refuse JSON, bare 90/5, report line number - could - docs/code-health.md (g2d/g2e exercise the branches)
- run review must (brief-check-workers.sh `\.\.` dots-ellipsis) - invalid - already verdicted in wave 3: reviewer wrong (DRIVER-NOTES line 20)
- run review should items on refusals-test.sh (-fls, sed -nf/--file= cases) and refusals_end/refusal_tree tests - should - open for main (f-job or g2d/g2e) -> refusals_end: main's claim, covered by g2e case 1 (verifier to confirm); the rest tools6 (owner 4A, Dec 1 18:15; see main's section)


# Verdicts by main (Dec 1, after g2f, tip 8b24af48)
"tools6" = goes to the tools6 list in the held-push report (owner decides); "code-health" = docs/code-health.md; "answered" = the text of the finding is settled. No code was changed for these.

## Wave 7 (x2fix, g2b2): set aside by the owner (M17b-batches.md:369, Dec 1 "1A, 2A", stage 2); its findings still get a verdict
- must x2fix-report.md:37 run-wire-test 5 of 12 - invalid now: 12 of 12 in the checks of g2d1, g2e and g2f, and main's own runs; likely cause: a leaked WORKER variable (not flipped by main; tools/selftest.sh:29 unsets it) - tools6 (the leak in run-wire-test)
- should verify-batch.sh:29 header against the stop cell only - tools6
- should g2b2-report.md:1 and x2fix-report.md:1 no Summary block - report text, stays (run-findings.md) - answered
- should g2b2-report.md:35 seconds missing - answered: verify-batch-test is 44 s in the g2f check
- could items (regex, substring sha, 121 columns, job label) - code-health

## Wave 8 (g2d, reverted by the owner, redone as g2d1 and g2d2): its findings are carried in wave 9
- should run-wave.sh:20 fail-open - owner (guard hole). should test gaps (refusals_review, refusals_end, leftover_park, preflight row) - fixed: refusals2-test (review STOP, leftovers), run-refusals-test, refusals3-test; the preflight row is in run-refusals-test. should 600 - code-health. could items - code-health

## Wave 9 (g2d1, g2d2)
- should run-refusals.sh:63 REFUSALS.md keeps old STOP rows on a rerun - tools6
- should run-wave.sh:20 fail-open when run-refusals.sh is missing - owner (guard hole)
- should g2d2-report.md:14 size line - answered: run-jobs.sh 380 and run-wave.sh 234 at the tip
- could items - code-health

## Wave 10 (g2e)
- must refusals2-test.sh:71 no red control - answered: main's red control in scratch copies, output in the scoping folder/evidence-main/red2-full.txt (case 1 fails on the old review script, cases 1 and 2 on the runner before the wiring; case 3 passes on both by design, and mutation E7 makes it fail)
- should refusals2-test.sh:61, :72 prefix compare - kept: exact copy of the evidence (accepted) - code-health
- should g2e-report.md:11 no part A self-check - code-health. could items - code-health

## Wave 11 (g2f)
- must refusals3-test.sh:81 passes on the old guard - answered: named regression guard, mutation B makes case 2 fail (mut-g2f-out.txt); run-refusals-test.sh:209 passes on the old guard: no single mutation flips it - tools6
- should refusals3-test.sh:2-5 header names other behavior - tools6 (worker file, comment only)
- should run-refusals-test.sh:204 asserts files that only the stub removes - tools6; the real stop was run in a scratch copy (main)
- should g2f-report.md:33 wrong file named - report text, stays; the long lines are in run-wave-refusals3-test.sh:14, 31, 62, 65 and run-refusals.sh:63, 71
- could items - code-health. Decisions to confirm: the review STOP of a paused wave is shown at the next start (by design); refusal_told marks lines past the 600 cut (run.log keeps them); no A3 pair test for a job STOP plus a paused review - all three: owner (decision)

## Run review 1 (cbf0e612..54e970f8), findings with no verdict before
- must brief-check-workers.sh `\.\.` - invalid (wave 3 and 6 verdicts; the test is green in every check; the pattern in the file is `\.\./`)
- should refusals_end header and code - answered: by design it runs only when the run would end DONE (g2-design.md:14); tools6 for the header wording
- should refusals_end has no test - fixed (g2e case 1; main's mutation E1 caught)
- should refusal_tree default branch untested - tools6. should run-wave-lib.sh:134 return 2 - fixed (x2fix). should wave_init 69 lines - code-health
- should -fls, sed -nf, --file= cases missing - tools6. should refusals.dart FormatException - fixed in code (refusals.dart:125), untested - tools6 (test)
- should refusals_parse.dart 378 lines, refusals-rules.md:20 stale clause, brief-check-workers patch pattern and folder substring, refusals-test.sh per-case rc - tools6
- could items - code-health

## Run review 2 (54e970f8..3de2a6ac), by two Haiku readers for main, not by the runner (REVIEW.md was already committed, so the runner skips it); what they read: diffs, the named files, no test run
Reader A (code): 
- must limit_stop and idle_stop park a killed job with no REFUSALS.md row (run-wave.sh:88-95, run-guard.sh:41-47) - read by main: the job is parked, so nothing is committed; only the record is missing - owner (guard hole)
- must refusals_start deletes the review STOP of a paused wave - real, reproduced by main (pause and restart end DONE) - FIXED by g2f (owner "A")
- should REFUSALS.md never reset - tools6. should a kept `apply: no` arm with a STOP is parked and not in kept.txt (run-wave.sh:171-172) - tools6. should the 30 s limit - answered: the owner's decision (M17b-batches.md:346, Dec 1 "I'd rather not change the limit for #1"). should flash.sh:272 "A refused search may be reworded" against a refused Read outside the folder - owner (decision; the sentence is guards1-spec.md:24)
- could: flash.sh sentences against the checker, run-jobs.sh at 380 of 380, `${ok[@]}` on old bash, exported STUB_REVIEW_REFUSE - code-health
Reader B (carry-over): its 2 musts are the ones above (dots-ellipsis invalid; run-wire-test 12 of 12). Its other lines are in the verdicts above.
