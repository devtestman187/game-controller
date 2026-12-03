## Summary

verdict: small fixes
counts: must 2 · should 3 · could 1
1. The committed `tools/commit-record.sh` is mode 100644, so the call the brief and allow rule name (`tools/commit-record.sh`) cannot run; the test's `chmod +x` hides it.
2. "origin refs unchanged" passes with the script absent (the red run has 1 of 19 PASS); it guards nothing on the old code.
3. Only the first argument is checked against `docs/briefs/m17/<batch>/`; later arguments and `..` segments pass, so the commit can hold files outside the batch.

## Findings

- **must** tools/commit-record.sh:1 The committed mode is 100644 (`git show --summary 2035f88e`: `create mode 100644 tools/commit-record.sh`), so `tools/commit-record.sh <path>` fails with Permission denied; the test's `chmod +x` on its copy (tools/tests/commit-record-test.sh:29) hides this → set the index mode to 100755 in a separate git write by the owner (`git update-index --chmod=+x tools/commit-record.sh`) and add a test that checks `git ls-files -s` mode is 100755.
- **must** tools/tests/commit-record-test.sh:78 "origin refs unchanged after a run" passes when tools/commit-record.sh is absent (the c1 report's own red run counts it as the one PASS) → gate it with `[ -f "$SCRIPT" ]` as the grep case at lines 79-81 does, so it fails on the old code.
- **should** tools/commit-record.sh:19-23 Only `$1` is checked against `docs/briefs/m17/<batch>/`; `$2` onward go to `git add` unchecked (`docs/briefs/m17/b1/x.md README.md` commits README.md), and `docs/briefs/m17/b1/../../../../notes.txt` passes the `?*/?*` glob → check every argument with a loop that refuses any `..` segment, and add a test case with a second argument outside the folder.
- **should** docs/briefs/m17/rec1/c1-report.md:33 Self-check 2 says "Each test case uses a fresh mktemp -d", but the test makes one `mktemp -d` for all cases (tools/tests/commit-record-test.sh:9-10) and each case is a subfolder of it → reword to "each case has its own repo under one mktemp -d tree, removed by trap".
- **should** docs/briefs/m17/rec1/c1-report.md:73 The commit message says the core "refuses the bash ... call forms", but a relative `bash tools/commit-record.sh` passes check 1 (tools/commit-record.sh:4-5 says so and no test covers it) → in the message say only the absolute `bash <path>` form is refused, and name the limit.
- **could** tools/tests/commit-record-test.sh:121 The `2>/dev/null` covers only `chmod`, not `cp`; the decision at c1-report.md:51 says the copy is silenced, which is false → move the redirect onto the `cp`.

## Decisions to confirm

- Exit 2 for every refusal (c1-report.md:41): the brief said "non-zero" only for the staged and no-argument cases; 2 is a reasonable choice but it is not what the brief asked for.
- Prefix check on the first argument only (tools/commit-record.sh:19-23): this goes beyond the brief's list and is half a check; see the should finding above.
- `git reset -q` after a refused `git add`, a mismatch or a hook failure (tools/commit-record.sh:32, 38, 44): safe because the staged check at line 26 ran first, but Claude should know the index is reset by the script.
- Directory arguments are refused by the name compare (c1-report.md:48): intended per the report; c2 should decide whether folders expand.

## Could not check

- Green run `19 of 19` and the red `FAIL happy path exits 0` line: docs/briefs/m17/rec1/run.log holds no test output (only lines 16 and 18 mention commit-record); I did not run the test (read-only job).
- `tools/mine.sh` result in c1-report.md:27: not in run.log, not re-run.
- `not read: docs/briefs/m17/rec1/run-findings.md` (the file does not exist; the Read returned "File does not exist").
- A `git ls-tree` call on the two new files was refused with "requires approval"; I did not retry it, and used `git show --summary` for the mode instead.
- The subfolder and GIT_* cases were checked by reading the test and script only, not by running them.
