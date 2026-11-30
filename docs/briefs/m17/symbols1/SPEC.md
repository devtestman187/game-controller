# symbols1 spec: Sentry debug symbols for every shipped build

Owner decisions: E:/AI/m17-scoping/M17b-batches.md ("DECIDED Nov 29 late", Nov 30 lines). Org `thumbparty` (US). Projects: `thumbparty-phone` (phone, tablet, iOS), `thumbparty-tv` (Android TV, Windows TV). GitHub secret SENTRY_AUTH_TOKEN; Codemagic group `sentry` (secure). Never print a DSN or the token. Never push, tag, build or trigger a workflow; the main session does the one dispatch.

## Upload script (tools/sentry-upload.sh)
`bash tools/sentry-upload.sh <project> <path>...` with SENTRY_AUTH_TOKEN in the environment.
- set -euo pipefail. Missing project argument: exit 1.
- Empty or unset SENTRY_AUTH_TOKEN: print `upload FAILED <project>: no token`, exit 1.
- Keep only existing paths; N = number of regular files under them (find -type f). N = 0: print `upload FAILED <project>: 0 files`, exit 1.
- Run `$SENTRY_CLI debug-files upload --wait --org $SENTRY_ORG --project <project> <existing paths>` (defaults: sentry-cli, thumbparty). Non-zero: print `upload FAILED <project>`, exit 1.
- Success: print exactly `upload ok <project> <N> files`.
- No set -x, never echo the token.

## Workflow design (release.yml, patches ci-*.patch)
- Guards: both Play upload `if:` add `github.event_name != 'workflow_dispatch'`; the GitHub Release step stays tag-only; upload-artifact unchanged.
- Android: `--split-debug-info=build/symbols/android` in both appbundle builds (no `--obfuscate`: split symbols are enough for Sentry to symbolicate Dart frames, and obfuscation adds a mapping risk we have not proven); upload after each build, before the Play upload; native libs from build/app/intermediates/merged_native_libs/release when present. No continue-on-error.
- Windows TV: `--split-debug-info=build/symbols/windows`; upload that dir and build/windows/x64/runner/Release (PDBs and PE files when present; at least the Dart symbols make N > 0).
- Test event (manual run only): `sentry-cli send-event` per project with release and dist `symbols-test-<run id>`, using the project DSN (vars SENTRY_DSN_PHONE / SENTRY_DSN_TV, masked), log `test event sent thumbparty-<app>`.
- sentry-cli pinned: env SENTRY_CLI_VERSION 2.46.0, downloaded from github.com/getsentry/sentry-cli releases (official). No checksum check (the releases publish none we rely on); an open item.
- Release and dist: the app sets release `<version>+<build>` (appWithBuild) and no dist. Debug files match by debug id, not release, so no app change is needed.

## iOS (codemagic.yaml, UNPROVEN)
ios-testflight lists groups firestore AND sentry; `--split-debug-info=build/symbols/ios`; a separate script step after `flutter build ipa` uploads build/symbols/ios and the xcarchive dSYMs to thumbparty-phone with `ignore_failure: true`; artifacts: symbols folder and a dSYMs zip. Open: flip to fail-loud after one real build proves it. ios-fallback.yml untouched.

## Flutter engine symbols
Not uploaded by us. Sentry can fetch Flutter engine symbols from its built-in symbol sources; confirm in each Sentry project (Settings, Debug Files, symbol sources). Open item for the owner unless the repo shows otherwise.

## Guards (tools/tests/symbols-guard-test.sh)
See the brief `test.md` for the 11 cases; the test is run by the tools self-test (tools/selftest.sh).
