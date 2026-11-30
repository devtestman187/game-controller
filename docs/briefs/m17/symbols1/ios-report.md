# symbols1 iOS: report (report-only job)

## Summary

Report only: no file other than this report was changed. Read ios.md, COMMON.md, SPEC.md and ci-ios.patch.

Patch summary (ci-ios.patch, codemagic.yaml, UNPROVEN):

1. `ios-testflight` groups: now lists `firestore` and `sentry` explicitly under `environment:`, because a YAML merge would replace a list and drop one of them.
2. `flutter build ipa` gets `--split-debug-info=build/symbols/ios`, so Dart symbols land in `build/symbols/ios`.
3. New step "Upload debug symbols to Sentry (UNPROVEN)" with `ignore_failure: true`, so a failed upload does not fail the build.
4. It zips `build/ios/archive/Runner.xcarchive/dSYMs` to `build/symbols/dSYMs-ios.zip`. Skipped when there are no dSYMs; zip errors are swallowed by `|| true`.
5. It downloads sentry-cli 2.46.0 (`Darwin-universal`) from the official getsentry GitHub release into `$HOME/sentry-bin`. No checksum (SPEC open item).
6. It runs `bash ../tools/sentry-upload.sh thumbparty-phone build/symbols/ios build/ios/archive/Runner.xcarchive/dSYMs` with that directory first on PATH. The script drops missing paths and fails on 0 files.
7. Secrets and vars read: `SENTRY_AUTH_TOKEN`, from the Codemagic `sentry` group only (secure). No DSN. Plain variables: `$CM_BUILD_DIR`, `$HOME`. Script defaults: org `thumbparty`, CLI `sentry-cli`.
8. Artifacts: `controller_app/build/symbols/ios/*` and `controller_app/build/symbols/dSYMs-ios.zip` are added next to the existing `.ipa`.
9. Exit: success exits 0. Failure prints `upload FAILED thumbparty-phone` and exits 1; `ignore_failure` turns that into a non-fatal warning.
10. Check in the first real run: a log line `upload ok thumbparty-phone <N> files` with N > 0; no `upload FAILED` line; `dSYMs-ios.zip` present in artifacts; the curl download succeeded.
11. Check in Sentry (project `thumbparty-phone`, Settings, Debug Files) that iOS debug IDs now appear.
12. Not in the patch: no Flutter engine symbols upload (SPEC open item); no test event (manual run only, release workflow).

Checks run: `tools/mine.sh`, result `ok: 0 file(s) formatted, 0 package(s) analyzed, 0 package(s) tested`. The brief names no test for this report-only job.

Decisions:
- Summarised the patch as written; did not open codemagic.yaml or .github/ (the runner applies the patch).

## Self-check (review-rules part A)

1. Host setups: N/A. CI patch only, no app code, no TV or phone host behaviour changed.
2. Kept state: N/A. Nothing kept across runs; the symbols folder and bin directory live in the Codemagic workspace of one build.
3. State combinations: N/A.
4. Folder and allow: yes. Only `docs/briefs/m17/symbols1/ios-report.md` written.
5. Stop: no stop needed. `ios-fallback.yml`, `.github/`, `codemagic.yaml` and app code untouched.
6. Looks: N/A, no UI.

Tests: `tests-first: exempt CI configuration` (brief header). `tools/tests/symbols-guard-test.sh` is not run here; the owner-approved manual run proves the step.

## Questions

1. `ignore_failure: true` hides upload failures in the build status. Accept until one real build shows `upload ok`, then flip to fail-loud (SPEC open item)?
2. `|| true` on the zip and the `if` on the dSYMs folder mean a broken or missing `dSYMs-ios.zip` is silent. Should the flip also make the zip fail loudly?
3. `bash ../tools/sentry-upload.sh` assumes `$CM_BUILD_DIR` is the repo root with `controller_app/` below it. Not verified here against the rest of codemagic.yaml; confirm with an earlier step.
4. The sentry-cli download has no checksum. SPEC says open; is there a pinned hash the owner wants?
5. Does the existing `environment` anchor already set `groups`? The patch's explicit `groups:` overrides it; confirm no other group was dropped.

## Hand-over

- Changed: `docs/briefs/m17/symbols1/ios-report.md` (new, this report).
- Not changed: every other file, including `codemagic.yaml`, `.github/`, `ios-fallback.yml`, app code.
- Open: the run check list in the summary (items 10 and 11), and questions 1 to 5.

## Commit message

Report: symbols1 iOS patch summary

Summarise ci-ios.patch for the Codemagic iOS build: groups firestore and
sentry, --split-debug-info for iOS, dSYM and Dart symbol upload to
thumbparty-phone with ignore_failure. Report only; no code changed.
The step stays UNPROVEN until one real iOS build shows "upload ok" in the log.

## Status row

symbols1 iOS: patch summarised and report written (report-only); open: real iOS build proving the upload, flip ignore_failure to fail-loud, sentry-cli checksum.

## Delete

- none
