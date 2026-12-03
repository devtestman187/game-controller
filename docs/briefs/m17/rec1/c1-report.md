# rec1 c1 report: tools/commit-record.sh core and its test

## Summary

Done. Two new files: `tools/commit-record.sh` (47 lines) and `tools/tests/commit-record-test.sh` (138 lines).
The test was written first and run red with the script absent; then the script was written and the test ran green.

Files changed:
- `tools/tests/commit-record-test.sh` (new): 19 cases on throw-away repos (temp dir, bare origin, base commit),
  covering the happy path, identity, message, origin refs, the no-push grep, unrelated modified files, a file
  staged beforehand, the call forms, the subfolder copy and the three GIT_* variables.
- `tools/commit-record.sh` (new): the core described in the brief (checks 1 to 5, `git add -- <args>`, sorted
  staged-vs-arguments compare, fixed identity and message, no push, last line `git rev-parse HEAD`).
- `docs/briefs/m17/rec1/c1-report.md` (new): this report.

Red run (script absent, before the script was written), the FAIL line that matters:
`FAIL happy path exits 0` with `tools/commit-record.sh: No such file or directory`; the run ended `1 of 19 cases PASS`
(the one pass is origin-refs-unchanged, which cannot fail without the script).

Green run (`bash tools/tests/commit-record-test.sh`, after the script was written): `19 of 19 cases PASS`.
Every case printed PASS, including the happy-path values: HEAD parent equals the pre-run HEAD; the commit holds
`docs/briefs/m17/b1/x.md`; last stdout line equals `git rev-parse HEAD`; author and committer both
`devtestman187 <347253452+devtestman187@users.noreply.github.com>`; subject `m17 b1: batch records`.

Mode fact line (from the temp repo): `100644 d8758fbbc186e9c35ab2cf7648da30c241b43125 0	tools/commit-record.sh`.

Checks: `tools/mine.sh` → `RESULT: ok: 0 file(s) formatted, 0 package(s) analyzed, 0 package(s) tested` (no Dart
files, so there was nothing for dart analyze to check). Run once after the test and script were written; no fix was needed.
Line counts: script 47, test 138. No lib/ file touched; no Dart file touched.

Self-check (review-rules part A):
1. Host setups: N/A, shell job; no app host touched.
2. Kept state: none kept; the script holds no state. Each test case uses a fresh `mktemp -d` and `trap rm -rf`.
3. Combination with other states: N/A (no app state).
4. Stayed in the allow list: yes, only the three allowed paths were written.
5. Stops: none; no overstep.
6. Looks: N/A, no UI.

## Decisions

- Every refusal exits 2 (one line on stderr), including the staged-paths refusal and the no-argument refusal; the brief
  only said "non-zero" for those two, so 2 is the one code the kit's board-gate script also uses for bad arguments.
- Batch: the brief's rule (folder after `docs/briefs/m17/`) needs a first argument that starts with that prefix,
  so a first argument outside it is refused (check 4b). This goes beyond the brief's list; c2 may replace it with
  path rules.
- After a refused `git add`, a staged mismatch, or a failed commit (hook), the script runs `git reset -q` so the
  index is not left staged for the next run.
- The staged-vs-arguments compare takes the arguments as given, sorted; a directory argument therefore refuses
  (the staged names are files, not the folder), and so does an argument whose file has no change.
- The test chmods its copy of the script (`chmod +x`) so the absolute-path case can execute it on Windows.
- The subfolder-copy case copies with `2>/dev/null` so the red run reports FAIL lines rather than a setup abort.

## Hand-over

Questions:
1. Directory arguments are refused by the name compare (`git add` adds the files under a folder, which do not match
   the folder name). Is that the intended behaviour for c2, or should folders be expanded to their files?
2. The script is committed as mode 100644 in the temp repo (the test's chmod does not reach the index on this Windows
   checkout). The kit calls it as `tools/commit-record.sh`, which needs the executable bit; should the owner set it
   (`git update-index --chmod=+x`) when the file is committed? This job may not run git writes, so I did not.
3. "origin refs unchanged" passes on the red run too (the script is absent, so nothing is pushed). It is kept because the
   brief asked for it; a stronger check would need a script that pushes, which is what the grep case guards.

Suggestions:
- c2 should decide whether `docs/briefs/m17/<batch>/` is the only prefix the core accepts, and where its refusal text lives.

## Commit message

rec1 c1: add tools/commit-record.sh and its test

Adds tools/commit-record.sh: commits exactly the named paths under docs/briefs/m17/<batch>/ as one record
commit, authored as devtestman187, message "m17 <batch>: batch records". It refuses the bash, absolute,
subfolder and GIT_INDEX_FILE/GIT_DIR/GIT_WORK_TREE call forms, refuses when anything is already staged,
and never pushes or uses -A/-f/--no-verify.
tools/tests/commit-record-test.sh runs 19 cases on throw-away repos (19 of 19 pass; red first with the
script absent). Path rules are left to c2.

## Status row

rec1 c1 done: tools/commit-record.sh core (call-form, staged and env checks; fixed identity and message; no push) with a 19-case temp-repo test green. Open: c2 path rules, and the executable bit of the committed script (100644 here).

## Delete

- none
