# wave4 review: f4 (refusals holes, guards1)

## Summary

- Verdict: `small fixes` (one must is a regression in a path that was STOP before; Claude to confirm and fix).
- Counts: must 1 · should 6 · could 1.
- 1. Nested `xargs xargs find . -delete` (and `sed -i`, `sed 'w …'`, `awk system`) is now COUNTED: the `xargs` case was removed from `_checkCommand`, which was the only recursion into a nested xargs (refusals.dart:262).
- 2. No test covers nested xargs, so the regression is not caught (refusals-test.sh:141).
- 3. The docs the job did not touch now contradict the code: refusals-rules.md:24 allows sed `-f`, :25 says `$` before a quote is text, :20 says awk `system(` only.
- Code read for guidelines (size 378/272/180/83 lines, no print/TODO/debug, no magic numbers, no empty catch): clean apart from the long comment at refusals-test.sh:139.
- Tests were not run by me (review is read-only); the counts below are from reading the file.

## Findings

- **must** tools/refusals.dart:262 `xargs xargs find . -delete` (also `xargs xargs sed 'w /tmp/x' lib/a.dart`, `xargs xargs awk 'BEGIN{system("x")}' lib/a.dart`) is COUNTED: `_checkXargs` runs `_checkCommand('xargs', …)` and `_checkOperands` on the inner `xargs` only, so the next level's rules never run → make `_checkXargs` call itself when `args[inner] == 'xargs'` (or send the inner words through the same path `checkSimple` uses), and add the three cases as STOP.
- **should** tools/tests/refusals-test.sh:141 no test for nested xargs, which is how the regression in refusals.dart:262 got in → add the three nested cases above as STOP next to the xargs cases.
- **should** tools/tests/refusals-test.sh:143 the decisions say sed `-f` is STOP "in any form", but only standalone `-f` (line 143) and `-n -f` (line 144) are tested; `-nf x.sed`, `-f x.sed` attached, and `--file=x.sed` are not → add STOP cases for `sed -nf x.sed lib/a.dart` and `sed --file=x.sed lib/a.dart`.
- **should** tools/tests/refusals-test.sh:168 the per-case exit code is no longer checked; only the overall rc (`want_rc`, line 169) is, so a STOP case whose own run exits 0 is not seen → keep a per-case rc in the batch (a second log line or the exit code in cases.txt), or record it as accepted in the report.
- **should** docs/briefs/m17/guards1/refusals-rules.md:24 says sed allows standalone `-e` and `-f`; refusals_files.dart:23 now STOPs every `-f` → change the line to say `-f`, `--file` (any form) are STOP.
- **should** docs/briefs/m17/guards1/refusals-rules.md:25 says a `$` before a quote is text; refusals_parse.dart:159 now STOPs `$'` and `$"` → name them as STOP in rule 8.
- **should** docs/briefs/m17/guards1/refusals-rules.md:20 xargs says the inner command must pass 3-4 only, and awk says `system(`; the code now also runs rules 6 and 8 on the inner command (refusals.dart:263) and matches the word `system` (refusals_options.dart:81) → update both clauses.
- **could** tools/tests/refusals-test.sh:139 comment line is over 120 columns (new in this job) → wrap it.

## Decisions to confirm

- refusals_options.dart:81 awk `system` is matched as a substring, so an awk program with `filesystem` or `systemd` is STOP too (fail closed; the brief said "the word system at all", so this follows it; confirm the false positive is acceptable).
- refusals_parse.dart:159 `$'` and `$"` are STOP anywhere unquoted, not only at a word start as the brief says; wider than asked (e.g. `echo a$'b'`). Confirm.
- refusals-test.sh:168-173 per-case exit codes dropped by the batch (see the should above); the brief allowed a single total rc, but this removes a check the old suite had.
- refusals.dart:262 and refusals_parse.dart:333 moved xargs out of `_checkCommand`; the report's decision (5) does not say this removed the nested recursion (see the must).
- refusals_files.dart:50-51 `_sedReadsFile` treats any short cluster with `f` as `-f`, so `sed -es/a/f/p` (an expression containing `f`) is STOP; a false positive, fail closed. Confirm.

## Could not check

- Not run: `bash tools/tests/refusals-test.sh`, dart analyze, dart format, tools/mine.sh. The report's numbers (red list, 72 PASS, 26 s, `RESULT: ok`) are not verified by me. The arithmetic is consistent: 40 old + 15 new denial cases = 55 lines, plus 1 total line and 56 old report lines = 72.
- dart format on refusals_files.dart:50-51 (two-line `_sedReadsFile` body): unsure whether it would join to one line.
- The nested-xargs must is from reading the code (no run); Claude should confirm with the command `xargs xargs find . -delete` on the suite.
- Review rules parts A and B (game code): not applicable to tools; agreed with the report's own self-check lines 1-3 and 6 as "not applicable".
- run-findings.md has one line (about g3's report), not about this job.
- The report's `git status` claim (self-check 4) was not checked.

## Commit message — a draft

review: wave4 f4 review report (no code change)

Read-only review of the f4 refusals job against its brief and the rules docs.
Finds a must: nested xargs (xargs xargs find -delete) is COUNTED since the xargs
case left _checkCommand. Adds a should on test gaps and on refusals-rules.md
drifting from the code (sed -f, $-quote, xargs inner rules, awk system).
No code or doc was changed.

## Status row

wave4 review of f4: done (report written); open: nested-xargs must (refusals.dart:262) and rules-doc drift need Claude's fix.

## Delete

- none
