job: kit1 ke — the runner's proc-sweep note stops writing home paths and flash-* names into run.log (K-e)
stop: tools/proc-sweep.sh itself is not changed (batch-close and drivers still read its full output); no other run-jobs.sh line changes; already committed run.log lines are not touched
read: docs/briefs/templates/COMMON.md · tools/run-jobs.sh:255-265 (the proc-sweep line at :262) · tools/proc-sweep.sh:76-91 (the lines it prints: `<ORPHAN|OLD> <pid> <name> <age>s <cmdline>` and the `proc-sweep: <n> process(es) listed (...)` summary) · tools/tests/proc-sweep-test.sh:1-40 (style, fake table PROC_SWEEP_LIST)
changes: tools/proc-mask.sh (new filter) · the run.log `proc-sweep:` note text (command lines are replaced by `[masked]`) · tools/tests/proc-mask-test.sh (new)
tests-first: new tools/tests/proc-mask-test.sh; run `bash tools/tests/proc-mask-test.sh` and quote its FAIL lines (the red run: tools/proc-mask.sh does not exist yet); then write the filter and the run-jobs.sh change
owner: Q12 A: "same one-time exception as Q9, for masking only; flash-* worktree names count as log file names; add the proc-sweep home-path fix to kit1." (owner, Dec 2)
dirty: none
do:
1 New tools/tests/proc-mask-test.sh (style of proc-sweep-test.sh). Cases: (a) feed `tools/proc-mask.sh` on stdin the lines `ORPHAN 92988 bash 4s "C:/Program Files/Git/usr/bin/bash.exe" -c "source /c/Users/someone/.claude/x"`, `OLD 104 dart 900s E:/AI/wt-jobs/[masked]/run.dart` and `proc-sweep: 2 process(es) listed (0 orphaned flutter_tester/dart)`; the output keeps `ORPHAN 92988 bash 4s` and `OLD 104 dart 900s`, adds ` [masked]` after each, and the summary line is unchanged; (b) the whole output holds no `/`, no `\`, no `flash-` and no `Users`; (c) a summary-style line that holds `flash-20261202-1` or an absolute path (for example `proc-sweep: see /c/Users/x/flash-1.log`) has those tokens replaced by `[masked]`; (d) `grep -c 'proc-mask.sh' tools/run-jobs.sh` is 1 and that line also holds `proc-sweep.sh` and `note "proc-sweep: $l"` (the runner pipes the sweep through the filter). Run it and quote the red FAIL lines.
2 New tools/proc-mask.sh (under 30 lines, reads stdin, writes stdout, no files): a line starting `ORPHAN ` or `OLD ` is cut to its first four space-separated fields plus ` [masked]`; any other line has each `flash-<chars>` token and each token that starts with `/`, `~` or a drive letter and colon (`C:`, `E:`) replaced by `[masked]` (sed). Header comment says why (run.log is committed; owner Q12).
3 tools/run-jobs.sh:262: pipe the sweep through the filter: `bash tools/proc-sweep.sh < /dev/null 2>&1 | bash tools/proc-mask.sh | while IFS= read -r l; do note "proc-sweep: $l"; done`. Change nothing else on that line (keep its guards and trailing comment). Use the Edit tool, one exact edit.
4 Run `bash tools/tests/proc-mask-test.sh` and `bash tools/tests/proc-sweep-test.sh`, each by itself; both pass. Run tests only through those scripts. No Dart file changes, so `dart analyze` has nothing to check; say so. Report: the red FAIL lines, the green runs.
allow: tools/proc-mask.sh · tools/run-jobs.sh · tools/tests/proc-mask-test.sh · docs/briefs/m17/kit1/ke-report.md
check: format
turns: 35
expected-min: 25
report: docs/briefs/m17/kit1/ke-report.md
