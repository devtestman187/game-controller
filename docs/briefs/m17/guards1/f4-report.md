# f4 report: refusals.dart, four holes from the wave 3 review, and their tests

Refused commands: none of the forbidden kinds were refused. Two shell forms were refused by the permission check and
I used other forms instead: `awk '/^PASS/{...}' ...` in a pipeline (replaced by `grep -v '^PASS'`) and `time ( ... )`
(replaced by `time bash ... | grep -c`). Neither touched a file.

## Summary

- Changed: `tools/refusals_parse.dart` (unquoted `$'` and `$"` STOP; `checkSimple` runs `_checkXargs` for xargs),
  `tools/refusals.dart` (`_checkXargs` takes the checker and runs `_checkOperands` on the inner command; the `xargs`
  case is removed from `_checkCommand`), `tools/refusals_files.dart` (sed `-f`, `--file` and any cluster with `f` is
  STOP, `_sedReadsFile`), `tools/refusals_options.dart` (awk program with `system` at all is STOP),
  `tools/tests/refusals-test.sh` (15 new cases; the per-case `denial` now batches into one log and one dart run).
- Tests: before the code change 64 PASS, 8 FAIL; after, 72 PASS, 0 FAIL. The 56 old cases are unchanged.
- Suite time 26 s (`time bash tools/tests/refusals-test.sh`). `tools/mine.sh`: `RESULT: ok`.
- Decisions: (1) `$'`/`$"` STOP anywhere unquoted, not only at word start; (2) awk `system` matched as a substring;
  (3) sed `-f`, `--file` and any short cluster with `f` STOP; (4) `_isCandidate` unchanged, the `$` rule sits in the
  parser before it; (5) `_checkXargs` moved into `checkSimple` (it needs the checker); (6) batching, see Questions.
- Self-check (review-rules A): 1-3 and 6 not applicable (tools only); 4 `git status` shows only allowed tool files;
  5 no stop, fixtures, expected.tsv and runner untouched.

## Computed test values

Before the code change (the batched suite, with the 15 new cases in):

```
FAIL denials-total-and-exit-code (rc 1, want 1, last: refusals: 55 stop 31 counted 24)
FAIL stop-xargs-sed-w-tmp (rc 1, first: denials COUNTED xargs sed 'w /tmp/x' lib/a.dart)
FAIL stop-xargs-sed-n-w (rc 1, first: denials COUNTED xargs sed -n 'w x' lib/a.dart)
FAIL stop-sed-f-script (rc 1, first: denials COUNTED sed -f lib/x.sed lib/a.dart)
FAIL stop-sed-n-f-script (rc 1, first: denials COUNTED sed -n -f x.sed lib/a.dart)
FAIL stop-awk-system-space (rc 1, first: denials COUNTED awk 'BEGIN{system ("touch x")}' lib/a.dart)
FAIL stop-cat-dollar-single (rc 1, first: denials COUNTED cat $'/etc/passwd')
FAIL stop-cat-dollar-double (rc 1, first: denials COUNTED cat $"/etc/passwd")
```

The seven case lines are the seven red cases. The total line is red because the run's STOP count (31) is 7 below the
expected 38 (25 old STOP plus 13 new STOP), the seven missing STOP being counted as COUNTED. The guards and
`stop-awk-system-spaced-brace` already passed before the change. 64 PASS = 56 old + 8 new that passed.

After the change: 72 PASS, no other line. Expected total line `refusals: 55 stop 38 counted 17` (55 = 40 old + 15 new;
38 STOP = 25 + 13; 17 COUNTED = 15 + 2), and it matched.

## Questions

1. Should `$'`/`$"` STOP only at a word start, as the brief says, or anywhere unquoted (what I did)?
2. Should awk's `system` match the word only (`\bsystem\b`) rather than the substring I used?
3. The per-case exit code is no longer checked; only the one overall exit code is. Is that acceptable, or should the
   batch keep one log per denial?

## Suggestions

- Split `tools/refusals_parse.dart` (378 lines, under 380) soon: the `$` rules and `_checkVariables` could move.

## Hand-over

Changed files: see the Summary. Not run: `tools/check.sh` (the script runs it). Untouched: fixtures, expected.tsv, the
.md rules, the runner.

## Commit message — a draft

refusals: fail closed on the four wave 3 holes

Fix xargs inner operands and scripts, sed -f, awk system with spaces, and $'..' / $"..". Batch the test denials into
one log so the suite runs in about 26 s.
Co-Authored-By: Claude Haiku 5.5 <noreply@anthropic.com>

## Status row

f4 done: refusals holes fixed (xargs operands, sed -f, awk system, $'/$"), 15 cases added, suite 72 PASS; open: per-case exit codes not checked, parse file at 378 lines.

## Delete

- none
