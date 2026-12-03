# kit1 ka: check.sh summary shows the play-test count, no home path in the logs (K-a, K-c); driver-kit.md (K-b)

## Summary

Done. The check.sh summary carries the static play-test count, and the Logs and FAIL texts name the newest `thumbparty-check-*` folder instead of a path. driver-kit.md documents both and fixes the preflight-UNKNOWN sentence (K-b).

Changed:
- `tools/tests/check-summary-test.sh` (new): six cases, (a) to (e), in the style of check-failfast-test.sh. Stubs dart and flutter, `CHECK_CACHE=0`, runs only `format` and `protocol`.
- `tools/check.sh`: new `systest_count` (grep -cE over `${CHECK_SYSTEST_DIR:-packages/party_host/test/systest}/*_test.dart`, summed; `count not available` when the folder is missing); both summary lines end with the count; the FAIL line reads `log: <suite>.log in the newest thumbparty-check-* folder under the system temp dir`; the header comment says so. The log folder does not move.
- `docs/driver-kit.md`: a bullet in section 4 (after the Progress bullet) about the count and the Logs text; the Refusals sentence now parks a job's STOP or UNKNOWN, and a preflight UNKNOWN row is a note; the REFUSALS column list is `| job | kind | total | counted | stop |`.

Test values computed:
- The real folder: `next_start_vote_test.dart` 2, every other `*_test.dart` 0, so the count is 2. The Grep tool's total of 3 included `systest_support.dart` (1), which the `*_test.dart` glob does not read.
- Case (b): a fixture with `test(` and `testWidgets(` prints `: 2.`; a missing folder prints `: count not available.`

Red run (before the check.sh change), all six cases FAIL:
```
FAIL (a) passing run: the last line ends with the count of packages/party_host/test/systest
FAIL (b) a folder with two test calls: the count is 2
FAIL (b) a missing folder: count not available
FAIL (c) failing run: the last line ends with the same count
FAIL (d) no line of a passing or failing run holds the temp folder, a timestamp or an absolute path
FAIL (e) the FAIL line names protocol.log; the summary says newest thumbparty-check-* folder
6 cases, 6 failed
```
Green run (after): `6 cases, 0 failed`.

## Decisions

- The summary puts the count after the Logs text with `. ` between them: `Logs: newest thumbparty-check-* folder under the system temp dir. Play tests (...): 2.`
- The count is written with the period the brief gives (`: <n>.`).
- `no log` was dropped from the REFUSALS column text along with the column; `UNKNOWN` stays.
- The new bullet sits in section 4, not 12.
- The sentence is at driver-kit.md line 67, not the brief's line 61 (same sentence).
- "plan1's verify counts of 3 and 30" is copied from the brief; I did not check those numbers.

## Self-check (review-rules part A)

1. Host setups: no host code touched; the change is shell and docs only. Test (a) runs the real folder.
2. Kept state: none. The count is computed per run and holds nothing; the temp folder is removed by the test's trap.
3. Combinations: the count is on both the passing and the failing summary line; test (c).
4. Folder and allow: only the four allowed files changed.
5. Stop rather than overstep: nothing needed a stop. See the questions for the files I did not touch.
6. Looks: no UI; N/A.

## Checks run

- `bash tools/tests/check-summary-test.sh`: red 6 FAIL, then 6 PASS (quoted above).
- `bash tools/tests/check-failfast-test.sh`: `RESULT: ok: 9 case(s) passed`.
- `bash tools/tests/process3-fix1-test.sh`: `RESULT: ok: 4 case(s) passed`.
- `tools/mine.sh`: `RESULT: ok: 0 file(s) formatted, 0 package(s) analyzed, 0 package(s) tested`. No Dart file changed, so dart analyze has nothing to check. The shell files were not run through a formatter (the repo has none for shell).
- Not run: tools/check.sh (the job says the runner runs it).

## Scripts that match `Logs:` or `log:` (file:line)

- `tools/check.sh:103` and `:258`, `:261`: changed here; the new text has no absolute path.
- `tools/coverage.sh:120`: its own FAIL line, prints its own log path; not check.sh output, unchanged.
- `tools/smoke.sh:171`, `:311`, `:474`: its own `Logs:` and `log:` lines, print smoke's paths; not check.sh output, unchanged.
- `tools/run-review.sh:147`: its own text, prints a log path; unchanged.
- `tools/tests/process3-fix1-test.sh:82-83`: a fake check.sh that prints `/tmp` paths; it stubs check.sh, so it is unaffected and still passes. Not in allow.

No script parses the new text.

## Hand-over

tip: unchanged (job not committed) | files: 4 (see Summary) | checks: summary test 6/6, failfast 9/9, process3 4/4, mine.sh ok | owner questions: see below.

## Questions

1. The brief says the Refusals sentence is at driver-kit.md:61; it is at :67. I edited the sentence, not the line number.
2. `tools/smoke.sh` and `tools/coverage.sh` print their own log paths in `Logs:` and `log:` lines. Should they get the same generic text? They are outside this job's allow list.
3. `tools/tests/process3-fix1-test.sh` stubs `Logs: /tmp`. Should its fake check.sh output follow the new text? It is outside allow.
4. The brief's "plan1 verify 3 vs 30" line is kept verbatim in driver-kit.md; I did not verify those numbers.

## Suggestions

- A test that asserts the live summary's count equals the static grep would catch a drift between check.sh and the verify scripts. Not added (the job names six cases only).

## Commit message — a draft: a subject line under 72 characters, a blank line, then at most 8 lines on what changed and why.

```
check.sh: summary shows the play-test count; logs name no home path

The summary's last line now ends with the static count of test( and
testWidgets( calls in packages/party_host/test/systest (CHECK_SYSTEST_DIR
for tests; "count not available" when the folder is missing). The Logs and
FAIL texts name the newest thumbparty-check-* folder, not a path, so the
output carries no home folder.
driver-kit.md documents the count and the log names, and says a preflight
UNKNOWN is a note, not a park (K-a, K-b, K-c).
tools/tests/check-summary-test.sh (new) checks the count, the missing
folder, a failing run and that no line holds a path or timestamp.
```

## Status row — one line for the milestone's STATUS.md: what is now done, and what is open.

kit1 ka: done. check.sh summary carries the static play-test count and the logs name the newest thumbparty-check-* folder (no home path); driver-kit.md updated; check-summary-test.sh green. Open: smoke.sh and coverage.sh still print their own log paths; process3-fix1-test.sh stubs /tmp paths (outside allow).

## Delete

- none
