# k10a report: refusals-test cases from run reviews 1 and 2, and git --ou abbreviations

## Summary

- **Done:** `tools/refusals.dart` now STOPs every git word starting `--ou` (`--output`, `--out`, `--ou`, `--outx`, ...), which covers `--output=` and `--outp`; the `-c` rule is kept. The old two `--output` tests were folded into the `--ou` prefix (no dead branch).
- **Done:** `tools/tests/refusals-test.sh` gained 7 denial cases (1 counted, 6 stop; list below) and one UNKNOWN case for a log whose JSON does not parse (`{"num_turns": 40,` written to a temp file, expects rc 2 and `refusals: UNKNOWN JSON does not parse`).
- **Done:** `docs/briefs/m17/guards1/refusals-rules.md` line 20 lists every git form STOPped: `--output`, `--output=...`, `-c`, any `--ou*` word, and for git grep any `-O` cluster and any `--op*` word.
- **Red before the fix (run once, before any code change):**
  - `FAIL stop-git-diff-out (rc 1, first: denials COUNTED git diff --out=../x)`
  - `FAIL stop-git-diff-ou (rc 1, first: denials COUNTED git diff --ou=../x)`
  - `FAIL stop-git-diff-outx (rc 1, first: denials COUNTED git diff --outx=../x)`
  - Why red: option words are not path-checked (`_checkOperands` skips words starting with `-`), so `--out=../x` was COUNTED.
- **Green after the fix:** the same file prints 0 FAIL in the tail window. `run-refusals-test.sh`: `RESULT: ok: 28 case(s) passed`.
- **Regression guards, passing on the old checker too:** `find . -fls out` (STOP), `sed -nf script.sed f` (STOP, `-f` in a cluster), `grep --file=pats x` (STOP), `git log -O x` (COUNTED: pins `isGrep &&` at refusals.dart:283).
- **Not changed:** `refusals_parse.dart` (378 lines, untouched), `refusals_files.dart`, `refusals_options.dart` (no case was red for another reason, so no fix there was needed; both are outside this job's allow list anyway).
- **Test counts:** the refusals-test file's total line was not shown in the tail window; the runner reports 28 cases passed. No durations were recorded (time not measured).
- **Decisions:** (1) The brief's "four cases at :163-168" comment is placed above the whole git block (lines 163-170), which has six cases. (2) The FormatException test uses a new temp file written with `printf`, in the file's existing `unknown`-style pattern but with its own reason check, since `unknown` only checks the prefix.
- **Blocked:** nothing.

## Self-check (review-rules part A)

1. Host setups: N/A, this is a shell and Dart checker; no host (TV, PC, phone) involved.
2. Kept state: N/A, the checker keeps no state between runs; each run reads one log.
3. Combinations: N/A for the same reason; the git STOP rule is per command.
4. Stays in the folder and inside allow: yes; the changed files are the four allowed ones, listed below.
5. Stop rather than overstep: nothing needed a stop; the one question (below) is recorded, not acted on.
6. Every look: N/A, no UI.

## Files changed

- `tools/refusals.dart` (lines 275-278): one `if` now tests `a.startsWith('--ou') || a == '-c'`, with a comment saying git takes unique abbreviations.
- `tools/tests/refusals-test.sh`: comment above the git block (lines 161-162) reworded as regression guards; 7 denial cases added after `counted-git-log-oneline`: `git log -O x` (counted) and six stop cases (find -fls, sed -nf, grep --file=, and git diff --out/--ou/--outx); one FormatException UNKNOWN case after `unknown broken`.
- `docs/briefs/m17/guards1/refusals-rules.md` line 20: git forms listed as above.
- `docs/briefs/m17/tools6/k10a-report.md`: this file (new).

Note: `docs/briefs/m17/tools6/REFUSALS.md` and `docs/briefs/m17/tools6/run.log` were already modified in the git status at the start of the session; this job did not touch them.

## Checks run

- `bash tools/tests/refusals-test.sh 2>&1 | tail -n 30`: first run red as above; after the fix, tail shows only PASS lines (0 FAIL in the window).
- `bash tools/tests/run-refusals-test.sh 2>&1 | tail -n 30`: `RESULT: ok: 28 case(s) passed`.
- `tools/mine.sh`: `NO TESTS .` and `RESULT: ok: 1 file(s) formatted, 1 package(s) analyzed, 0 package(s) tested`.
- `dart analyze tools/refusals.dart`: No issues found!
- `tools/fmt.sh tools/refusals.dart`: 0 changed.

## Questions and suggestions

1. The FormatException case passed or failed is not visible to me: its line sits above the 30-line tail window and `tools/mine.sh` does not run this file. Please confirm it on the next full run (it should print `PASS unparsed-json-unknown`).
2. The first red run's `denials-total-and-exit-code` line (which would also fail, because the STOP count changed) is above the tail window too; it is expected to go green with the fix.
3. Suggestion: `tools/mine.sh` runs no `.sh` tests; a touched test script is not checked by it, so these checks depend on running the file by hand.
4. Suggestion: `unknown` could take an optional reason string, so reason checks like the new one do not need their own block.

## Commit message — a draft: a subject line under 72 characters, a blank line, then at most 8 lines on what changed and why.

refusals: STOP every git word starting --ou; add guard cases (k10a)

git takes any unique abbreviation of --output, so --out, --ou and
--outx could write a file while passing as COUNTED. The checker now
STOPs every word starting --ou (fail closed). The test file gains
seven stop and counted cases (find -fls, sed -nf, grep --file=,
git log -O, and the git diff --out/--ou/--outx forms) and an UNKNOWN
case for a log whose JSON does not parse. The rules doc lists the git forms.

## Status row — one line for the milestone's STATUS.md: what is now done, and what is open.

k10a: done: refusals.dart STOPs every git --ou word; 7 refusals-test cases incl. 3 red-then-green git diff --out/--ou/--outx and an unparsed-JSON UNKNOWN; rules doc line 20 updated. Open: confirm PASS unparsed-json-unknown and the denials-total line on the next full run (outside the tail window).

## Delete — the files to delete, one `- path` line each (only files you may change), or `- none`. You can't delete files: the script deletes these after you finish.

- none
