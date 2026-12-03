# m17 rec1 c2: path rules in tools/commit-record.sh

## Summary

- `tools/commit-record.sh`: every argument is checked before anything is staged. Accepted: `docs/briefs/m17/<batch>/<rest>`
  (one batch across the call), or exactly `docs/briefs/m17/STATUS.md`, `docs/flash-lessons.md`, `docs/code-health.md`.
  Each refusal prints one `commit-record:` line naming its rule, exits 2, and commits nothing.
- A path must be a regular file or a tracked file now deleted; a folder, a symlink, a missing untracked path, an unchanged
  path, and an ignored path are refused. The one exception is `run.log` directly in the batch folder, which is added with `git add -f`.
- `tools/tests/commit-record-paths-test.sh` (new): 36 cases, all PASS (see Checks). Two symlink cases were skipped here.
- `tools/tests/commit-record-test.sh` (c1) unchanged; 19 of 19 PASS after the change.
- Tests-first: the new test was run before the rules, and the red run showed the core accepting every path.

## Decisions

- Validation loop and the c1 "already staged" check run before `git add`; the c1 staged-list comparison and message are unchanged.
- The unchanged check uses `git status --porcelain --ignored` for every path. This is equivalent to the brief's
  run.log-only rule, because an ignored path is refused or accepted before that check.
- Symlink check walks every prefix of the path (docs, docs/briefs, ...), so a link above the file is caught too.
- Extra cases beyond the brief's list: `docs/briefs/m17/b1/sub/run.log` (run.log not directly in the batch) is refused;
  a tracked unchanged `run.log` is refused as unchanged.
- Bug found in the green run and fixed: a tracked deleted file returned before being added to the add list, so the
  c1 staged-list check refused it. Now it is added.
- Refusal messages are specific per rule (absolute path, backslash, leading dash, glob character or colon, segment,
  outside the set, one batch per call, folder, does not exist, unchanged, ignored, symlink); each test case checks its message text.

## Red run (before the rules)

`bash tools/tests/commit-record-paths-test.sh` ran first against the c1 core:

```
FAIL a second batch folder is refused
    | 636be349022fbbcf8c5f096a8a74780dad20aa31
```

The core committed the second batch's file, so it accepted the path. Result of the red run: 8 of 36 cases PASS.

## Checks

- `bash tools/tests/commit-record-paths-test.sh`: 36 of 36 cases PASS (red run before the rules: 8 of 36).
  - Refusals (26 cases): each exits 2 with one line, and HEAD and the index are unchanged.
  - Accepted (3 runs, 3 checks each = 9 cases, plus 1 check that run.log is ignored): batch file with `docs/code-health.md`
    riding along (exits 0, one new commit, commit holds exactly those 2 paths);
    tracked deleted `docs/briefs/m17/b1/gone.md` (same 3 checks, commit holds exactly that path);
    untracked ignored `docs/briefs/m17/b1/run.log` (same 3 checks, commit holds exactly that path).
  - Symlinks: skipped with a note; `ln -s` made a plain copy here, so the cases could not run.
- `bash tools/tests/commit-record-test.sh` (c1): 19 of 19 cases PASS.
- `tools/mine.sh`: `RESULT: ok: 0 file(s) formatted, 0 package(s) analyzed, 0 package(s) tested` (no Dart files).
- Line counts: `tools/commit-record.sh` 91; `tools/tests/commit-record-paths-test.sh` 160; `tools/tests/commit-record-test.sh` 138.
- Self-check (review-rules part A):
  1. Host setups: not applicable (a shell script; no TV, phone or peer host). Covered by the throw-away repos in the tests.
  2. Kept state: none; the script's only state is the git index, which the refusal cases check before and after.
  3. Combinations: not applicable.
  4. Stays in the job's allow list: yes (the five files listed in the brief's allow line only).
  5. Stops: none needed.
  6. Looks: not applicable (no UI).

## Files changed

- `tools/commit-record.sh`: path rules (batch regex, named files, character and segment checks, symlink and folder checks,
  missing and ignored checks, unchanged check, run.log exception with `git add -f`); the c1 checks and message are kept.
- `tools/tests/commit-record-paths-test.sh`: new test, same harness style as c1.

## Hand-over

- `run.log` (listed in the brief's `changes`) is not changed: it is not in the allow list. The force-add of run.log in the
  runner is `tools/run-jobs.sh:190` (`git add -A -f`), which this job did not touch.
- Symlink cases are untested on this machine; they need a host where `ln -s` makes a real link.

## Commit message — a draft

m17 rec1 c2: commit-record path rules (batch folder + 3 named files)

Refuse every path outside docs/briefs/m17/<batch>/ and the three named files (STATUS.md, flash-lessons.md,
code-health.md), and any absolute, backslash, glob, colon, dot-segment, folder, missing, unchanged or ignored path,
before anything is staged. A deleted tracked batch file is accepted. A run.log directly in the batch folder is
committed with git add -f. New tests/commit-record-paths-test.sh: 36 cases; c1 harness still 19 of 19.

## Status row

c2 done: commit-record.sh path rules and the 36-case paths test (c1 harness still green); open: symlink cases unrun on this Git Bash, run.log force-add still in run-jobs.sh save().

## Delete

- none
