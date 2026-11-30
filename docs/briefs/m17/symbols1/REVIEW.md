# symbols1: review of the whole run (read-only)

## Summary

Verdict: **one fix batch**. Counts: must 1 · should 8 · could 8. Hand-fixes: none (run.log has no `HAND-FIX` line). Unverified fixes: none as fixes; the Play guard (44662693) is unproven until the owner's manual run. No STATUS.md, run-findings.md or REVIEW-VERDICTS.md exists, so nothing was verdicted and no run findings were carried.

Five that matter most:
1. must: the Play-guard case (symbols-guard-test.sh case 1) has never been shown to FAIL; the mutation run is still undone. [closed: mutation run done by the driver, case 1 FAILs on the mutated copy, REPORT.md]
2. should: sentry-upload.sh:34 ignores a failing `find` inside `$(( ))`, so a short count still prints `upload ok` (contradicts the "fails loudly" claim).
3. should: codemagic.yaml:185 `|| true` silently drops a failed dSYM zip.
4. should: manual runs still upload symbols and send test events to the production Sentry projects (release.yml:118, :135, :140, :232); only Play is guarded. Owner decision, and docs/release.md:107 says nothing about it.
5. should: docs/release.md:107 still hedges "when it is in release.yml", but the step is there (release.yml:140).

Carried over and dropped (checked against the final code): the sentry-upload.sh header claim is now true (release.yml calls it); the release.yml:41 docs anchor now exists (docs/release.md "### 9. Debug symbols"); the Android Play-guard question is answered by 44662693; the test-event step is now in release.yml. The wave1 claim that case (f) passes on a missing script is wrong: `run` appends every case's output to `$seen` (sentry-upload-test.sh:50), so the check is not vacuous.

Fix sizing (no finding is pinned by controller_app/phone tests, so none gets `phone`): job A = sentry-upload.sh + sentry-upload-test.sh (findings 2, 11, 12); job B1 = mutation run in test-report.md (1); job B2 = symbols-guard-test.sh (13, 14, 15); job C = codemagic.yaml + release.yml header (3, 16, 17); job D1 = docs/release.md (4); job D2 = the three reports (5, 6, 7). Finding 8 and 9 need owner decisions first.

## Findings

- **must** tools/tests/symbols-guard-test.sh:51-56 case 1 has never been shown to FAIL: test-report.md:8 says the mutation was NOT RUN (the attempts were denied) → in a temp copy of release.yml delete ` && github.event_name != 'workflow_dispatch'` from the phone Play `if:` (release.yml:166 area), run `bash tools/tests/symbols-guard-test.sh <copy> codemagic.yaml`, expect `FAIL 1` and exit 1, and record that in test-report.md (from: test; wave5). [closed: mutation run done by the driver, case 1 FAILs, exit 1]
- **should** tools/sentry-upload.sh:34 `files=$((files + $(find "$path" -type f | wc -l)))` ignores a failing `find` (pipefail does not reach inside `$(( ))`), so a short count still prints `upload ok` → take the count in its own statement, `n="$(… | wc -l)" || { echo "upload FAILED $project: count"; exit 1; }`, and add a test with an unreadable dir (from: script; wave1-script; script-report.md:47 says it "still fails loudly", which the code does not do). Verified by reading bash semantics, not run.
- **should** codemagic.yaml:185 `(cd build/ios/archive/Runner.xcarchive && zip -qr … dSYMs) || true` drops a failed zip with no log line → print a line on failure and keep the build going, e.g. `|| echo "dSYM zip FAILED thumbparty-phone"` (from: ios; wave2).
- **should** docs/release.md:107 "when it is in release.yml" hedges a step that is present at release.yml:140; the same line says a manual run "sends one test event per project" but the step sits in the android job after the uploads → state the step as present and say it runs in the Android job after the uploads (from: docs, testevent; wave4).
- **should** docs/briefs/m17/symbols1/test-report.md:50 (and :35) says the guard test is "not yet in tools/selftest.sh", but tools/selftest.sh:116 runs every `tools/tests/*-test.sh` → remove that open item; script-report.md:52 and :76 make the same wrong claim about sentry-upload-test.sh (from: test, script; wave5).
- **should** docs/briefs/m17/symbols1/test-report.md:3 has no review-rules part A self-check (guidelines §11) → add lines A1 to A6, each with its test or "not affected" (from: test; wave5).
- **should** docs/briefs/m17/symbols1/windows-report.md:3 has no part A self-check → add lines A1 to A6 (from: windows; wave3).
- **should** across jobs: manual runs still upload Android symbols (release.yml:118, :135), the Windows symbols (release.yml:232) and send the test events (release.yml:140) to the production `thumbparty-phone` and `thumbparty-tv` projects; only the two Play steps (release.yml:166, :176) skip on workflow_dispatch, and docs/release.md:107 mentions only Play → owner decides; either guard these steps the same way or document that a manual run sends to production Sentry (from: across jobs; android Q2, windows Q3, docs Q4, wave3, wave4).
- **should** across jobs: commit messages disagree with content: e8ad919b "Document Windows TV symbol upload plan" changes release.yml (+15) and its report says no CI file changed; 57b14886 "Summarise … (draft, not committed)" commits release.yml (+21); 5200bde3 "Report: … patch summary" commits codemagic.yaml (+26) → the history does not show which commits change CI; do not rewrite history, record it in the milestone status (from: across jobs; wave3).
- **could** tools/tests/sentry-upload-test.sh:42 `unset SENTRY_ORG` and no case sets it, so the override at tools/sentry-upload.sh:27 is untested → add a case with `SENTRY_ORG=other-org` expecting `--org other-org` in the fake's log (from: script; wave1).
- **could** tools/sentry-upload.sh:14-17 the project-only usage branch is untested, and case g (sentry-upload-test.sh:127-130) still passes with the usage check removed (set -u fails first) → add `run thumbparty-phone` expecting exit 1 and no call, and assert the usage text on stderr (from: script; wave1).
- **could** tools/tests/symbols-guard-test.sh:102-103 case 10 matches `- firestore` and `- sentry` anywhere in the ios-testflight block, not under `groups:` (codemagic.yaml:111-114) → match only between `groups:` and the next key (from: test; wave5).
- **could** tools/tests/symbols-guard-test.sh:80-83 case 7 checks `symbols-test-` and `test event sent` anywhere in release.yml, not inside the step at release.yml:140 → scope the check to that step (from: test; wave5).
- **could** tools/tests/symbols-guard-test.sh:89 case 8 reads only lines containing `echo`, so a leak through `printf`, `tee` or `set -x` would pass; none exists today → also match those words (from: test; wave5).
- **could** codemagic.yaml:188 hard-codes `2.46.0` in the download URL, while release.yml:41 pins `SENTRY_CLI_VERSION` → add a comment naming release.yml:41 so the two are bumped together (from: ios; wave2).
- **could** .github/workflows/release.yml:1-3 the header says "Store builds for every tag" and does not say a manual run skips both Play uploads → add one line with the reason (from: guard; wave1).
- **could** tools/tests/symbols-guard-test.sh:61 the check matches the reviewed text exactly (e.g. case 2 compares the whole `if:`); a harmless reword fails the case → keep, but say so in the test header (from: test; wave5 decision).

## Open questions

1. Has the owner's manual `workflow_dispatch` run proven the Play skip (guard) and the test event? Suggested: run once before the first tag; until then the Play guard is unproven.
2. Should manual runs upload symbols and send test events to the production Sentry projects (finding 8)? Suggested: skip both on workflow_dispatch like the Play steps, or document the behaviour in docs/release.md.
3. Is the sentry-cli download without a checksum (release.yml Linux and Windows steps, codemagic.yaml:188) acceptable for the first run? Suggested: accept now (SPEC open item), pin a checksum later.
4. Keep `ignore_failure: true` on the iOS upload (codemagic.yaml:180) until one real build shows `upload ok`? Suggested: yes.
5. On the Windows runner, does `find` in the `shell: bash` upload resolve to Git's find and not Windows find.exe (windows Q5)? Suggested: yes, Git Bash puts /usr/bin first; confirm in the first run.
6. Does `sentry-cli send-event` accept `--dist` in 2.46.0 (release.yml:152; testevent Q1)? Suggested: check the 2.46.0 help text before the manual run.
7. Is the test-event DSN as a repository variable acceptable for any-branch manual runs (testevent Q3)? Suggested: keep only if the owner accepts test events reaching production projects; otherwise move it to a protected environment.
8. Accept the tests-first exemption for the test job (test-report.md:6)? G9 allows exemption only for a pure refactor or docs job. Suggested: accept only together with the finding-1 mutation proof.
9. Should the sentry-cli stdout be hidden so the CI log shows only `upload ok` (script-report Q1)? Suggested: keep it, for debugging; the SPEC wording is ambiguous.
10. Should the Windows log be checked for `.pdb` files on the first tag (docs Q2)? Suggested: yes.
11. The iOS job's assumption that `$CM_BUILD_DIR` is the repo root (ios Q3) was not checked against the rest of codemagic.yaml. Suggested: confirm against an earlier step.

Answered and not carried: guard Q1 (the test job created tools/tests/symbols-guard-test.sh); android Q1 (44662693); android Q4 (release.yml:45 is ubuntu-latest); ios Q5 (codemagic.yaml keeps `firestore` in the anchor and both groups in the explicit list); testevent Q2 (the step sits in the android job, after the Android upload); testevent Q4 (the install step at release.yml:98 is in the same job); docs Q1 (the step name matches codemagic.yaml).

## Numbers against targets

- sentry-upload-test.sh: 22 cases in the file (a 4, b 3, c 3, d 3, e 6, f 1, g 2), matching the report's 22 of 22; not re-run here.
- symbols-guard-test.sh: 11 cases, matching the report's 11 PASS; not re-run here.
- Mutation proof for the Play guard: 0 of 1 run (target: case 1 FAIL on a mutated copy).
- Sizes: release.yml 265 lines (under 300), codemagic.yaml 206, docs/release.md 141, tools/sentry-upload.sh 47, sentry-upload-test.sh 134 and symbols-guard-test.sh 127 (test limit 500).
- docs/release.md section 9 is lines 93-118, which is 26 lines; the docs report says 25 (limit 35). Within the limit.
- No STATUS.md target numbers exist in this folder.

## Could not check

- Nothing was run here: the two test scripts, the mutation, actionlint and the Sentry CLI were not run; the counts above come from reading the files.
- `find` behaviour in bash (finding 2) and the Windows `find` (question 5) come from reading, not from a run.
- sentry-cli 2.46.0, its asset names and `--dist` support: no network, not checked.
- codemagic.yaml outside the run's hunks was not read in full (only the diff and grep lines).
- The runner-applied commits (44662693, 57b14886, 5200bde3, e8ad919b, 94164daf, 53fc6582) were checked by `git log --stat` and run.log only.
- STOP.md (untracked) and the per-job flash-<job>.log files were not read, as they are outside this review's read list.

## Commit message — a draft

Review of the symbols1 run: findings only, no code change

Read-only review of the whole run (bee21974..a277c854) against the coding
guidelines and review rules. Verdict: one fix batch. Must: the Play guard
test case 1 has never been shown to fail on a mutated copy. Should: a
failing find is swallowed in sentry-upload.sh, the iOS dSYM zip failure is
silent, docs/release.md still hedges the test-event step, two reports lack
part A, and two reports say selftest.sh lacks the new test. Owner decisions:
manual runs upload to production Sentry.

## Status row

symbols1 run review: done, verdict one fix batch (1 must, 8 should, 8 could); open: the Play-guard mutation proof, the find and dSYM-zip silent failures, the docs hedge, the manual-run Sentry decision, and the owner's manual run.

## Delete

- none
