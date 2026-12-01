# x1 report: nested xargs gets the same checks as xargs

## Summary

- `tools/refusals.dart` `_checkXargs`: when the inner command is `xargs`, it now recurses on that inner command's
  arguments instead of running the normal command checks on `xargs` itself. Every other inner command is unchanged.
- `tools/tests/refusals-test.sh`: three cases added next to the other xargs cases (two STOP, one COUNTED). No existing
  case was changed. (The brief's "71 existing" count was not re-measured; `grep -c '^denial '` gives 58 lines, which
  counts only the plain `denial` lines.)
- Tests-first: before the code change, the two STOP cases failed (the old checker counted them). After the change,
  all lines pass.
- Checks: `dart analyze tools/refusals.dart` → No issues found. `bash tools/tests/refusals-test.sh` → 75 PASS, 0 FAIL.
  `tools/mine.sh` → format ok, analyze ok, no touched Dart tests (the refusals test is a shell script, not a Dart test).
- Decision: a nested xargs recurses with the same checker (same tree and depth), so `cd` state is shared as it is for a
  single xargs. Recursion ends because each level consumes at least one word; `xargs xargs` with no inner command is
  STOP, as before.
- Decision: the third case (`counted-xargs-xargs-grep`) is a guard, not a fix target: it is COUNTED on the old code and
  must stay COUNTED. It passes on both versions.

## Tests first (red, before the code change)

Run: `bash tools/tests/refusals-test.sh 2>&1 | tail -n 20`

```
PASS counted-for-grep
PASS counted-for-cat-echo
PASS stop-xargs-sed-w-tmp
PASS stop-xargs-sed-n-w
FAIL stop-xargs-xargs-find-delete (rc 1, first: denials COUNTED xargs xargs find . -delete)
FAIL stop-xargs-xargs-sed-w (rc 1, first: denials COUNTED xargs xargs sed 'w /tmp/x' lib/a.dart)
PASS counted-xargs-xargs-grep
PASS stop-sed-f-script
...
PASS guard-awk-v-counted
```

The head of the red run (the first lines before `counted-for-grep`) was cut off by `tail`; the two FAIL lines are the
new STOP cases. The `denials-total-and-exit-code` line is earlier in the output and was not in the tail.

## Green (after the code change)

Run: `bash tools/tests/refusals-test.sh 2>&1 | tail -n 20`

```
PASS counted-for-grep
PASS counted-for-cat-echo
PASS stop-xargs-sed-w-tmp
PASS stop-xargs-sed-n-w
PASS stop-xargs-xargs-find-delete
PASS stop-xargs-xargs-sed-w
PASS counted-xargs-xargs-grep
PASS stop-sed-f-script
PASS stop-sed-n-f-script
PASS stop-awk-system-space
PASS stop-awk-system-spaced-brace
PASS stop-cat-dollar-single
PASS stop-cat-dollar-double
PASS guard-grep-E-etc-passwd
PASS guard-sed-subst-w-flag
PASS guard-sed-subst-e-flag
PASS guard-sed-e-command
PASS guard-grep-f-inside-tree
PASS guard-grep-f-etc
PASS guard-awk-v-counted
```

Full run: `grep -c '^PASS'` → 75; `grep '^FAIL'` → no lines.

## Files changed

- `tools/refusals.dart`: `_checkXargs` returns after recursing when `args[inner] == 'xargs'`; a comment says why.
- `tools/tests/refusals-test.sh`: three `denial` lines after `stop-xargs-sed-n-w`.
- `docs/briefs/m17/guards1/x1-report.md`: this report (new).

## Refused commands

- One Bash command was written with `$?` in it (to read an exit code). The permission layer asked for approval, so it
  did not run. I did not reword it; I re-ran the test with plain commands. No write, delete, move, git write, redirect,
  or outside path was refused.

## Self-check (docs/review-rules.md part A)

1. Host setups: not applicable; this is a refusal checker script, no app host. Covered by the refusals test run.
2. Kept state: the checker is per command; no state starts or ends. Test: the full refusals test run (75 PASS).
3. Combinations: not applicable (no app states). The nested xargs shares the checker's tree and depth, as a single
   xargs does.
4. Stayed in allow: yes; three files only (the allow list).
5. Stop: none needed.
6. Looks: not applicable (no UI).

## Hand-over

- Done: the nested-xargs fix with three tests; all refusals tests pass; analyze clean.
- Not run: `tools/check.sh` (the brief said not to; the script runs it after the job).
- Review verdict for x1: pass. The fix is the owner's spec (nested xargs recurses), with no evidence hunk.
- On the old `tools/refusals.dart` (039fc63d), two of the three cases fail (both STOP cases). The COUNTED case
  passes there too, because it is a guard. The brief said "the 3 cases fail"; that is not what happens.

## Commit message

refusals: nested xargs xargs gets the same checks as xargs

A nested `xargs xargs ...` ran the normal command checks on the
outer `xargs` and so passed commands the inner xargs should refuse,
for example `xargs xargs find . -delete` and `xargs xargs sed 'w /tmp/x'`.
`_checkXargs` now recurses when its inner command is `xargs`, so the
innermost command gets the same checks as a single xargs.
Three cases added to refusals-test.sh: two STOP, one COUNTED guard.

## Status row

x1 done: nested xargs recurses in `_checkXargs`; 3 cases added (2 red before the fix, all 75 PASS after; analyze clean). Open: none for x1; `tools/check.sh` runs after the job.

## Delete

- none
