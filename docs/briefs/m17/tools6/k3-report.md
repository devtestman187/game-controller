# k3 report: tools/fmt.sh refuses paths outside the worktree

## Summary

- NEW `tools/tests/fmt-test.sh`: 14 cases in a temp git repo (bad.dart inside, victim.dart outside in outdir).
  Red before fmt.sh existed: all 11 refusal cases and the good case FAIL with exit 127 (fmt.sh missing).
- NEW `tools/fmt.sh`: `tools/fmt.sh <path>...`. Checks every argument first; refuses with exit 2 and one stderr line
  `fmt.sh: refused '<arg>': <why>` for: no argument, empty, leading `-`, `/`, `\`, `~`, `<letter>:`, a backslash
  inside, a `..` segment, a missing path, a symlink (`[ -L ]`), and a folder or file whose folder resolves by
  `cd -P` / `pwd -P` outside the worktree (`git rev-parse --show-toplevel`, also through `pwd -P`). Otherwise runs
  `dart format "$@"` and passes its exit code through.
- Green run: `bash tools/tests/fmt-test.sh` prints PASS for 11 cases plus PASS good path; 2 SKIP lines (symlink
  cases, see Decisions). Run time not measured (no `time`, per the brief's limits).
- Not wired into flash.sh, check.sh or any allow list; no other tool changed; no .dart file changed.

## Decisions

- `dart format` is the last command, so its exit code is the script's exit code.
- Refusal text: `fmt.sh: refused '<arg>': <why>`; for no argument: `fmt.sh: refused: no path given`; for an empty
  argument the arg shows as `''`. The test matches on the argument text, so each refusal line names its argument.
- Symlink cases are SKIPped on this machine: `ln -s` in Git Bash made a copy (no real link), so `[ -L ]` never
  held in the test. The code for both (`[ -L "$arg" ]` and the `cd -P` outside check) is in fmt.sh but untested
  here. The outside-by-symlink case (`lnk/victim.dart`) needs a real symlink to run.
- Symlink and outside cases were only written as tests, not run; this is an open gap, not a pass.

## Checks

- `bash tools/tests/fmt-test.sh 2>&1 | tail -n 30` before fmt.sh: red (FAIL, exit 127 in every case).
- Same run after fmt.sh: PASS 12, SKIP 2 (symlink cases), FAIL 0.
- `tools/mine.sh 2>&1 | tail -n 40`: `RESULT: ok: 0 file(s) formatted, 0 package(s) analyzed, 0 package(s) tested`.
  mine.sh has no shell-test or shell-script step, so it proves nothing about fmt.sh or fmt-test.sh.
- `tools/check.sh format` is not run by me (the script runs it after the job).

## Self-check (review-rules part A)

1. Host setups: not applicable (no app code); fmt.sh runs from any worktree folder, tested from the temp repo root.
2. Kept state: none; the temp dir is removed by trap on exit (fmt-test.sh).
3. Combinations: not applicable.
4. Files: only the four allowed files changed.
5. Stopped: none.
6. Looks: not applicable (no UI).

## Questions

1. On this Git Bash, `ln -s` makes copies. Should the symlink cases run on a machine with
   `MSYS=winsymlinks:nativestrict`, or should the test use a Windows junction? Not decided here.
2. Should the outside-by-symlink guard also reject a `..`-free path whose folder is a junction? fmt.sh relies on
   `cd -P` for that; untested.

## Hand-over

- Files changed: `tools/fmt.sh` (new), `tools/tests/fmt-test.sh` (new), `docs/briefs/m17/tools6/k3-report.md` (new).
- Open: the two symlink cases are skipped here; they need a machine with real symlinks.

## Commit message — a draft

tools6 k3: tools/fmt.sh runs dart format only inside the worktree

Adds tools/fmt.sh, which refuses any path argument that is empty, starts with - / \ ~ or a drive letter,
holds a backslash or a .. segment, does not exist, is a symlink, or resolves outside the git worktree.
All arguments are checked before any formatting; a refusal exits 2 with one line naming the argument.
Adds tools/tests/fmt-test.sh: 11 refusal cases and a good case; the symlink cases SKIP where ln -s makes copies.
Not wired into flash.sh or any allow list.

## Status row

k3 done: tools/fmt.sh and tools/tests/fmt-test.sh (refusal and good cases green). Open: symlink and outside-by-symlink cases untested here (no real symlinks on this machine); fmt.sh not wired into any script.

## Delete

- none
