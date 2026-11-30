# symbols1 wave 4 review: report

## Summary

Verdict: small fixes. Counts: 0 must, 4 should, 2 could.

Top three:
1. docs/release.md:107 still says the test-event step is there only "when it is in release.yml"; it is at release.yml:140-153, so the hedge is wrong.
2. docs-report.md:11 and :47 say the test-event step is not in release.yml; that was true before 94164daf and is false now.
3. testevent.md:8 names tools/tests/symbols-guard-test.sh as the job test; the file does not exist, so no test covers the step yet.

## Findings

- **should** docs/release.md:107 "when it is in release.yml" hedges a step that is present at release.yml:140-153 → state it as present and drop the conditional.
- **should** docs/briefs/m17/symbols1/docs-report.md:11 says the test-event step is not in release.yml; release.yml:140 has it → correct the Decision and the status row at :47 to say it is in release.yml.
- **should** docs/release.md:107 says a manual run "sends one test event per project", but the step sits in the `android` job after the Android TV upload (release.yml:140), so it sends nothing if the Android job fails before it → say the step runs in the Android job, after the uploads.
- **should** docs/briefs/m17/symbols1/testevent.md:8 names tools/tests/symbols-guard-test.sh as the job test; the file is absent from tools/tests, so the step has no automated check (the guard is in the test.md job, not in this range) → say in the status row that the test is pending in the test job, or add it there.
- **could** docs/briefs/m17/symbols1/docs-report.md:8 cites "`tools/mine.sh` (see the run result below)", but the report has no run result → add the mine.sh result or drop the reference.
- **could** docs/briefs/m17/symbols1/testevent-report.md:22 says mine.sh "is run after this report is written (see Hand-over)", but Hand-over (lines 36-40) does not mention it → state the result in Hand-over.

## Decisions to confirm

- release.yml:143-144 reads the DSNs from repo `vars`, not secrets, and the step runs on a dispatch from any branch → owner to confirm test events may go to the production projects on any manual run.
- release.yml:148 exits 1 when a DSN var is empty, which fails a manual run → confirm that is wanted, not a silent skip.
- The symbol uploads (release.yml:118-139, 232-237) are not guarded against workflow_dispatch, and docs/release.md says nothing about it → docs-report Q4; owner to decide whether a manual run should upload symbols.
- codemagic.yaml:180 `ignore_failure: true` is a deliberate hole in the fail-loud rule, stated as UNPROVEN in the docs → owner to confirm it stays until the first real iOS build.

## Could not check

- `--dist` on `sentry-cli send-event` in the pinned 2.46.0 (release.yml:152): cannot run the CLI here; testevent-report.md Q1 is still open.
- docs/briefs/m17/symbols1/run-findings.md does not exist, so there is no runner evidence on "passes on the old code".
- The guard test (tools/tests/symbols-guard-test.sh) is not in this range; the test.md job owns it.
- codemagic.yaml lines 176-200 were read only by grep, not whole; the docs claim about the iOS log lines is checked against the script, not against that step's body.
- The `sentry` group marked secure (codemagic.yaml:111-114) is taken from a comment; the Codemagic UI was not checked.

## Commit message — a draft

Review wave 4 of symbols1 (testevent and docs)

Read-only review of the test-event patch and the release.md debug symbols
section against the guidelines, the review rules and their briefs. Findings
go to Claude: the release.md "when it is in release.yml" hedge, the stale
docs-report status row, and the missing guard test for the manual step.
No code or document changed except this report.

## Status row

symbols1 wave4 review: findings written (small fixes: 4 should, 2 could); open: the release.md hedge and docs-report status row, the send-event --dist check, the guard test (test job), owner decisions on manual-run symbol uploads and ignore_failure.

## Delete

- none
