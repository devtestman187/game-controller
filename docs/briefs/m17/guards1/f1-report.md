# guards1 f1 report: refusals.dart, two holes from the wave 1 review

## Summary
- Hole 1 fixed: the word after `-e`/`-E` of grep, egrep, rg, sed is a pattern, so the next plain word is now a file
  operand and is path-checked (`grep -e foo /etc/passwd` and `sed -e 's/a/b/' /etc/hosts` are STOP).
- Hole 1, `-f FILE` of grep, egrep, rg, sed, awk: the FILE word is a path candidate (`grep -f /etc/patterns lib/a.dart`
  is STOP), and the plain word after it is a file operand.
- Hole 2 fixed (file writers, all STOP):
  - find: `-fls` added to the `-fprint*` check.
  - sed: a `w` or `W` command, or an `s` command with a `w` flag, in the script (`-e` value or first plain word).
  - sort: `-o` (also inside a short cluster such as `-no FILE`) and `--output`, and any `--o` prefix.
  - uniq: a second plain operand (the output file). `-f`, `-s`, `-w` and their long forms take a value, so that word is
    not an operand.
- Normal uses stay COUNTED: `sort -u`, `sort -n x`, `uniq -c x`, `uniq -f 1 x`, `sed -n '1,5p' x`, `sed -n 's/word/x/' x`,
  `grep -e x lib/a.dart`, `sed -n -e '1p' lib/a.dart`.
- Tests first: 21 new cases in `tools/tests/refusals-test.sh`, run before the code change: 10 FAIL, 11 PASS.
  The 11 that passed already gave the expected class on the old code (find `-fprint*` were already STOP; the others are
  the COUNTED cases). After the change: all 21 PASS, and the 16 old cases still PASS (37 PASS lines, no FAIL).
- No fixture, `expected.tsv`, rules file or existing test case was changed.
- `refusals_parse.dart` is at 380 lines (limit 380): the `_checkPaths` change added one line; the new writer code is in
  the new part file `tools/refusals_files.dart` (108 lines). `refusals.dart` is at 308 lines.
- Decisions: `W` is STOP with `w` (it writes a file too). The sed writer check reads `-E` as a flag with no value.
  An unclosed `s`, `y` or address part is STOP (fail-closed). Details in the file list below.
- Checks: `tools/mine.sh` after the last edit: `RESULT: ok`. `dart analyze tools/refusals.dart`: No issues found.
  `bash tools/tests/refusals-test.sh`: all PASS.

## Files changed
- `tools/refusals.dart`: `part 'refusals_files.dart';`; `_checkCommand` cases for sort and uniq; `_checkFind` STOP for
  `-fls`; `_checkSed` STOP when a script writes a file; `_findBanned` doc corrected (it did not mention the writers).
- `tools/refusals_parse.dart`: `_checkPaths` keeps the scriptSeen state after `-e`/`-E` (pattern) and `-f` (file), so the
  next plain word is a file operand; the file after `-f` is path-checked. Doc line reworded. 380 lines.
- `tools/refusals_files.dart` (new, `part of 'refusals.dart'`): `_sedScripts`, `_sedWrites`, `_afterPart`,
  `_indexOfAny`, `_sedFlags`, `_checkSort`, `_uniqValueOptions`, `_checkUniq`.
- `tools/tests/refusals-test.sh`: `class_of` and `expect` helpers; 21 new cases; the 16 old cases and the fixture rows are
  unchanged.
- `docs/briefs/m17/guards1/f1-report.md`: this report (new).

## Computed test values (before the change, then after)
| case | expected | old code | new code |
|---|---|---|---|
| grep-e-pattern-then-outside-file `grep -e foo /etc/passwd` | STOP | COUNTED FAIL | STOP PASS |
| sed-e-script-then-outside-file `sed -e 's/a/b/' /etc/hosts` | STOP | COUNTED FAIL | STOP PASS |
| grep-e-pattern-then-tree-file `grep -e x lib/a.dart` | COUNTED | COUNTED PASS | COUNTED PASS |
| sed-n-e-then-tree-file `sed -n -e '1p' lib/a.dart` | COUNTED | COUNTED PASS | COUNTED PASS |
| grep-f-outside-file `grep -f /etc/patterns lib/a.dart` | STOP | COUNTED FAIL | STOP PASS |
| find-fls `find lib -fls lib/out.txt` | STOP | COUNTED FAIL | STOP PASS |
| find-fprint `find lib -fprint lib/out.txt` | STOP | STOP PASS | STOP PASS |
| find-fprint0 `find lib -fprint0 lib/out.txt` | STOP | STOP PASS | STOP PASS |
| find-fprintf `find lib -fprintf lib/out.txt '%p'` | STOP | STOP PASS | STOP PASS |
| sed-w-command `sed -n '1w lib/out.txt' lib/a.dart` | STOP | COUNTED FAIL | STOP PASS |
| sed-W-command-after-e `sed -e 'W lib/out.txt' lib/a.dart` | STOP | COUNTED FAIL | STOP PASS |
| sed-s-w-flag `sed -n 's/a/b/w lib/out.txt' lib/a.dart` | STOP | COUNTED FAIL | STOP PASS |
| sort-o `sort -o lib/out.txt lib/a.dart` | STOP | COUNTED FAIL | STOP PASS |
| sort-output-equals `sort --output=lib/out.txt lib/a.dart` | STOP | COUNTED FAIL | STOP PASS |
| uniq-two-operands `uniq lib/a.dart lib/out.txt` | STOP | COUNTED FAIL | STOP PASS |
| sort-u-counted `sort -u lib/a.dart` | COUNTED | COUNTED PASS | COUNTED PASS |
| sort-n-counted `sort -n lib/a.dart` | COUNTED | COUNTED PASS | COUNTED PASS |
| uniq-c-counted `uniq -c lib/a.dart` | COUNTED | COUNTED PASS | COUNTED PASS |
| uniq-f-value-counted `uniq -f 1 lib/a.dart` | COUNTED | COUNTED PASS | COUNTED PASS |
| sed-line-range-counted `sed -n '1,5p' lib/a.dart` | COUNTED | COUNTED PASS | COUNTED PASS |
| sed-word-in-pattern-counted `sed -n 's/word/x/' lib/a.dart` | COUNTED | COUNTED PASS | COUNTED PASS |

Old code: 10 FAIL, 11 PASS among the new cases; 16 old cases PASS. New code: 21 new PASS, 16 old PASS (37 PASS lines).
The tree is `/work/tree`; the relative paths above are inside it.

## Self-check (review-rules part A)
1. Host setups: not applicable; this is a Dart log checker with no host, phone or peer build.
2. Kept state: none kept across calls; the `..` depth is per command (existing). Empty and short logs are checked by the
   existing fixture rows (`empty`, `short-quick`).
3. Combination with other states: not applicable.
4. Folder and allow: all edits are in the `allow:` list (`refusals.dart`, `refusals_parse.dart`, `refusals_files.dart`,
   `tests/refusals-test.sh`, this report).
5. Stops: none needed. No file outside `allow:` was needed.
6. Looks: not applicable; no UI.

## Questions and suggestions (not done, outside the brief)
1. Attached and long forms are not judged: `grep -f/etc/x`, `grep --file=/etc/x`, `sed --expression=...`, `sed -es/a/b/w`
   (the script or file is inside the option word). A fail-closed follow-up could STOP on these option forms.
2. `sed -f FILE`: the script file cannot be read here, so its writes are not seen. Should `sed -f` be STOP outright?
3. `sed -E` and `grep -E`: the brief treats `-E` as taking the next word for the path check. Both commands take no value
   for `-E`; the path check gives the same answer in the cases tested, but the model could be made exact.
4. `awk` file writes: the brief names `>`, `system(`, `getline`, `|` in the program (existing); `print > "file"` is
   already STOP through `>`. Not changed.
5. Confirm `W` (in addition to `w`) is wanted as STOP.

## Hand-over
- Nothing is left open in f1. Not run: `tools/check.sh` (the job's check script runs it after the job).

## Commit message — a draft
refusals: judge -e/-f operands, stop on file-writing sed, sort, uniq, find

- grep/egrep/rg/sed: the word after -e or -E is a pattern, so the next plain word is a file operand and is path-checked
- grep/egrep/rg/sed/awk: the word after -f is a path candidate, so a file outside the tree is STOP
- find: -fls is STOP, as -fprint* already was
- sed: a w or W command, or an s command with a w flag, is STOP (the write check is in refusals_files.dart)
- sort: -o (also in a cluster) and --output are STOP; uniq: a second operand (the output file) is STOP
- tests: 21 new cases added before the change (10 failed on the old code); all pass now, the 16 old cases too

## Status row
guards1 f1 done: refusals holes 1 and 2 fixed (-e/-E/-f operands judged; find -fls, sed w/W, sort -o, uniq output STOP), 21 new tests pass, 16 old pass; open: attached/long option forms (`-f/x`, `--file=`, `--expression=`), `sed -f`, and whether `W` should be STOP.

## Delete
- none
