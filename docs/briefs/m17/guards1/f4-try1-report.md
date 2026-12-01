# guards1 f4 report: refusals.dart holes from the wave 3 review

## Summary

- Refused commands (the harness refused these; none is one of the brief's forbidden kinds, so I went on): `sleep 100` followed by `cat` (blocked: use Monitor); `sleep 60` followed by `wc -c` (same); `tasklist`, `ps -W` (approval needed, multiple operations); `bash ... | grep -v ...; echo ...$(...)` (approval needed); `awk '{c[$1]++} END{for (k in c) ...}'` (approval needed; I used `cut | sort | uniq -c` instead); a Monitor `until` with nested quotes (blocked: quoted text).
- Tests first: 16 new cases in `tools/tests/refusals-test.sh` (14 STOP, 2 COUNTED). Before any code change the run showed 7 FAIL, all of them the new holes:
  - `FAIL stop-xargs-sed-w-tmp (rc 0, first: stop-xargs-sed-w-tmp COUNTED xargs sed 'w /tmp/x' lib/a.dart)`
  - `FAIL stop-xargs-sed-n-w (rc 0, first: stop-xargs-sed-n-w COUNTED xargs sed -n 'w x' lib/a.dart)`
  - `FAIL stop-sed-f-script (rc 0, first: stop-sed-f-script COUNTED sed -f lib/x.sed lib/a.dart)`
  - `FAIL stop-sed-n-f-script (rc 0, first: stop-sed-n-f-script COUNTED sed -n -f x.sed lib/a.dart)`
  - `FAIL stop-awk-system-spaced (rc 0, first: stop-awk-system-spaced COUNTED awk 'BEGIN{system ("touch x")}' lib/a.dart)`
  - `FAIL stop-cat-dollar-single (rc 0, first: stop-cat-dollar-single COUNTED cat $'/etc/passwd')`
  - `FAIL stop-cat-dollar-double (rc 0, first: stop-cat-dollar-double COUNTED cat $"/etc/passwd")`
  - `stop-awk-system-plain`, the guards and the COUNTED cases passed before the change, as the brief expects.
- Fixes (all four holes), then the suite: 71 PASS, 0 FAIL (run after the last edit, and again after mine.sh).
- Computed: 71 PASS now − 16 new = 55 old, not the 56 the brief and wave 3 report state. I did not measure the old count directly (no git writes allowed); see Questions.
- `dart analyze` on the four changed Dart files: No issues found. Line counts: refusals.dart 272, refusals_parse.dart 377 (was 374), refusals_options.dart 84, refusals_files.dart 183, refusals-test.sh 158.
- `tools/mine.sh`: ok, 3 files formatted, 1 package analyzed; "NO TESTS" (mine.sh does not run this bash suite; I ran it directly, as the brief says).

## Files changed

- `tools/refusals_files.dart`: `_checkOperands` now calls the new `_checkXargsCommand`, which runs the operand and sed script checks on the command xargs runs (`xargs sed 'w /tmp/x'` is STOP).
- `tools/refusals_options.dart`: `_shortCluster` makes sed's `-f` STOP in any position (attached or not); `_checkAwkProgram` STOPs on the word `system` at all (was `system(`).
- `tools/refusals_parse.dart`: the main loop STOPs on a `$` that starts a word and is followed by `'` or `"` (was read as plain text `$/etc/passwd`).
- `tools/tests/refusals-test.sh`: 14 STOP and 2 COUNTED cases added after `stop-dart-tool` and `counted-for-cat-echo`; no existing case changed.
- Not changed: fixtures, expected.tsv, the .md rules, the runner, `tools/refusals.dart`.

## Decisions

- xargs: the brief named `tools/refusals.dart` (`_checkXargs`), but `_checkOperands` is the function that holds the checker, so the operand check lives in `refusals_files.dart`. `_checkXargs` in `refusals.dart` is unchanged and still checks the inner command name. Nested xargs recurses through the same path.
- awk: `system` anywhere in the program is STOP (fail closed); `getline`, `|` and `>` as before.
- `$'` / `$"`: STOP only when the `$` starts a word (outside quotes). `x$'y'` is not touched. Side effect: `echo $'\n'` is now STOP (it was read as a word `$\n`). No fixture uses it; the suite stays green.
- sed `-f`: STOP without reading the script file, as the review proposed.

## Self-check (review-rules part A)

1. Host setups: n/a, a refusal-log classifier; no host or phone code is touched.
2. Kept state: n/a; the run reads one log and holds no state across runs.
3. Combinations: n/a; the changes are per-command rules. Covered by the `denial` cases.
4. Paths: all changes are in `allow:`; `git status` shows only the five allowed files plus `docs/briefs/m17/guards1/run.log`, which was already modified at the start (not by me).
5. Stops: none needed.
6. Looks: n/a, no UI.

## Hand-over

- Done: the four holes, the tests first (7 red, then green), dart analyze clean, suite 71/71 PASS.
- Not run: `tools/check.sh` (the brief says the script runs it after I finish).
- The suite takes several minutes on this Windows machine (one dart process per case); two runs were started in the background before I settled on foreground runs.

## Questions

1. The brief and the wave 3 report say 56 old cases; the suite now has 71 PASS = 55 old + 16 new. Is 56 a miscount, or is a case missing from the count?
2. `$'` at the start of a word is STOP even when the text is inside the tree (`cat $'lib/a.dart'`). The review said "unless its text is inside the tree". Which do you want?
3. mine.sh runs no bash suite, so `refusals-test.sh` is not in the gate. Should the gate run it?

## Suggestions

- Add `refusals-test.sh` to the mine.sh run when `tools/refusals*` changes; it takes minutes, so a `run_in_background` note in the brief may help.

## Commit message — a draft

refusals: fail closed on xargs, sed -f, awk system and $'' words

Wave 3 review holes in tools/refusals*.dart:
- xargs: the inner command now gets the operand and sed script checks.
- sed -f (any form) is STOP; the script file is not read.
- awk: any `system` in the program is STOP, with or without a space before the paren.
- A word that starts with $' or $" is STOP (it was read as a path `$/etc/...`).
Adds 16 cases to refusals-test.sh; 7 failed before the change; all 71 pass now.

## Status row

guards1 f4: four wave 3 holes fixed (xargs inner checks, sed -f, awk system, $'/$" words), 16 tests added (7 red before), refusals suite 71/71 PASS, analyze clean. Open: old-case count 55 vs 56 stated; mine.sh does not run the bash suite.

## Delete

- none
