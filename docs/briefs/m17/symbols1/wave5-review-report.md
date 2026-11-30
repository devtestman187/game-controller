# symbols1 wave5 (test) review: symbols-guard test

## Summary

Verdict: **small fixes**. Counts: must 2, should 2, could 3.

1. must: the mutation check (brief step 2) was never run, so case 1 has not been shown to FAIL.
2. must: test-report.md has no part A self-check (guidelines §11).
3. should: the Status row says the script is not in `tools/selftest.sh`, but that script runs every `tools/tests/*-test.sh`.

## Findings

- **must** tools/tests/symbols-guard-test.sh:53 Case 1 passes on the current files and its FAIL has never been shown (test-report.md:8 says "NOT RUN") → in a copy of release.yml, delete ` && github.event_name != 'workflow_dispatch'` from line 167, run the script on the copy, and record `FAIL 1` and exit 1 in the report.
- **must** docs/briefs/m17/symbols1/test-report.md:3 The report has no part A self-check (guidelines §11 requires one line per item A1–A6, each with its test or "not affected") → add the six lines.
- **should** docs/briefs/m17/symbols1/test-report.md:50 The Status row says the script "is not yet in tools/selftest.sh", but tools/selftest.sh:4 runs every `tools/tests/*-test.sh`, so it already runs → remove that open item here and the suggestion at test-report.md:35.
- **should** docs/briefs/m17/symbols1/test-report.md:6 "Tests-first: exempt" gives a reason G9 does not allow (the exemption is for a pure refactor or docs job), and the pin test passes on the current code by design → owner decides: accept the exemption in the brief record, or require the mutation proof from the first finding.
- **could** tools/tests/symbols-guard-test.sh:102 Case 10 finds `- firestore` and `- sentry` anywhere in the ios-testflight block, not under its `groups:` key (codemagic.yaml:111-114) → match them only between `groups:` and the next key.
- **could** tools/tests/symbols-guard-test.sh:89 Case 8 reads only lines containing `echo`, so a leak through `printf`, `tee` or `set -x` would pass; none exists today (codemagic.yaml:166 assigns the value, it does not print it) → also match those words.
- **could** tools/tests/symbols-guard-test.sh:81 Case 7 checks `symbols-test-` and `test event sent` anywhere in release.yml, not inside the step at release.yml:140-153 → scope the check to that step's lines.

## Decisions to confirm

- Tests-first exemption (test-report.md:6): the reason given (the guards came from earlier jobs) is not one of the G9 exemptions; owner to confirm.
- Case 2 matches the whole `if:` value exactly (symbols-guard-test.sh:61): the brief says "is startsWith(...)", so this follows it, but any reword of the tag condition fails the case; confirm.
- ios-fallback.yml is a fixed path, not an argument (symbols-guard-test.sh:16): the brief gives only `$1` and `$2`, so case 11 cannot be mutation-tested through an argument; confirm.

## Could not check

- The mutation run: my attempt to write a mutated copy and run the script was denied by the shell permission layer, as the worker's was, so case 1's FAIL is not seen by me either.
- docs/briefs/m17/symbols1/run-findings.md does not exist, so there were no run findings to read.
- `check: format`: no formatter was run on the shell script; not checked.
- Sentry CLI 2.46.0 existence and the download URLs: no network; not checked.

## Commit message — a draft

review: wave5 test job (symbols-guard-test.sh), findings only

Review of acf910d2 against test.md and the guidelines; no code changed.
Two must findings: the mutation check (remove the phone Play guard, expect
case 1 FAIL) was never run, and test-report.md has no part A self-check.
Two should: the Status row wrongly says selftest.sh needs the script (it
globs tools/tests/*-test.sh), and the tests-first exemption is not a G9 reason.
Three could items: cases 7, 8 and 10 match more loosely than their wording.

Co-Authored-By: Claude Haiku 5.5 <noreply@anthropic.com>

## Status row

symbols1 wave5 (test) review: done, verdict small fixes (2 must, 2 should, 3 could); open: the case 1 mutation run (not seen by me or the worker), the part A self-check in test-report.md, the selftest note in its Status row, and the owner's call on the tests-first exemption.

## Delete

- none
