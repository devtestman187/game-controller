# Wave 3 review: f3 (refusals.dart options, file writers, variables, loops), commit d563a1d8

## Summary

- Verdict: needs Claude
- Counts: must 6, should 1, could 4
- Top three:
  1. Rule 4 bypass: `xargs sed 'w /tmp/x' lib/a.dart` is COUNTED (the sed script check never reaches xargs's inner command).
  2. Rule 4 bypass: `sed -f lib/x.sed lib/a.dart` is COUNTED whatever `lib/x.sed` writes (the script file is never read).
  3. Tests: the `grep -E` bug fix has no test (guidelines §9), and the report says 28 of 40 new cases already pass on the old code (a must under the review rules).
- Also must: `cat $'/etc/passwd'` (path outside the tree) and `awk 'BEGIN{system ("touch x")}'` are COUNTED.
- Checked: suite run here, `bash tools/tests/refusals-test.sh`: 56 PASS, 0 FAIL, matching the report.
- Checked: the sed `$` stand-in is U+E000 (`refusals_parse.dart:18`, bytes EE 80 80), so it is not a `$`.
- Checked: sizes 272 / 374 / 82 / 174 lines; no fixture, expected.tsv or .md file in the diff.

## Findings

- **must** tools/refusals_files.dart:369 `_isCandidate` does not see `$'…'` or `$"…"` words: `cat $'/etc/passwd'` tokenizes to the word `$/etc/passwd` (`refusals_parse.dart:157` sends `$` to plain text when no `(` follows), is not a candidate, and is COUNTED → treat a word that starts with `$'` or `$"` as a path start (STOP unless its text is inside the tree).
- **must** tools/refusals_options.dart:80 `_checkAwkProgram` looks for `system(` only: `awk 'BEGIN{system ("touch x")}' lib/a.dart` has a space before the paren (gawk accepts it for built-ins; not run here), passes every check, and is COUNTED → match `system` followed by optional spaces and `(`, or STOP on any `system`.
- **must** tools/refusals.dart:260-264 `_checkXargs` calls `_checkCommand` for the inner command but never `_checkOperands`, so the sed script check (`refusals_files.dart:19`, `:26`) does not run: `xargs sed 'w /tmp/x' lib/a.dart` is COUNTED → run the operand and script checks for the inner command too. Not a regression (the old `_checkSed` checked only `-i`), but the new rule 4 `w` check does not reach it.
- **must** tools/refusals_files.dart:22-23 and :42-45: for sed, the word after `-f` is only path-checked (`_takesScript` is false for `-f`), so the script file's contents are never read: a Write of `lib/x.sed` containing `w /tmp/x`, then `sed -f lib/x.sed lib/a.dart`, is COUNTED → STOP for sed `-f` (fail-closed), as the worker's Question 3 proposes.
- **must** tools/tests/refusals-test.sh:125 no case for the `grep -E x /etc/passwd` fix (the old code read `-E` as taking a pattern; the fix is `_takesScript` at `refusals_files.dart:42-45`). Guidelines §9: a bug fix starts with a test that fails for the bug's reason → add `denial stop-grep-E-etc-passwd STOP 'grep -E x /etc/passwd'` and record its output on the old code.
- **must** tools/tests/refusals-test.sh:99-141 the report says 28 of the 40 new cases passed on the old code (f3-report.md:8-9); f3.md:8 expected the new cases to fail; the review rules make a new test that passes on the old code a must → Claude decides: keep them as named guards (record the exemption) or drop them. The report does not name the 28, so they cannot be checked here.
- **should** tools/tests/refusals-test.sh:100-124 new branches with no test: sed `s///w` and `s///e` (`refusals_files.dart:75`), the sed `e` command (`refusals_files.dart:59`), `grep -f FILE` with the file as a separate word (`refusals_files.dart:23`), awk `-v NAME=value` (`refusals_options.dart:46`) → add one STOP case per branch and check each on the old code.
- **could** tools/refusals.dart:210 the comment says `-okdir` and `-fprint*` "are added to the list": `-okdir` is already at `refusals.dart:211` and `-fprint*` is checked in `refusals_files.dart:99` → say where each is checked.
- **could** tools/refusals_parse.dart:38 `body` and tools/refusals_files.dart:12 `valueNext` are booleans not phrased as questions (guidelines §4) → rename (for example `isInBody`, `expectsValue`).
- **could** tools/tests/refusals-test.sh:106 test names say the case, not the rule (guidelines §9 asks for the rule); e.g. `stop-sed-i` → name the rule it checks (rule 7).
- **could** docs/briefs/m17/guards1/f3-report.md:61 the self-check "kept state" line cites `counted-for-grep`, which checks only the line and exit code, not the trap that removes the temp folder (`refusals-test.sh:87-97`) → say the cleanup is untested, or test it.

## Decisions to confirm

- `refusals_parse.dart:7`: `tools/tests/<name>.sh` is now a routine command. Any script in that folder runs without review, and a worker can write one with Write. The brief asked for it; confirm the trust.
- `refusals_parse.dart:85-89`: `${PIPESTATUS[n]}` is allowed in any echo word. Safe as read (other `$` still STOP), but wider than the brief's example (decision 1 in the report).
- `refusals_options.dart:59`: the letter sets `nrilcEohvwFq` (grep) and `nErs` (sed) are the worker's choice and are not in the report's decisions. Check them against refusals-rules.md, which I did not read.
- `refusals_files.dart:59`: sed commands are read only from a list, so `a i c r y b t :` are STOP. Fail-closed; confirm (decision 2).
- `refusals_parse.dart:79-80`: a loop variable word becomes `loop` before the checks. Safe as read; it is decision 6 in the report.
- `refusals_files.dart:24-30`: after `-e` or `-f`, the first plain word is a file, so `grep -e x lib` checks `lib`. Consistent with the brief.

## Could not check

- `dart analyze` on the four Dart files: not run by me (the worker reports no issues).
- The 28 guard cases that pass on the old code: the report does not name them and the old code was not run (no checkout allowed).
- refusals-rules.md (rules 3 to 9, the spec) was not in my read list: the letter sets and the sed list were checked only for fail-closed behaviour.
- The f3 run JSON is not in the repo, so refusals the worker hit cannot be checked. run.log:68 shows the job finished at 55 turns, under the brief's expected-min of 60; not judged.
- The bypass findings were traced by reading the code, not run (the sandbox would not run the quoted probes).

## Commit message — a draft

review: wave3 review of f3 refusals job (findings only)

Review of d563a1d8 against the guidelines, the review rules and f3.md. No code or
document changed except this report. Findings: 6 must, 1 should, 4 could.
Must: rule 4 bypasses through xargs, sed -f and awk system (, a $'…' path outside
the tree, and the grep -E fix with no test. The report says 28 new cases already
passed on the old code.

## Status row

guards1 wave3 review of f3 (d563a1d8): done — verdict needs Claude: 6 must (xargs sed w, sed -f unread, awk `system (`, `$'…'` path, grep -E untested, 28 cases pass on old code), 1 should, 4 could; suite 56/56 PASS here. Open: Claude's call on the 28 guards and the fixes.

## Delete

- none
