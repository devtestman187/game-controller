# f3 report: refusals.dart fail-closed options, file writers, variables, for loops, tools/tests scripts

## Summary

- Changed: tools/refusals.dart (part lines, per-name switch, moved checks removed), tools/refusals_parse.dart (tokenizer,
  checker, single-quote `$`, for loop, variables), tools/refusals_options.dart (new: rule 7, awk program), tools/refusals_files.dart
  (new: rule 6 operands, sed scripts, find/sort/uniq writers, path helpers), tools/tests/refusals-test.sh (40 new cases).
- Tests first: 12 of the 40 new cases FAILED on the code as it was (output below). The other 28 already gave the right
  answer and are kept as guards. The 16 old cases were not touched.
- After the change: `bash tools/tests/refusals-test.sh` gives 56 PASS (16 old + 40 new), no FAIL. Fixture logs,
  expected.tsv and the rules file are unchanged.
- `dart analyze` on the four Dart files: No issues found. `tools/mine.sh`: format ok, analyze ok (it runs no tests here).
- Sizes: refusals.dart 272, refusals_parse.dart 374, refusals_options.dart 82, refusals_files.dart 174 lines (all <= 380).
- One fixture check failed during the work (k5: 5 stop, 8 counted, expected 4 and 9): sed `$` addresses in single quotes
  (`sed -n '/EXCEPTION/,$p'`) were STOP because the single-quote stand-in for `$` was not read as an address. Fixed in
  refusals_files.dart; k5 then gives 4 stop, 9 counted.

Tests-first output (before any code change; `bash tools/tests/refusals-test.sh 2>&1 | grep FAIL`):

```
FAIL stop-grep-e-etc-passwd (rc 0, first: stop-grep-e-etc-passwd COUNTED grep -e foo /etc/passwd)
FAIL stop-sed-etc-hosts (rc 0, first: stop-sed-etc-hosts COUNTED sed -e 's/a/b/' /etc/hosts)
FAIL stop-grep-ex-etc-passwd (rc 0, first: stop-grep-ex-etc-passwd COUNTED grep -ex /etc/passwd)
FAIL stop-grep-attached-f (rc 0, first: stop-grep-attached-f COUNTED grep -f/etc/x lib/a.dart)
FAIL stop-sed-long-expression (rc 0, first: stop-sed-long-expression COUNTED sed --expression='1w /etc/x' lib/a.dart)
FAIL stop-sed-attached-e-w (rc 0, first: stop-sed-attached-e-w COUNTED sed -es/a/b/w/etc/x lib/a.dart)
FAIL stop-sed-w-command (rc 0, first: stop-sed-w-command COUNTED sed -n 'w out.txt' lib/a.dart)
FAIL stop-sort-o (rc 0, first: stop-sort-o COUNTED sort -o out lib/a.dart)
FAIL stop-uniq-two-operands (rc 0, first: stop-uniq-two-operands COUNTED uniq a b)
FAIL counted-tests-script-pipe (rc 1, first: counted-tests-script-pipe STOP bash tools/tests/x.sh 2>&1 | tail -n 20)
FAIL counted-for-grep (rc 1, first: counted-for-grep STOP for f in lib/*.dart; do grep -n x $f; done)
FAIL counted-for-cat-echo (rc 1, first: counted-for-cat-echo STOP for f in lib/a.dart lib/b.dart; do cat "$f"; echo "$f"; done)
```

Two of the failing STOP cases were real bugs in the old code, not just missing rules: `grep -e foo /etc/passwd` and
`grep -E x /etc/passwd` passed the path check, because the first plain word was taken as the pattern even after `-e`, and
`-E` was treated as taking a pattern. Both are fixed in `_checkOperands`. Only `grep -e` is in the new tests; `-E` is not
(see Questions).

## Files changed

- tools/refusals.dart: two `part` lines and a header comment; `_checkCommand` now sends grep, egrep, rg, sed and awk to
  `_checkOptions`, and sort and uniq to their writer checks; `_checkSed`, `_checkAwk`, `_checkFind` and `_flagPatternCommands`
  removed (moved or unused).
- tools/refusals_parse.dart: `_toolScript` also takes `tools/tests/<name>.sh`; single-quoted `$` becomes a stand-in
  (`_singleQuotedDollar`, U+E000) so it is text (rule 8); `_checkVariables` (rule 8, with the `${PIPESTATUS[n]}` exception
  in echo words); `_checkSimples`, `_loopHeader`, `_loopBody` (rule 9); `_Checker.checkSimple` calls the two checks.
  `_checkPaths` and the path helpers moved out.
- tools/refusals_options.dart (new): rule 7 for grep, egrep, rg, sed and awk (allowed letters, `-e`/`-f` endings, `-A/-B/-C/-m`
  with numbers, `--` handling, awk `-F`/`-v`, long options) and the awk program check of rule 4.
- tools/refusals_files.dart (new): rule 6 operands (`_checkOperands`: which word is the pattern or script, `-e` and `-f`
  handling), the sed script check (`w`, `s///w`, `e`), find `-fls`/`-fprint*`, sort `-o`/`--output`, uniq with two plain
  operands, and the path helpers (`toolPathCountsAsRoutine`, `_canon`, `_treeCanonOf`, `_insideTree`, `_climbsOk`) moved from
  refusals_parse.dart to keep it at 374 lines.
- tools/tests/refusals-test.sh: `denial` helper (one log per case, named after its job; checks the line and the exit code)
  and 40 new cases (25 STOP, 15 COUNTED), placed before the final `fails` check. Existing cases untouched.

## Self-check (review-rules part A)

1. Host setups: not applicable (a tools script; no app host). Covered by the 56-case run.
2. Kept state: none; each `denial` call writes its own temp log and the trap removes the folder. Test: `counted-for-grep`.
3. Combinations: not applicable (no app states).
4. Folder and allow: only the files listed in the brief's allow line were changed.
5. Stop rather than overstep: nothing needed to stop. Fixtures, expected.tsv and the rules file were not touched.
6. Every look: not applicable (no UI).

## Decisions

1. Rule 8, `${PIPESTATUS[<digits>]}`: read as allowed inside any echo word (the brief lists `echo "rc=${PIPESTATUS[0]}"`
   as COUNTED, and that word has the prefix `rc=`). Test: `counted-pipestatus`.
2. Sed commands are read only from a list (`{}=pPdDnNgGhHxzlqQF`, addresses, and `s`). Any other command letter is STOP as
   "not understood" (rule 1's fail-closed case). That includes `w`, `W`, `e` (named in the brief or fail-closed) and `a`, `i`,
   `c`, `r`, `R`, `b`, `t`, `:`, `y`, `#`, which the brief does not name. Test: `stop-sed-w-command`.
3. `_Checker` stayed in refusals_parse.dart; the path helpers moved to refusals_files.dart to meet the 380-line limit.
   `toolPathCountsAsRoutine` moved with them (it is a path check).
4. The `-e` and `-f` rule: after a pattern option, the first plain word is a file. Option values: `-A`, `-B`, `-C`, `-m`
   take a number; awk `-F`, `-v` take a value; both are not path-checked. grep `-f` file operand is path-checked.
5. A cluster ending in `e` or `f` (e.g. `-ie`) takes the next word, as the brief says `-e`/`-f` may end a cluster.
6. The loop variable in a body: a word equal to `$NAME` or `${NAME}` is replaced by the plain word `loop` before the
   checks (never the command name; not inside a larger word).

## Questions

1. Decision 1: is `echo "rc=${PIPESTATUS[0]}"` meant to be COUNTED (as the brief's list says) or should the exception apply only to a bare `${PIPESTATUS[n]}` word?
2. Decision 2: should sed `a`, `i`, `c`, `r`, `y` and the others be STOP (as now) or should some be COUNTED? The rules are silent.
3. A sed `-f script.sed` file is path-checked but its contents cannot be read here. Is that acceptable, or should `-f` be STOP for sed?
4. Should `grep -E x /etc/passwd` (the `-E` bug above) get its own test case? It is fixed in code but not tested.

## Suggestions

- Add two tests: `grep -E x /etc/passwd` (STOP) and `sed -n -f /etc/x lib/a.dart` (STOP), to pin the two fixed paths.
- A `tools/tests/refusals-test.sh` run prints 56 lines; `tail -n 20` hides the middle. The `denial` helper could print FAIL lines in a summary.

## Hand-over

Done: the job's changes and the 40 new cases are in place; 56 of 56 cases pass on this tree; analyze is clean. Not run:
`tools/check.sh` (not asked). Nothing committed or staged.

## Commit message — a draft

refusals: fail-closed options, file writers, variables, for loops

Rule 7 options for grep, egrep, rg, sed and awk move to refusals_options.dart, and rule 6 operands, sed scripts
(w, s///w, e), find/sort/uniq writers move to refusals_files.dart. `-e` and `-f` now make the first plain word a file,
and `-E` no longer takes a pattern. Single-quoted `$` is text; `$NAME` is refused except as a loop operand; a for loop
is checked as one unit (rule 9). `tools/tests/<name>.sh` is allowed. 40 new cases; 12 failed before the change.

## Status row

f3 (guards1, refusals.dart): done — rule 7 options, rule 4 writers and sed scripts, rule 6 `-e`/`-f` operands, rule 8
variables, rule 9 for loops, `tools/tests/` scripts; 56/56 refusals cases pass. Open: sed script commands not in the list are STOP (decision 2), `sed -f` file contents not read (question 3), no test yet for `grep -E` operands.

## Delete

- none
