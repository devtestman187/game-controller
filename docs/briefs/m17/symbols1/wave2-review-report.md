# symbols1 wave 2 review: android and ios

## Summary

Verdict: **small fixes**
Counts: 0 must, 4 should, 4 could.
Top three:
1. `codemagic.yaml:185` swallows a failed dSYM zip with `|| true` and logs nothing, so a missing artifact is silent.
2. `release.yml:41` and `codemagic.yaml:178` cite a "Debug symbols" section in `docs/release.md` that does not exist.
3. `android-report.md:43` says the `tools/mine.sh` result is "below", but no result is recorded; Q1 (`android-report.md:47`) is already done in `release.yml:152,162`.

## Findings

- **should** codemagic.yaml:185 `|| true` discards a failed `zip` with no log line, so a missing `dSYMs-ios.zip` is silent (guidelines §2, swallowed errors) → on failure print a line, e.g. `|| echo "dSYM zip FAILED thumbparty-phone"`, and keep the build going.
- **should** .github/workflows/release.yml:41 and codemagic.yaml:178 point to "docs/release.md, Debug symbols"; `docs/release.md` has no such section (case-insensitive search for "debug symbol" finds nothing) → add the Debug symbols section to `docs/release.md` in the same change, or point the comments at where it really is.
- **should** docs/briefs/m17/symbols1/android-report.md:43 says `tools/mine.sh` runs "see result below" and :5 says it ran, but no result is recorded anywhere in the report → paste the actual result line, as ios-report.md:22 does, or drop the claim.
- **should** docs/briefs/m17/symbols1/android-report.md:47 lists Q1 (Play `if:` guards missing) as open, and :63 repeats it in the status row, but .github/workflows/release.yml:152 and :162 already carry `github.event_name != 'workflow_dispatch'` → mark Q1 answered and remove it from the status row.
- **could** docs/briefs/m17/symbols1/android-report.md:50 asks whether the android runner is Linux x86_64; .github/workflows/release.yml:45 is `runs-on: ubuntu-latest` → answer it in the report and drop it from the open list.
- **could** docs/briefs/m17/symbols1/ios-report.md:44 asks whether the `environment` anchor's `groups` was dropped; codemagic.yaml:25-26 sets only `firestore`, and the explicit list at :112-114 keeps `firestore` and `sentry` → answer "nothing dropped".
- **could** codemagic.yaml:188 hard-codes `2.46.0` in the download URL, while .github/workflows/release.yml:41 pins it once as `SENTRY_CLI_VERSION` → add a comment at :188 naming release.yml:41, so the two are bumped together (the FLUTTER_VERSION pin at codemagic.yaml:27 has the same two-place pattern).
- **could** docs/briefs/m17/symbols1/android.md:8 and ios.md:8 call `tools/tests/symbols-guard-test.sh` the job test, but that file is not in the tree, so the CI change has no automated check yet → keep the tests-first exemption only until test.md lands, and say so in the report.

## Decisions to confirm

- codemagic.yaml:180 `ignore_failure: true`: an iOS symbol upload failure does not fail the build until one real run proves it (SPEC open item). Accept, as SPEC says.
- .github/workflows/release.yml:118 and :135: the symbol uploads run on `workflow_dispatch` too, and before the Play steps, with no `continue-on-error`. A missing `SENTRY_AUTH_TOKEN` therefore fails the Android release before the Play upload. SPEC guards only the Play steps; confirm this is intended.
- The `|| true` at codemagic.yaml:185 is an unlisted choice (the reports list it as a question, not a decision); finding 1 covers it.
- sentry-cli downloads have no checksum (SPEC open item) in release.yml and codemagic.yaml:188; the `Darwin-universal` asset name is taken on trust.

Self-check lines checked against the diff: android-report self-check 4 (only the report written) holds, since the diff range touches only the two reports plus the runner-applied `release.yml` and `codemagic.yaml`. ios-report self-check 5 (no `ios-fallback.yml`, `.github/` or app code touched) holds for the same range.

## Could not check

- Whether release 2.46.0 publishes `sentry-cli-Linux-x86_64` and `sentry-cli-Darwin-universal` (no network use in a review).
- Whether the Codemagic `sentry` group and the GitHub `SENTRY_AUTH_TOKEN` secret exist (no dashboard access).
- `tools/sentry-upload.sh` against SPEC.md: not read (outside the brief's read list).
- The iOS `tools/mine.sh` result at ios-report.md:22: not re-run.
- `run-findings.md`: not in the folder, so no run evidence was checked.
- Whether `build/symbols` exists when the iOS zip step runs (depends on `flutter build ipa` output).

## Commit message

Review: symbols1 wave 2 (android, ios) findings

Read-only review of the android and ios CI patches and their reports.
Found 0 must, 4 should, 4 could. Nothing in code changed.
Main items: silent `|| true` on the dSYM zip (codemagic.yaml:185),
a dangling "Debug symbols" reference to docs/release.md, a missing
mine.sh result, and a stale open question (Play guards already in place).

## Status row

symbols1 wave 2 review: done (findings in wave2-review-report.md: 0 must, 4 should, 4 could); open: the four should fixes, and owner decisions on ignore_failure and dispatch uploads.

## Delete

- none
