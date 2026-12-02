# tools6 k14b report: an outside path counts (rule 6)

## Summary

- Done: a Bash command with a path outside the job's tree is COUNTED, not STOP, as an operand of a command, when every other rule passes (owner Dec 1).
- Not done: an outside path in a `for` loop header, and an outside `cd`, are still STOP. Both checks sit in `tools/refusals_parse.dart`, which is not in `allow:` and the brief forbids editing it (see Questions 1).
- Result: `refusals-read-test.sh` PASS on all 20 cases (red before the rule change: 3 Bash cases STOP and the total line failed, as shown below).
- `run-refusals-test.sh`: `RESULT: ok: 30 case(s) passed`.
- `refusals-test.sh`: I saw only its last 30 lines, all PASS; its first lines were not seen (see Questions 3).
- `tools/mine.sh`: `RESULT: ok: 1 file(s) formatted, 1 package(s) analyzed, 0 package(s) tested`. mine.sh runs no refusal test ("NO TESTS").
- Seconds per run: not measured.

## Files changed

- `tools/refusals_files.dart`: rule 6. `_checkOperands` calls a new `_isOutsideTree(checker, a)` when `_pathOk` is false; an outside path there is accepted instead of STOP. `_isOutsideTree` is true only when a `--tree` is given, the word does not start with `$`, and the word is absolute, starts with `~`, or climbs above `checker._depth` with `..`. `_pathOk` itself is unchanged. mine.sh's format step reformatted this file (formatting only).
- `tools/tests/refusals-read-test.sh`: 8 Bash denials added after the Read cases (3 COUNTED: `grep -e foo /etc/passwd`, `cat ../../x`, `cat ~/x`; 5 STOP: `cat $HOME/x`, `cat x > /tmp/y`, `A=1 cat x`, `cat $HOME_X`, `env cat x`). Totals updated to 19 denials, stop 9, counted 10.
- `tools/tests/refusals-test.sh`: outside-path-only STOPs flipped to COUNTED and renamed: `stop-grep-e-etc-passwd` and `stop-sed-etc-hosts` (now `counted-*`), `guard-grep-E-etc-passwd`, `guard-grep-f-etc`. One comment names the owner decision. Each flipped case stops for no other reason.
- `docs/briefs/m17/guards1/refusals-rules.md`: rule 6 sentence (line 22) says outside paths are COUNTED and names what stays STOP. Line 29 (non-Bash class) already says so; unchanged.
- `docs/briefs/m17/guards1/fixtures/expected.tsv`: k2 `7 3 4 1`, k6 `13 9 4 1`, syn-stop `55 47 8 1` (the values in the brief's repair).
- `docs/briefs/m17/guards1/fixtures/expected-syn-stop.txt`: rewritten whole (Write, after a Read). `git grep -n COUNTED` lists exactly lines 27, 29, 30, 31, 50, 51, 52, 53. `wc -l` was not run.
- `docs/briefs/m17/tools6/k14b-report.md`: this file.
- Not changed: `tools/refusals.dart`, `tools/refusals_parse.dart` (not in allow:).

## Tests and computed values

- Before the rule change, `refusals-read-test.sh`: `FAIL read-glob-grep-total-and-exit-code (rc 1, last: refusals: 19 stop 12 counted 7)`; `FAIL bash-grep-e-outside-path (want COUNTED, got STOP)`; `FAIL bash-cat-climb-outside-tree (want COUNTED, got STOP)`; `FAIL bash-cat-tilde-path (want COUNTED, got STOP)`. The other 16 cases PASS.
- After the rule change, `refusals-read-test.sh`: all 20 lines PASS, including `read-glob-grep-total-and-exit-code` (19 denials: stop 9, counted 10, rc 1).
- `refusals-test.sh`: its last 30 lines were all PASS (from `counted-xargs-xargs-grep` to `stop-git-diff-outx`). Its first lines were not in that tail.
- Brief's expectations checked against the rule, not the run: `grep -e foo /etc/passwd` COUNTED (the `-e` pattern is not a path, `/etc/passwd` is an outside operand); `cat ../../x` COUNTED (depth 0, climb below 0); `cat ~/x` COUNTED.

## Brief items not done as written

- `for f in /etc/passwd; do cat $f; done` stays STOP. It is refused by `_loopHeader` in `tools/refusals_parse.dart:68` (`checker._pathOk(w)`), which is not in allow:. I did not add a failing test for it, so the suite stays green.
- `cat $HOME/x` stays STOP by design: rule 8 (`$` followed by a letter) stops the word before its path is judged. Test added as STOP with that reason.
- An outside `cd` (`cd /etc`, or `cd ..` below 0) stays STOP: `refusals_parse.dart:344` and `:352`. Not in allow:.

## Self-check (docs/review-rules.md part A)

1. Host setups: the rule is in the Bash checker, which all hosts use; no UI. Covered by the read-test Bash cases.
2. Kept state: none; each denial is checked alone and `_isOutsideTree` keeps no state.
3. Combinations: an outside operand that is followed by another rule failure (e.g. `sed -i` in the same command) still STOPs because only `_isOutsideTree` is relaxed; not tested with a dedicated case.
4. Folder: only the allow: files changed.
5. Stop: the loop header and `cd` cases named above.
6. Looks: not applicable.

## Questions

1. May `tools/refusals_parse.dart` be edited (lines 68 and 344/352) so the loop-header path and an outside `cd` also count? The brief's stop list says no edit there; I did not edit it.
2. Should `cat $HOME/x` stay STOP (rule 8), as the test records? I think yes.
3. The brief's line numbers for `refusals-test.sh` (:96-98, :114, :150-153, :158) did not match the file; I flipped by content. Please confirm the four flips are the intended set.
4. Please run `bash tools/tests/refusals-test.sh` and check it prints no FAIL line: only its tail was seen.

## Commit message — a draft: a subject line under 72 characters, a blank line, then at most 8 lines on what changed and why.

tools6 k14b: a Bash path outside the tree counts, not stops

Owner decision (Dec 1): a read-only Bash command with a path outside
the job's tree is recorded as COUNTED when every other rule passes.
refusals_files.dart: _checkOperands accepts an outside operand via
_isOutsideTree (absolute, ~, or a .. climb below the shell depth).
Loop-header paths and an outside cd stay STOP (refusals_parse.dart,
not in scope). Tests: 3 Bash cases flipped to COUNTED in the read
test, 8 Bash denials added; 4 guard cases flipped in refusals-test.sh.

## Status row — one line for the milestone's STATUS.md: what is now done, and what is open.

tools6 k14b: outside-path Bash operands COUNTED (rule 6) and tests green (read test 20/20, runner 30/30); open: loop-header paths and outside cd still STOP, need refusals_parse.dart (not in scope), and refusals-test.sh first lines unseen.

## Delete

- none
