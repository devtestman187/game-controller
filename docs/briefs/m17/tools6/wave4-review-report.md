# tools6 wave 4 review: k14b (outside path counts, rule 6)

## Summary

Verdict: small fixes
Counts: must 0, should 3, could 1 (read-only review; no code run, no test run)
1. docs/briefs/m17/guards1/refusals-rules.md:22 still says a `..` climb below 0 is STOP, which contradicts the COUNTED rule on the same line.
2. tools/refusals_files.dart:40 has an untested branch: with no --tree an outside path must stay STOP; every test passes --tree.
3. tools/tests/refusals-test.sh:110 has no test for an outside path that also fails another rule (`sed -i ... /etc/hosts`).

Scope check: `git diff --stat` shows 7 files, all inside allow:. refusals.dart and refusals_parse.dart are unchanged. The four flipped cases in refusals-test.sh stop for no other reason. Brief items 1, 2, 4, 5, 6 and 7 are done; items 3 and 4 are done with departures (see Decisions).

## Findings

- **should** docs/briefs/m17/guards1/refusals-rules.md:22 The rule says "going below 0 is STOP" for a `..` climb, while the same sentence now says a `..` climb below 0 is COUNTED → state that a path climb below 0 is COUNTED as an outside path, and only `cd ..` at depth 0 stays STOP.
- **should** tools/refusals_files.dart:40 The `checker._tree == null` branch of `_isOutsideTree` is never run by a test (`run()` in tools/tests/refusals-read-test.sh:25 always passes `--tree`), so an absolute outside path with no tree could turn COUNTED unnoticed → add one case in its own block after tools/tests/refusals-read-test.sh:62 that runs without `--tree` and expects STOP for `cat /etc/hosts`.
- **should** tools/tests/refusals-test.sh:110 No case covers an outside path together with another STOP reason, which the job's own self-check (A.3) names as the combination to check → add `denial stop-sed-i-outside-path STOP 'sed -i s/a/b/ /etc/hosts'` after line 110.
- **could** tools/tests/refusals-read-test.sh:50 Brief item 3 asked for the loop case `for f in /etc/passwd; do cat $f; done` among the Bash denials; the job did not add it, and the report's "no test added" does not mention tools/tests/refusals-test.sh:122, which already pins it as STOP → add the STOP line here with its loop-header reason, or name refusals-test.sh:122 in the report.

## Decisions to confirm

- `cat $HOME/x` is STOP, not COUNTED as the brief asked: rule 8 (refusals-rules.md:25) stops a `$` word before its path is judged. The report asks for this; I agree with it (tools/tests/refusals-read-test.sh:51).
- `for f in /etc/passwd; do cat $f; done` stays STOP, not COUNTED as the brief asked: the loop header is checked by `_loopHeader` in tools/refusals_parse.dart:68, which is outside allow:. Refusals-rules.md:22 already says so; the brief does not (tools/tests/refusals-test.sh:122).
- An outside `cd` stays STOP, not COUNTED as the brief's wording suggests: tools/refusals_parse.dart:344 and :352, outside allow:.
- With no `--tree`, an absolute outside path stays STOP (tools/refusals_files.dart:40). The report describes this in the file list but does not list it as a decision.
- The four flipped cases were chosen by content because the brief's line numbers did not match. I checked tools/tests/refusals-test.sh:80-190: every other outside-path STOP is pinned by another rule (options, redirect, `$`, loop header, `xargs` inner write, `git --out`).

## Could not check

- Test results: not run here. The job's RESULT lines (read test 20/20, runner 30/30) and the "not measured" timings are unverified by me.
- tools/tests/refusals-test.sh lines 1-79 and 190 onward: I grepped them for outside-path STOP expectations (none found), but did not check their PASS/FAIL state; the report also saw only the last 30 lines.
- tools/refusals_files.dart:40, `a.startsWith(r'$')`: whether this branch can be reached depends on rule 8 ordering in tools/refusals_parse.dart, which I did not read.
- Lines of tools/refusals_files.dart: 180 (under the 300 target). Function lengths: `_checkOperands` and `_isOutsideTree` are short; no lines over 120 columns in the three test/code files (grep).
- docs/briefs/m17/tools6/run-findings.md has no entry about k14b.
- The report's `wc -l` check of expected-syn-stop.txt: it gives 55 lines and COUNTED on lines 27, 29, 30, 31, 50, 51, 52, 53 (confirmed by grep).

## Commit message — a draft: a subject line under 72 characters, a blank line, then at most 8 lines on what changed and why.

tools6 wave4 review: k14b findings, no code change

Review of k14b (outside path counts, rule 6) against its brief and the
coding and review rules. Verdict: small fixes. No code changed here.
Findings: a stale "going below 0 is STOP" sentence in refusals-rules.md:22;
no test for the no-tree branch of _isOutsideTree; no test for an outside
path combined with sed -i. Decisions open: $HOME and loop-header paths
stay STOP, outside cd stays STOP.

## Status row — one line for the milestone's STATUS.md: what is now done, and what is open.

tools6 wave 4 review of k14b: done, verdict small fixes (0 must, 3 should, 1 could); open: the stale refusals-rules.md:22 sentence, the no-tree and sed -i test gaps, and the owner decisions on $HOME, loop-header and outside-cd paths.

## Delete

- none
