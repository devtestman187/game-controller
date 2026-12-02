# k7 report: refusals checker, git grep -O / --op and --outp

## Summary

- `tools/refusals.dart` `_checkGit`: STOP any word starting `--outp`; when the git subcommand is `grep`, STOP any word starting `--op`, and any single-dash word (not `--`) containing `O`. `--output`, `--output=`, `-c` kept as they were.
- `tools/tests/refusals-test.sh`: 9 new cases in a block before the checks (6 STOP, 3 COUNTED).
- `tools/mine.sh` ran format and analyze; it reported `NO TESTS` for the bash test, so the refusals test was run by hand.
- `refusals_parse.dart` not edited (378 lines).

Red before the code change (plain `bash tools/tests/refusals-test.sh 2>&1 | tail -n 30`): 5 FAIL, each COUNTED where STOP is wanted:
- `FAIL stop-git-grep-nOls (rc 1, first: denials COUNTED git grep -nOls x)`
- `FAIL stop-git-grep-Oless (rc 1, first: denials COUNTED git grep -Oless x)`
- `FAIL stop-git-grep-open-files (rc 1, first: denials COUNTED git grep --open-files-in-pager=less x)`
- `FAIL stop-git-grep-op (rc 1, first: denials COUNTED git grep --op x)`
- `FAIL stop-git-diff-outp (rc 1, first: denials COUNTED git diff --outp=../x)`

`stop-git-diff-quoted-output` (`git diff --out""put=../x`) already passed before the change: the parser joins the quotes into `--output=../x`, which the existing check STOPs. It is a guard, not a red case.

Green after the change: the full output (`tail -n 300`) has every line PASS, including `denials-total-and-exit-code`, `stop-git-grep-nOls`, `stop-git-grep-Oless`, `stop-git-grep-open-files`, `stop-git-grep-op`, `stop-git-diff-outp`, `stop-git-diff-quoted-output`, `counted-git-grep-n`, `counted-git-grep-only-matching`, `counted-git-log-oneline`. No FAIL line. The script prints no RESULT line and no timing, so no seconds are quoted.

`dart analyze tools/refusals.dart`: No issues found!

The formatter (run by mine.sh) re-wrapped the `if` chain in `_checkGit` over several lines; logic unchanged.

## Computed values

- This job adds 6 STOP and 3 COUNTED denial cases; I did not count the total before the job.
- The total check `denials-total-and-exit-code` passed in the green run; its `refusals:` line is not printed by the script, so its numbers are not quoted.

## Self-check (review-rules part A)

1. Host setups: not affected (checker only). Test: all fixture rows PASS in the full run.
2. Kept state: none; the checker is stateless per denial.
3. Combination with other rules: `--op`/`-O` checks apply only when the subcommand is `grep`; `git log --oneline` and `git grep -n` stay COUNTED (tests `counted-git-log-oneline`, `counted-git-grep-n`).
4. Files: only the three allowed files changed.
5. Stop rather than overstep: nothing stopped.
6. Looks: not applicable.

## Hand-over

Decisions:
- Kept the existing `--output`, `--output=`, `-c` conditions, adding `--outp` next to them, as the brief says.
- The `-O` check is a single-dash word containing a capital `O`, so `-o` (only-matching) stays COUNTED.

Questions:
1. Abbreviations `--out` and `--ou` are not STOP (the brief says `--outp`). Git accepts unique prefixes; widen to `--out`? Not done.
2. The `-O` check is fail-closed for any grep word containing `O` after a single dash, including values such as `-Oops`; OK to keep?
3. `tools/mine.sh` does not pick up `tools/tests/refusals-test.sh` (`NO TESTS`), so the mine gate never runs this test. Suggest the runner list bash tests too.

Suggestions:
- `--outp` makes the `--output` and `--output=` checks redundant; simplify in a later job if the brief allows.

## Commit message — a draft

tools: refusals checker STOPs git grep -O/--op and any --outp

- git grep: a single-dash word containing O (opens a pager) is STOP
- git grep: any word starting --op (--open-files-in-pager) is STOP
- any git word starting --outp (every --output abbreviation) is STOP
- --output, --output=, -c keep their STOP
- tests: 9 cases in refusals-test.sh (6 STOP, 3 COUNTED guards)
- refusals_parse.dart not touched

## Status row

k7 (tools6): refusals checker STOPs git grep -O clusters, --op* and --outp*; 9 test cases, all green. Open: --out and --ou abbreviations not covered; mine.sh does not run bash tests.

## Delete

- none
