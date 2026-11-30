job: symbols1 docs — docs/release.md: the Sentry debug symbols setup
stop: edit no file but docs/release.md and the report; state nothing as proven that SPEC lists as unproven.
read: docs/briefs/templates/COMMON.md · docs/briefs/m17/symbols1/SPEC.md · docs/release.md:79-92
changes: docs/release.md section Debug symbols
tests-first: exempt documentation
turns: 35
expected-min: 15
do:
1 In docs/release.md, directly after step 8 (Sentry crash reports) and before "## Each release", add `### 9. Debug symbols (sentry-cli)` in US English, at most 35 lines: what uploads where (a table: build, symbols folder, Sentry project, step name), the secrets (GitHub secret SENTRY_AUTH_TOKEN; Codemagic group `sentry`, marked secure), the log lines `upload ok <project> <n> files` and `upload FAILED`, that Android and Windows fail the job and Google Play uploads come after, that a manual run (workflow_dispatch) skips Google Play and sends one test event per project with release and dist `symbols-test-<run id>` (check both projects in Sentry: Issues), how to check a real release (each Sentry project, Settings, Debug Files: a Dart symbols file and, for iOS, dSYMs), that `--obfuscate` is NOT used, the pinned sentry-cli version (SENTRY_CLI_VERSION in release.yml), and the open items from SPEC: iOS upload is UNPROVEN with `ignore_failure: true` (flip to fail-loud after one real build shows the upload in Sentry), Windows PDB presence unproven, Flutter engine symbols (check Settings, Debug Files, symbol sources).
2 Write the report in 6 lines.
allow: docs/release.md · docs/briefs/m17/symbols1/docs-report.md
check: format
report: docs/briefs/m17/symbols1/docs-report.md
