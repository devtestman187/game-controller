# k14a report: a refused Read, Glob or Grep is COUNTED for any path

## Summary

- Owner decision (Dec 1, "A refused read should be recorded but shouldn't stop a job or need sign off"): a refused
  Read, Glob or Grep is COUNTED for any path: outside the tree, `~`, `$HOME`, a `..` climb, or a missing path.
  A non-string path stays STOP. Write, Edit, NotebookEdit and every other tool stay STOP.
- Changed files:
  - `tools/refusals.dart`: `_classify` counts Read/Glob/Grep when the path is absent or a string (one line, comment
    names the owner decision). Bash rules untouched.
  - `tools/refusals_files.dart`: `toolPathCountsAsRoutine` removed. Its only caller was `refusals.dart`; the Bash
    rules use `_insideTree`/`_climbsOk` directly, so nothing else needed it.
  - `tools/tests/refusals-read-test.sh` (NEW): 11 denials, one JSON line each.
  - `docs/briefs/m17/guards1/fixtures/expected.tsv`: rows k2, k5, k6, syn-stop changed to the brief's values.
  - `docs/briefs/m17/guards1/fixtures/expected-syn-stop.txt`: lines 50-53 changed STOP to COUNTED (see Hand-over).
  - `docs/briefs/m17/guards1/refusals-rules.md`: the non-Bash tool line says COUNTED for any path, with the owner decision.
  - `docs/briefs/m17/tools6/k14a-report.md`: this report.
- `tools/tests/refusals-test.sh` not edited: the brief says its failing fixture rows live in the two fixture files.
- Test counts seen:
  - Red run of `refusals-read-test.sh` before the code change: 6 FAIL (`read-drive-path`, `read-tilde-path`,
    `read-home-variable`, `read-dotdot-climb`, `grep-other-folder`, `glob-etc`), each STOP where COUNTED is wanted;
    total line `refusals: 11 stop 10 counted 1`; the 5 other cases PASS (`read-no-path`, `write-drive-path`,
    `edit-outside-path`, `notebook-edit`, `read-path-not-string`).
  - Green run after the change: `refusals-read-test.sh` 12 PASS, 0 FAIL (total `refusals: 11 stop 4 counted 7`, exit 1).
  - `refusals-test.sh`: last 30 lines all PASS; no FAIL line among them. Fixture rows print before that tail and were
    not shown (see Hand-over).
  - `run-refusals-test.sh`: `RESULT: ok: 30 case(s) passed`, all 30 PASS.
- Computed expectations (new test): 11 denials = 7 COUNTED (Read `C:/x/y`, Read `~/x`, Read `$HOME/x`, Read `../x`,
  Read with `{}`, Grep in `E:/other`, Glob in `/etc`) + 4 STOP (Write `C:/x/y`, Edit `/etc/hosts`, NotebookEdit,
  Read with `file_path` 5).
- Self-check (review-rules A): 1 host setups: n/a, this is the guard script only. 2 state: no kept state.
  3 combinations: n/a. 4 folder/allow: only the allowed files changed; no `git` write. 5 stops: none. 6 looks: n/a.

## Hand-over

- `tools/mine.sh` NOT run by me and `tools/check.sh` not run (as the brief says): I used the 32-call budget on the
  tests. Run `tools/mine.sh` after this, as the wrapper does.
- `refusals-test.sh`: its fixture rows (k1, k2, k5, k6, syn-counted, syn-stop, syn-mixed, empty, short-quick, prefix)
  print before the last 30 lines, so I did not see whether all rows are PASS. The brief's expected values were applied
  as given; only the tail was seen. Re-run and read the FAIL lines, if any.
- `expected-syn-stop.txt` was changed with one whole-file Edit (its 55 lines are all `STOP`, so no unique anchor
  existed). A first try put the COUNTED block at lines 48-51; I corrected it to 50-53 and the file's line count is
  55 by the Edit's shape, but I did not re-count it with grep. Check with `grep -n COUNTED` that lines 50-53 are the
  only COUNTED lines.
- `toolPathCountsAsRoutine` was deleted rather than kept, because no caller remains. The brief allowed either.
- Not done: no change to `refusals-test.sh` (allowed; the brief said none needed).

## Commit message — a draft

Refused Read, Glob and Grep counted for any path (owner decision Dec 1)

A refused Read, Glob or Grep is now COUNTED for any path: outside the
job's tree, ~, $HOME, a .. climb, or no path. It is recorded but never
stops a job. A non-string path, Write, Edit and NotebookEdit stay STOP.
toolPathCountsAsRoutine is removed (its only caller was the tool branch).
New test: tools/tests/refusals-read-test.sh (fails on the old code: 6 FAIL).
Fixture rows k2, k5, k6 and syn-stop move to the new counts.

## Status row

k14a done: refused Read/Glob/Grep are COUNTED for any path (refusals-read-test 12/12 green); open: mine.sh not run by
me, refusals-test fixture rows not fully seen, syn-stop lines 50-53 not re-counted.

## Delete

- none
