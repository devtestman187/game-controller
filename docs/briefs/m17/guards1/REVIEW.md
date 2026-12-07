# guards1 run review (read-only, whole run cbf0e612..54e970f8)

## Summary

- Verdict: **one fix batch** (plus three owner decisions listed under Open questions).
- Counts: must 1 (to verify first), should 13, could 16.
- The wave 1-6 must findings on refusals (grep -e, xargs sed, sed -f, awk system, `$'`, nested xargs, grep -E) are fixed in the final code and covered by tests, except the `-fls` and `sed --file=` cases, which have no test.
- The five that matter most:
  1. `tools/brief-check-workers.sh:13` `\.\.` matches any two dots, so `dots-ellipsis` (`tools/tests/brief-check-workers-test.sh:65`, expects PASS) would FAIL by reading; the report says 39 green. Run the test first.
  2. `tools/run-refusals.sh:80-83` `refusals_end` ends the run STOPPED on any job STOP too (job STOPs are written at :42); the header (:5) says only a review's STOP does. Untested.
  3. `tools/tests/run-wave-lib.sh:134` `cp -r ... || return 2`: the callers ignore it, so a failed copy can PASS.
  4. `tools/tests/refusals-test.sh`: no case for `find -fls` (code STOPs it, `refusals_files.dart:105`) and none for `sed -nf` / `--file=` (code STOPs them).
  5. `tools/run-refusals.sh:14` `refusal_tree` default branch is never run by a test (`run-refusals-test.sh:27-28` sets FLASH_WORKTREES for the whole file).
- Questions only the owner can answer: does a job STOP end the run (code: yes; header: no); is `${PIPESTATUS[n]}` allowed in any echo word or only as a bare word; is `fixture` to keep `return 2` or go back to `exit 2`; is the g2b split of a refused compound command acceptable.

## Findings

- **must** tools/brief-check-workers.sh:13 `\.\.` (also :33) matches any two dots, so `1 Add the field ...` (case at tools/tests/brief-check-workers-test.sh:65, expects PASS) is hit and FAILs as "asks for ..." by reading; the driver's shell run said PASS on the old code, so this is unresolved → run `bash tools/tests/brief-check-workers-test.sh`; if it FAILs, use `\.\./` in :13 and :33 (from: g3, f2; wave1 and wave2 reviews) closed: invalid (REVIEW-VERDICTS.md, waves 3 and 6; its test passes in every check; owner 2A, Dec 1 18:15)
- **should** tools/run-refusals.sh:80-83 `refusals_end` ends the run STOPPED when refusal-stops.txt is non-empty, and job STOPs (:42) and non-preflight UNKNOWNs (:38) are written there; the header (:4-6) says only a review's STOP ends the run → make refusals_end read review lines only, or change the header (from: wave5)
- **should** tools/run-refusals.sh:80-83 `refusals_end` has no test (grep of tools/tests finds no `refusals_end`) → add: review STOP ends STOPPED; clean run and job-only STOP do not (from: wave5)
- **should** tools/run-refusals.sh:14 `refusal_tree` default branch (FLASH_WORKTREES unset, the path a real run takes) is never run: tools/tests/run-refusals-test.sh:27-28 exports FLASH_WORKTREES for the whole file → add a case with it unset (from: wave5, g2a question 3)
- **should** tools/tests/run-wave-lib.sh:134 `cp -r "$template_repo" "$repo" || return 2` (and :127); the callers in tools/tests/run-wave-test.sh (per wave6: :37, :69, :79) carry on into a missing folder, so a case can PASS → restore `|| exit 2`, or make the callers check (from: wave6, g2c question 1)
- **should** tools/tests/run-wave-lib.sh:16-84 `wave_init` is 69 lines against the ~40-line guideline → move the flash stub writer (:50-80) into `flash_stub` and the dart/sleep stubs (:26-44) into `tool_stubs` (from: wave6)
- **should** tools/refusals_files.dart:105 `-fls` is STOP in code, but tools/tests/refusals-test.sh has no `-fls` case (grep finds none; `-fprint` has one at :105) → add `denial stop-find-fls STOP 'find lib -fls out.txt'` and check it on the old code (from: wave1, f1)
- **should** tools/tests/refusals-test.sh:146-158 no case for `sed -nf x.sed lib/a.dart` or `sed --file=x.sed lib/a.dart` (`_sedReadsFile`, refusals_files.dart:50-51) → add STOP cases (from: wave4)
- **should** tools/refusals.dart:113-117 `_readRun` catches only FileSystemException; `readAsStringSync` throws FormatException on invalid UTF-8, so a broken log crashes instead of printing UNKNOWN (not reproduced here) → catch FormatException as well and throw _Unknown; add a case (from: wave1, could-check)
- **should** tools/refusals_parse.dart:378 is 378 lines (grew 272 → 374 → 378 over f3 and f4; target ~300, limit 380) → move the `$` rules and `_checkVariables` into their own part file (from: across jobs; f3 and f4 suggestions)
- **should** docs/briefs/m17/guards1/refusals-rules.md:20 says a nested `xargs xargs` is "NOT re-checked by the code, a known gap" and cites REVIEW-VERDICTS wave 4; x1 fixed that (refusals.dart:263-264) → delete that clause and the reference (from: across jobs, x1)
- **should** tools/brief-check-workers.sh:13 `patch[[:space:]]+-` matches only `patch -…`, while the brief's list names `patch` → match `patch` as a command word (or record the narrowing in g3-report.md's decisions) (from: g3, wave1)
- **should** tools/brief-check-workers.sh:37 `grep -qF -- "$folder"` is a substring test, so `read: the AI folder/other-game` grants `the AI folder/other/x.png` → match the folder as a whole path segment (from: wave2)
- **should** tools/tests/refusals-test.sh:170 the batch keeps one total exit code; per-case exit codes are gone, so a STOP case whose own run exits 0 is not seen (f4 question 3) → keep a per-case rc in the batch log, or record the drop as accepted (from: wave4, f4)
- **could** tools/refusals.dart:210 the comment says `-okdir` and `-fprint*` "are added to the list"; `-okdir` is at :211, and `-fprint*` is checked in tools/refusals_files.dart:102-105 → say where each is checked (from: wave3)
- **could** tools/refusals_files.dart:12 `valueNext` and tools/refusals_parse.dart:38 `body` are booleans not phrased as questions (guidelines §4) → rename `expectsValue`, `inBody` (from: wave3)
- **could** tools/run-refusals.sh:74-78 `refusal_suffix` has no caller and no test → remove it (dead code) (from: wave5)
- **could** tools/run-refusals.sh:67-71 `600` is a bare number in `${t:0:600}` → a named constant with its unit and reason (from: wave5)
- **could** tools/tests/run-refusals-test.sh:158 `${#parked[@]} = 1` depends on the array left by an earlier test → reset `parked=()` first (from: wave5)
- **could** tools/verify-batch.sh:158 `git diff-tree` has no `--root`, so a root commit with code is never counted → add `--root` (from: wave5, g2b question 3)
- **could** tools/verify-batch.sh:161 `grep -qF "$s8" done.txt` is a substring match → match the sha as a whole word (from: wave5)
- **could** tools/verify-batch.sh:139 `$2 != "job"` drops a job named `job` from the rows → compare by line number (from: wave5)
- **could** tools/brief-check-workers.sh:43 `${text:0:120}` is in the C-locale scope, so the FAIL text can end in half a UTF-8 character → cut characters outside the `LC_ALL=C` scope (from: f2 question 4, wave2)
- **could** tools/tests/run-wave-lib.sh:76 the `refuse:` text goes into the JSON `permission_denials` unescaped, so `"` or `\` makes the worker log invalid JSON → escape it or document plain text at :48-49 (from: wave6)
- **could** tools/tests/run-wave-lib.sh:145 `timeout -k 5 90` are bare numbers → named constants with units (from: wave6)
- **could** tools/tests/refusals-test.sh:139 comment is over 120 columns (new in f4) → wrap (from: wave4)
- **could** tools/refusals_files.dart:59 `$_singleQuotedDollar` is interpolated inside a string literal, so the sed "text" set depends on a constant defined elsewhere → name it in the literal's comment or build the set from a named constant (from: across jobs; new)
- **could** docs/briefs/m17/guards1/g2c-report.md:11 says the hunk "ends at old line 140"; the header `@@ -27,117 +27,9 @@` covers old lines 27-143 → correct to 143 (from: wave6)
- **could** lines over 120 columns, new in this run: 33 in tools/brief-check-workers.sh (2), tools/refusals_files.dart (4), tools/refusals_options.dart (2), tools/run-refusals.sh (7), tools/refusals_parse.dart (4), tools/verify-batch.sh (14); at least 20 in tests (the grep was capped) → wrap, or record the copies as exact (from: wave4, wave5, g2a question 2)
- **could** tools/brief-check-workers.sh:33 and :37 vs the sentence rule: `cityS1/s1phone` and `hud4c/r` now HIT (f2 question 3) → fix those two briefs or exempt them; a decision, not a code bug (from: f2)

Already dealt with, not carried over: the sed `-f`, nested xargs, awk `system`, `$'`/`$"`, `grep -E`, `grep -e` operand and xargs-operand findings (fixed in the final code; tests exist except the two listed above); the "28 of 40 guards pass on the old code" and "seven PASS negative controls" findings (verdicted as named guards in REVIEW-VERDICTS.md); the g3 "30 tests" and "34 checks" counts (g3-report.md now says 39 at :9, :15, :47, :64, :89); run-findings.md (its one line about a missing g3 Summary; g3-report.md:3 has one now).

## Open questions

1. Does a job STOP end the run STOPPED? Code says yes (run-refusals.sh:42, :80); header says no → suggest: review STOP only, per the header (safe default: park the job, do not end the run).
2. `${PIPESTATUS[n]}` in any echo word, or only the bare word (f3 question 1)? → bare word only (narrower).
3. Does `cd` depth reset per simple command? refusals-rules.md:22 says "per command"; g1 says the code carries it across `;` and `&&` (not re-read here) → reset per command (stricter, fail-closed).
4. `cat $FOO/x`: g1 says COUNTED, but refusals-rules.md:25 (rule 8) says a `$NAME` word is STOP; not re-checked here → STOP, per rule 8.
5. `$'`/`$"` STOP anywhere unquoted, or only at a word start (f4 question 1)? → anywhere (fail-closed, as coded).
6. awk `system` as a substring (`filesystem` STOP too) (f4 question 2) → keep the substring (fail-closed).
7. sed commands not in the list (a, i, c, r, y, b, t, :) are STOP (f3 question 2) → keep STOP.
8. `fixture`: `return 2` or `exit 2` (g2c question 1) → `exit 2`, the old behaviour, unless the callers check.
9. Is run-wire-test's 5-of-12 FAIL a state of this tree before this run (g2c question 3)? Not measured; no run on cbf0e612 in the reports → run it there before merge.
10. g2b split a refused compound command into plain commands; the rule forbids rewording → owner to confirm or revert.
11. Keep the >120-column lines, or wrap (g2a question 2, g2b question 1) → wrap in the fix batch.
12. CRLF vs LF for the copied evidence files (g2a question 1; accepted by the driver) → LF, as the other tools/*.sh.
13. `printf a:b` is STOP through the drive-letter rule (g1 question 4) → keep STOP.
14. Only a drive-letter tree is ever given (g1 question 5) → owner to say whether `flash.sh` callers ever pass a `/…` path.
15. `export`/`env` only upper-case (g3 question 2; the brief said case-insensitive) → keep upper-case, state it in the rules.
16. FAIL line prints the `do:` number, not the file line (g3 question 1) → the file line, as the brief asked.
17. `W` (upper-case writer) is STOP (f1 question 5) → keep STOP.
18. `cityS1/s1phone` and `hud4c/r` now HIT (f2 question 3) → fix the briefs.
19. `tools/run-wave.sh` does not source run-refusals.sh (g2c question 2; g2d is not in this folder) → wiring is still open; the copy in run-wave-lib.sh has no reader yet.

## Numbers against targets

- tools/tests/brief-check-workers-test.sh: 39 checks claimed green (f2); by reading, `dots-ellipsis` FAILs → miss, unmeasured.
- tools/tests/refusals-test.sh: 75 PASS, 0 FAIL (x1, its own run); f4 said 72 (before x1's three) → no miss.
- tools/tests/run-wave-test.sh: 4 cases PASS (g2c, its own run); the reviewer did not run it.
- tools/tests/run-wire-test.sh: 5 of 12 FAIL (g2-try2, g2c) → miss against all-green, cause not measured on the base commit.
- tools/tests/run-refusals-test.sh: 23 cases (g2a); test 12 checks `refusal_stop_text` is cut at 600 characters (:127) → no miss.
- tools/tests/verify-batch-test.sh: 11 cases, 41 s (g2b) → no target found.
- tools/refusals_parse.dart: 378 lines, target ~300, limit 380 (guidelines) → miss on the target, under the limit.
- tools/run-wave-lib.sh `wave_init`: 69 lines, ~40 guideline → miss.
- Other touched files under 300 lines: tools/refusals.dart 277, tools/refusals_files.dart 180, tools/refusals_options.dart 83, tools/run-refusals.sh 119, tools/verify-batch.sh 169, tools/tests/run-wave-lib.sh 154.

## Could not check

- No test, analyze or format was run (review job, read-only). The PASS/FAIL results above are the workers' own claims, except where I say "by reading".
- Hand-fixes: `docs/briefs/m17/guards1/run.log` has no `HAND-FIX` line (grep). The hand fixes the wave reviews recorded are: g3-report 34 → 39 (wave2), refusals-rules.md rules 4 and 6 (wave2), refusals-rules.md lines 20, 24, 25 (wave4), the g2b compound-command split (wave5). Each wave review report exists; no per-fix tests-first proof was checked against the run.
- Fixed, unverified: needs device check (no device here; the same applies to tools): the non-ASCII byte fix (`local LC_ALL=C` in tools/brief-check-workers.sh:21, f2 and g3 both say the non-ASCII cases did not reproduce the bug in a UTF-8 shell).
- Not re-read in this pass: the `cd` depth code in tools/refusals_parse.dart (Open questions 3), the rest of tools/refusals_parse.dart, tools/tests/run-wave-test.sh (its callers of `fixture`), and the full 5000-line diff; the findings come from the wave reviews, the final code I read, and the report text.
- The 28 new refusals cases that passed on the old code, and the seven brief-check negative controls: verdicted in REVIEW-VERDICTS.md, not re-checked.
- The "dots-ellipsis" conflict (must 1): the driver's shell run and my reading disagree; the test run settles it.
- Lines over 120 columns in the test files: the grep result was capped at 20 lines, so the count is a floor.
- Whether the old sed `-f` script contents matter (refusals_files.dart:50-51 treats any cluster with `f` as `-f`, so `sed -es/a/f/p` is STOP) is a known fail-closed false positive, not a finding.

## Commit message — a draft

review: guards1 run review (findings only, no code change)

Read-only review of the whole guards1 run (cbf0e612..54e970f8), merged
from the wave 1-6 reviews, run-findings.md, the job reports and the code
as it is now. Carries over the findings that still hold; drops the wave 1-6
musts that the later jobs fixed and tested. One must to verify first:
brief-check-workers.sh:13 `\.\.` vs the dots-ellipsis case. Should-level:
refusals_end ends the run on job STOPs, untested paths, a silent fixture
failure, parse file size. No code or document changed except this report.

## Status row

guards1 run review: done — verdict one fix batch (1 must to verify: dots-ellipsis vs `\.\.`; 13 should; 16 could); open: refusals_end semantics, the -fls and sed --file tests, fixture exit, owner decisions (job STOP, PIPESTATUS, cd depth reset, g2b split).

## Delete

- none

## Run review 2 (range 54e970f8..3de2a6ac; written by main)
The runner did not run a second run review: REVIEW.md was already committed (run-jobs.sh:370). Main used two Haiku readers (read-only, no test run) for the changes since the first one: reader A the code and tests, reader B the open findings of this file and of the wave reviews. Their findings and main's verdicts are in REVIEW-VERDICTS.md, section "Run review 2"; the stage 4 job g2f closes reader A's second must. Their largest prompts were 94,893 and 98,631 tokens.
