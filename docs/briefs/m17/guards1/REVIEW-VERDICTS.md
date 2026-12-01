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
- refusal_tree default branch (FLASH_WORKTREES unset) untested - should - open: add a case to g2e (cases there use the same lib) or code-health; main decides
- 600 bare number, refusal_suffix without caller, `e:` expectation, parked=() reset, --root, substring grep of done.txt, `$2 != "job"`, lines over 120 columns - could - docs/code-health.md (evidence copies kept exact on purpose)
- decision: LF vs CRLF - accepted. decision: g2b split a refused compound command (held `$?`) into plain commands - the brief forbade `$?`; listed under refusals in the hand-back, main to judge. decision: brief said 71 old cases, there are 72 - nothing to do.

## Wave 6 (g2c), review verdict small fixes (driver verdicts, Dec 1 13:2x)
Per job vs evidence: g2c case bodies verified byte-identical to 039fc63d by the driver's own diff (from `# 1.` to the end: empty diff). Stub changes that touch old cases: the flash stub now prints `---- flash: worker exit ...` after every run, `timeout -k 5 90` (was 30), the dart stub forwards only `*tools/refusals.dart`, the template copy list grew (debug-leftovers.sh, refusals*.dart, run-review.md template); all are try 3's form, all 4 old cases PASS (run-wave-test 47 s). Departures from evidence: (1) `fixture` ends `|| return 2` where the old file and the evidence context have `|| exit 2` (a real departure); (2) run-refusals.sh copy guarded by `[ -f ]` (required by the brief).
- fixture `return 2` ignored by callers, a case can PASS on a missing repo - should - fix job before g2d (restore `|| exit 2`, name it in the lib header; own file run-wave-lib.sh): main decides
- wave_init 69 lines - should - docs/code-health.md (split later, g2e touches the lib)
- unexercised stub branches, unescaped refuse JSON, bare 90/5, report line number - could - docs/code-health.md (g2d/g2e exercise the branches)
- run review must (brief-check-workers.sh `\.\.` dots-ellipsis) - invalid - already verdicted in wave 3: reviewer wrong (DRIVER-NOTES line 20)
- run review should items on refusals-test.sh (-fls, sed -nf/--file= cases) and refusals_end/refusal_tree tests - should - open for main (f-job or g2d/g2e)
