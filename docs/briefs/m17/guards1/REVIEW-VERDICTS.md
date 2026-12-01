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
