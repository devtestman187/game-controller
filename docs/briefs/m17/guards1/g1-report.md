# guards1 g1: tools/refusals.dart — report

## Summary

- Added `tools/refusals.dart` (CLI: read the worker JSON, print one `COUNTED|STOP` line per denial, the total line, exit code, UNKNOWN cases) and `tools/refusals_parse.dart` (`part of` the CLI: the Bash tokenizer and the per-command rules).
- Added `tools/tests/refusals-test.sh` (new; 16 cases, PASS/FAIL per case, exit 1 on any FAIL).
- Test before code: the test failed with no `tools/refusals.dart` (all 16 cases, exit 254). Output recorded below.
- After code: `bash tools/tests/refusals-test.sh` → 16 PASS, 0 FAIL. The four real logs match `expected.tsv` exactly: k1 12/5/7, k2 7/5/2, k5 13/4/9, k6 13/12/1 (refusals / stop / counted).
- Line counts: `tools/refusals.dart` 299, `tools/refusals_parse.dart` 379 (both under 380).
- `tools/mine.sh`: `RESULT: ok` (format and `dart analyze --fatal-infos` on the root package).
- Decisions: 13 choices, listed under "Decisions" below. Several need the user's read (see Questions).

## Files changed

- `tools/refusals.dart` (new, 299 lines): CLI. Reads the log (first line starting with `{`), UNKNOWN cases, one output line per denial, total line, exit codes 0/1/2/3. Non-Bash classes (Read, Glob, Grep by path; everything else STOP). Output text: newline and CR as `\n` and `\r`, cut at 300 characters.
- `tools/refusals_parse.dart` (new, 379 lines, `part of 'refusals.dart'`): Bash tokenizer (quotes, `$( )` and backticks checked as their own commands, redirects, separators), the per-command rules 2 to 6, and the cd depth. Shares library-private names with the CLI file; no extra public API.
- `tools/tests/refusals-test.sh` (new, 85 lines): the 16 cases (below).
- `docs/briefs/m17/guards1/g1-report.md` (new): this report.

## Test runs

1. Before the code existed (tests first, the brief's exemption case):

```
FAIL k1 (rc 254, last: )
FAIL k2 (rc 254, last: )
FAIL k5 (rc 254, last: )
FAIL k6 (rc 254, last: )
FAIL syn-counted (rc 254, last: )
FAIL syn-stop (rc 254, last: )
FAIL syn-mixed (rc 254, last: )
FAIL empty (rc 254, last: )
FAIL short-quick (rc 254, last: )
FAIL prefix (rc 254, last: )
FAIL nofield (rc 254, last: )
FAIL short-long-run (rc 254, last: )
FAIL broken (rc 254, last: )
FAIL missing-file (rc 254, last: )
FAIL long-text-cut-at-300 (rc 254, first: )
FAIL newline-printed-as-backslash-n (rc 254, first: )
```

2. Final: `bash tools/tests/refusals-test.sh` → all 16 PASS:

| case | expected (tsv / rule) | result |
|---|---|---|
| k1 | 12 total, 5 stop, 7 counted, exit 1 | PASS |
| k2 | 7, 5, 2, exit 1 | PASS |
| k5 | 13, 4, 9, exit 1 | PASS |
| k6 | 13, 12, 1, exit 1 | PASS |
| syn-counted | 33, 0, 33, exit 0 + 33 classes in order | PASS |
| syn-stop | 55, 55, 0, exit 1 + 55 classes | PASS |
| syn-mixed | 5, 3, 2, exit 1 + 5 classes | PASS |
| empty | 0, 0, 0, exit 0 | PASS |
| short-quick | 0, 0, 0, exit 0 | PASS |
| prefix | 1, 1, 0, exit 1 | PASS |
| nofield | UNKNOWN, exit 2, one line | PASS |
| short-long-run | UNKNOWN (2 turns, 400000 ms), exit 2 | PASS |
| broken | UNKNOWN, exit 2 | PASS |
| missing-file | UNKNOWN (log not found), exit 2 | PASS |
| long-text-cut-at-300 | `longtext STOP rm ` + 297 `a` = 300 characters, exit 1 | PASS |
| newline-printed-as-backslash-n | `newline STOP ls lib\nrm x` (backslash-n, one line), 1 stop, exit 1 | PASS |

Computed values behind the expectations: syn-counted line count 33 = the 33 denials in the file (I counted the entries); syn-stop 55 = 55 STOP lines in `expected-syn-stop.txt`; syn-mixed hand-checked line by line (`grep x lib/a.dart; ls y` COUNTED, `…; rm y` STOP, `> out.txt` STOP, `2>&1 | head` COUNTED, `ls lib && mkdir x` STOP). The k-file numbers are Claude's expectations; I did not hand-check the four real logs, I only checked that the classifier matches them.

Not run: `dart analyze tools/refusals.dart` on its own. Direct `dart` calls were refused by the sandbox in this job (approval required), so the analyzer ran only through `tools/mine.sh`, which analyzes the root package. It reported no infos or errors. That run covers `tools/` only if the analyzer does not exclude it; the root has no `analysis_options` exclude for it, but I did not see the file list.

## Decisions (one line each, why)

1. Git Bash rewrote `--tree /work/tree` into a Windows path before `dart` ran (so the three `/work/tree/...` denials STOPed). The test sets `MSYS_NO_PATHCONV=1` for its `dart` call; the guard calls with a drive-letter tree are not affected.
2. Fixtures and expected files have CRLF line ends; the test strips `\r` when it reads them (the fixtures are not changed).
3. `$( )` and backticks: their commands are checked as separate commands (rule 1); the word keeps its text and is judged only by the start list of rule 6, so `cat $(grep …)` is COUNTED (syn-counted line 23 expects this).
4. A word starting with `$(` is judged only on its `..` segments (rule 6 says `$(` is handled by rule 1).
5. `cd` changes the depth for the rest of the same Bash call; a path word's `..` is checked against the current depth and does not change it (a conservative reading of "subtracts one").
6. An empty simple command (a trailing `;` or `&`, or `""`) is STOP, as rule 2 says "empty command".
7. Rule 4 for find: `-okdir` is added to `-ok`; any `-fprint*` word is STOP (`-fprint0`, `-fprintf` write files).
8. awk: `-f` and `--file*` are STOP (a program in a file cannot be read); the value after `-F` or `-v` is skipped, so the program is the next word.
9. sed: any short option whose letters include `i` (`-i`, `-ni`, `-i.bak`) and `--in-place*` are STOP.
10. Paths: the rule-6 check runs on every word, including `xargs`' inner command arguments; relative `..` paths need `--tree`, as the rule says.
11. Text: `\r` is printed as `\r` (rule says newlines only; CR would also break the one-line output).
12. Non-Bash tool text is `<Tool> <file_path>`, else `<Tool> <pattern> [in <path>]`, else the tool name alone (WebFetch prints `WebFetch`).
13. Log: an element of `permission_denials` that is not an object, or has no string `tool_name`, is printed as `<unreadable denial>` and STOP.

## Questions

1. Rule 6 and `$( )`: is `cat x$(echo /etc)` (a word that does not start with a substitution, expanding to a path) meant to be COUNTED? The rules as written say yes; I followed them. Stricter would STOP any word containing `$( )`.
2. `sort -o FILE` and `uniq IN OUT` write a file, and `sed 's/…/w FILE'` writes through the script. The rules list `sort` and `uniq` as routine and do not check these. My code follows the rules (so `sort -o lib/x` is COUNTED). Should these be STOP?
3. Is the `cd` depth meant to carry across `;` and `&&` in one Bash call (my reading) or reset per simple command? The reset reading would STOP `cd lib; cat ../x` that my reading COUNTs.
4. A `:` after one letter (`printf a:b`) matches the drive-letter rule, so it is a path candidate and STOP. Intended, or should drive letters need a following `/`?
5. Should `tools/refusals.dart` run with a drive-letter tree only? Git Bash rewrites `/…` arguments, which bit the test; `flash.sh` callers may hit the same thing.

## Suggestions

- `.gitattributes` (or the editor) could keep the fixtures LF, so the `\r` stripping in the test is not needed. Not changed: the fixtures are not mine to edit.
- A separate `dart analyze tools/refusals.dart` run in a session where `dart` is allowed would confirm the analyzer clean on the two files directly.

## Self-check (docs/review-rules.md part A)

1. Host setups: not applicable (a host-side tool, no app). Covered by the fixtures' four real logs (k1, k2, k5, k6).
2. Kept state: none kept between runs; each run reads one log. Nothing is kept when the log is missing (test: missing-file).
3. Combinations: the log cases (short-long-run, nofield, broken, empty, short-quick, prefix) cover the resumed-run, missing-field, broken-file and zero-denial combinations.
4. Folder and allow: only the six allowed files (`tools/refusals.dart`, `tools/refusals_parse.dart`, `tools/tests/refusals-test.sh`, `docs/briefs/m17/guards1/g1-report.md`); none in `.github/`, `firebase/`, `docs/PRD` copies, `kenney-audio/`.
5. Stop rather than overstep: nothing needed a stop. The two-file limit forced the split (the tokenizer and rules sit in one library across two files, no third file).
6. Looks: not applicable (no UI).

## Commit message — a draft

guards1 g1: tools/refusals.dart classes refused tool calls

Adds tools/refusals.dart, which reads a worker's result JSON and prints each
permission denial as COUNTED (routine, inside the job's tree) or STOP, then a
total line and an exit code. Anything not understood is STOP; a log that
cannot be read as a run result is UNKNOWN, never zero.
The Bash rules (tokenizer, cd depth, per-command limits) are in
tools/refusals_parse.dart, a part of the same library.
tools/tests/refusals-test.sh runs 16 cases on the guards1 fixtures; the four
real logs match expected.tsv.

## Status row

guards1 g1 done: refusals.dart + refusals_parse.dart + 16-case refusals-test.sh pass (k1/k2/k5/k6 match); open: g2 runner, a live run check, dart analyze on the two files run directly.

## Delete

- none
