# kit1 ke: the proc-sweep note in run.log is masked (K-e)

## Summary

- Added `tools/proc-mask.sh`, a stdin-to-stdout filter. ORPHAN and OLD lines keep kind, pid, name and age and lose the command line (` [masked]`). Every other line has `flash-*` names and `/`, `~` or drive-letter path tokens replaced by `[masked]`.
- `tools/run-jobs.sh:262` now pipes the sweep through the filter. Only the pipe changed; the guards and the trailing comment are kept.
- Added `tools/tests/proc-mask-test.sh` (new, tests first). It runs four cases, (a) to (d) as the brief lists them.
- `tools/proc-sweep.sh` is unchanged; batch-close and the drivers still read its full output.

Red run (before the filter existed; `tools/proc-mask.sh` missing):

```
FAIL (a) ORPHAN and OLD lines keep kind, pid, name and age and end in [masked]; the summary line is unchanged
    | bash: tools/proc-mask.sh: No such file or directory
FAIL (b) the output is not empty and holds no slash, backslash, flash- or Users (flutter_tester/dart in the summary is the only slash)
    | bash: tools/proc-mask.sh: No such file or directory
FAIL (c) a summary-style line: an absolute path and a flash-* name are each replaced by [masked]
    | bash: tools/proc-mask.sh: No such file or directory
FAIL (d) tools/run-jobs.sh pipes the sweep through proc-mask.sh on exactly one line, which also holds proc-sweep.sh and note "proc-sweep: $l"
    | count=0 line=
proc-mask-test: 4 case(s), 4 failed
```

Green runs (after the change):

```
PASS (a) ORPHAN and OLD lines keep kind, pid, name and age and end in [masked]; the summary line is unchanged
PASS (b) the output is not empty and holds no slash, backslash, flash- or Users (flutter_tester/dart in the summary is the only slash)
PASS (c) a summary-style line: an absolute path and a flash-* name are each replaced by [masked]
PASS (d) tools/run-jobs.sh pipes the sweep through proc-mask.sh on exactly one line, which also holds proc-sweep.sh and note "proc-sweep: $l"
proc-mask-test: 4 case(s), 0 failed
```

```
RESULT: ok: 5 case(s) passed    (bash tools/tests/proc-sweep-test.sh, unchanged script)
```

Values computed for the expectations:
- (a) input ORPHAN line keeps `ORPHAN 92988 bash 4s`; OLD line keeps `OLD 104 dart 900s`; the summary line `proc-sweep: 2 process(es) listed (0 orphaned flutter_tester/dart)` is unchanged.
- (c) input `proc-sweep: see /c/Users/x/flash-1.log and flash-20261202-1 here` becomes `proc-sweep: see [masked] and [masked] here`.

## Decisions

- Case (b) as written conflicts with case (a): the summary line must stay unchanged, and it contains `flutter_tester/dart`, which has a `/`. I strip that one literal before checking for `/`, so the check still catches every other slash.
- Case (b) also needs a non-empty output. Without it, a missing filter would give empty output and pass. I added `[ -s ]`.
- Sed masking is order-sensitive: `flash-*` is replaced first, then the slash-path rule. So `/c/Users/[masked]/flash-1.log` becomes `/c/Users/[masked]/[masked]` and then `[masked]`.
- Path tokens are masked when they start after whitespace, `"` or `(`, so a quoted path is caught too.

## Hand-over

Files changed:
- `tools/proc-mask.sh` (new): the filter, under 30 lines.
- `tools/run-jobs.sh:262`: one edit, adds `| bash tools/proc-mask.sh` to the proc-sweep pipe.
- `tools/tests/proc-mask-test.sh` (new): four cases, tests first.
- `docs/briefs/m17/kit1/ke-report.md` (new): this report.

Checks:
- `bash tools/tests/proc-mask-test.sh`: red, then green (4 of 4).
- `bash tools/tests/proc-sweep-test.sh`: green (5 of 5).
- `tools/mine.sh`: ok, but it only covers Dart, so it touched none of these shell files.
- `dart analyze`: not run; no Dart files changed.

Not checked: `tools/check.sh format` is run by the script after the job, not by me.

Questions:
1. Case (b) conflicts with the summary line as briefed. I exempted only `flutter_tester/dart`. Confirm that is the intended reading.

Suggestions:
- Already-committed `run.log` lines are not touched, as the brief says. Older unmasked home paths stay in history.

## Commit message — a draft

Mask proc-sweep lines in run.log

run.log is committed, so the runner's proc-sweep note must not
carry command lines, home paths or flash-* worktree names. ORPHAN
and OLD lines keep kind, pid, name and age; other lines have their
paths and flash-* names replaced by [masked]. tools/proc-sweep.sh
itself is unchanged, so batch-close and the drivers still see its
full output.

## Status row

Done: proc-sweep note in run.log is masked by tools/proc-mask.sh (K-e); its test passes 4/4 and proc-sweep-test passes 5/5. Open: already-committed run.log lines still hold unmasked home paths and are not rewritten.

## Delete

- none
