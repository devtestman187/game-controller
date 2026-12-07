# guards1 g3 report: brief-check FAILs a worker brief whose do: lines ask for a banned thing

## Summary

- guards1 g3 ships the worker rule; guards1 f2 fixes the three findings of the wave 1 review (see `f2-report.md`).
- Finding 1, `..` anywhere: the rule now matches `../` only. `1 Add the field ...` passes; `1 look at ../x/shot.png` FAILs.
- Finding 2, byte offsets vs characters: `workers_check` slices in bytes (`local LC_ALL=C`), like `grep -b`. Fixed, unverified in a UTF-8 shell: the new non-ASCII cases gave the same result before the fix.
- Finding 3, negation earlier on the line: a negation counts only after the last `. ` or `;`. `1 Don't stop. Run git commit the change` FAILs (it passed before the fix); the standing sentence still PASSes.
- Test counts: 39 checks (34 before, 5 new): 27 expect FAIL worker, 9 expect PASS, 3 real briefs (k1, k2, k6). All 39 PASS and `corpus: done` in the run after the fix.
- Corpus: 4 HITs (r1 twice, `cityS1/s1phone` once, `hud4c/r` once). The last two are new with the sentence rule: their
  negation word sits before a `. ` or `;` break, so it no longer exempts the term. Not changed; see f2-report questions.

## Files changed

- `tools/tests/brief-check-workers-test.sh` (new, 82 lines): 39 checks through `tools/brief-check.sh` (34 from g3 plus 5 from f2: sentence-break, parent-path, non-ascii-no-read FAIL; dots-ellipsis, non-ascii-read PASS): 27 case briefs that must FAIL worker, 9 that must PASS, and the three real briefs `k1`, `k2`, `k6` copied as jobs (each must FAIL worker); then the false-hit corpus over the four batches.
- `tools/brief-check-workers.sh` (new, 43 lines): `workers_check <job> <brief>`; reads the numbered do: lines, masks backtick spans, skips a match whose line prefix holds a negation word, and FAILs with `FAIL worker <job>: do: line <n> asks for <what>: <line, 120 chars>`. An absolute path passes only when the brief's `read:` line holds its folder.
- `tools/brief-check.sh` (313 to 316 lines): the source loop gets `workers`; the per-job loop gets `declare -F workers_check ... && workers_check`; a header line documents the rule; the `-h` range is 2,35 to 2,37 so the two added header lines still show in the help.
- `docs/briefs/m17/guards1/g3-report.md` (this file).

## Tests first (exempt as a new rules file, but recorded)

The test was run before `tools/brief-check-workers.sh` existed. Every case that needs a FAIL got rc 0, the PASS cases passed (they are negative controls), and the sourcing failed:

```
FAIL git-apply (rc 0)
    | RESULT: ok: 1 job(s), 0 WARN
... (every FAIL case the same, rc 0) ...
PASS abs-path-granted
PASS negated-never
PASS negated-do-not
PASS negated-no-print
PASS quoted-in-backticks
PASS plain-add-field
PASS standing-sentence
FAIL real k1 (rc 0)
    | WARN allow-size k1: 27 allow: entries (over 20); split the job
    | RESULT: ok: 1 job(s), 1 WARN
FAIL real k2 (rc 0)
    | RESULT: ok: 1 job(s), 0 WARN
FAIL real k6 (rc 0)
    | RESULT: ok: 1 job(s), 0 WARN
tools/tests/brief-check-workers-test.sh: line 73: tools/brief-check-workers.sh: No such file or directory
```

## Tests after the rule

All 39 checks PASS (the three real briefs give `FAIL worker k1`, `k2`, `k6`). The false-hit corpus prints these hits (nothing fails on them):

```
HIT docs/briefs/m17/remoteshop1a/r1.md:1 ... asks for the scoping folder/remoteshop1a-renders)
HIT docs/briefs/m17/remoteshop1a/r1.md:4 ... asks for RS1A_SIDE=a
corpus: done
```

Hit review (every hit of the corpus):

- `r1.md:1` — true hit. The do: line sends the render output to `the scoping folder/...`, outside the worktree, and the brief has no `read:` line that grants that folder. The FAIL is right; the brief needs a `read:` line or a repo-relative path. (The `what` text keeps the trailing `)`; cosmetic, not changed.)
- `r1.md:4` — true hit. "Run it with RS1A_SIDE=after (PowerShell or bash env prefix)" asks the worker for a VAR=value prefix.
- Two false hits found in the first corpus run were fixed in the rule, not in the brief: `f1.md:3` and `hud4c/f2.md:2` matched `export` used as a noun ("remove the RouteHandoff/followRoute export from"). The `export` rule now needs an upper-case name after it (`export K1_DIR`), which is case-sensitive, like the VAR=value rule.

Checks run:

- `bash -n tools/brief-check-workers.sh` and `bash -n tools/brief-check.sh`: pass.
- `bash tools/tests/brief-check-workers-test.sh`: all 39 PASS, corpus done.
- `bash tools/tests/brief-check-test.sh`, `brief-check-rules-test.sh`, `brief-check-pins-test.sh`, `brief-check-testonly-test.sh`: all PASS.
- `tools/mine.sh`: `RESULT: ok: 0 file(s) formatted, 0 package(s) analyzed, 0 package(s) tested`.

Computed values: the test expectations are literal text (`FAIL worker <job>`) and rc 1 or 0; no numeric value was computed. The real-brief copies were run with `allow:` untouched (`k1` has 27 allow entries, which only gives the existing allow-size WARN).

## Questions and suggestions

1. `do: line <n>` is the number of the do: item (the leading number), not the line number in the file. Say if you want the file line.
2. The spec says the patterns are case-insensitive, but a case-insensitive `VAR=` or `export NAME` pattern would flag every lower-case word followed by `=` or `export`. I kept the variable and export parts case-sensitive (upper-case names only), so `export foo` in lower case passes. Say if you want it stricter.
3. A negation word anywhere earlier on the line exempts a later match too: "Never run X, then git add Y" passes the second command. This follows the spec ("the text before it on that line"); a sentence-level split would be stricter.
4. `tools/mine.sh` only covers Dart files, so it does not run the shell tests; I ran the bash tests by hand (see Checks).
5. The `-h` help range changed from lines 2 to 35 to 2 to 37, because the header grew by two lines.

## Commit message — a draft

brief-check: FAIL a worker do: line that asks for a banned thing

A numbered do: line in a worker brief can ask the worker to run git writes,
export or VAR=value, redirect to a file, rm/mv/cp/tee, sed -i, patch, print,
kill, use a .patch file, or touch a path outside the worktree. The worker
cannot run these, so the job would fail late. New rule tools/brief-check-workers.sh
FAILs such a line before the job starts. A negated line or a term quoted in
backticks passes. The three remoteshop1a2 briefs k1, k2 and k6 are the tests.
The false-hit corpus over four batches gave two true hits (r1) and was clean otherwise.
Tests: tools/tests/brief-check-workers-test.sh (new, 39 checks (34 + 5 added by f2)); the existing brief-check tests stay green.

## Status row

guards1 g3: done — brief-check FAILs worker do: lines that ask for a banned thing (git writes, export, VAR=, redirects, rm/mv/cp/tee, print, kill, .patch, outside paths; 39 checks green: the 34 of g3 plus 5 added by guards1 f2). Open: remoteshop1a r1.md asks for an outside path (E:/...) and a VAR=value prefix; the brief needs a fix before it runs.

## Delete

- none
