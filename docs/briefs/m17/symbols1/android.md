job: symbols1 android — Android phone and TV: split debug info, sentry-cli install, symbol uploads
stop: do not edit .github/ or codemagic.yaml by hand (the runner applies the patch), ios-fallback.yml, any app code.
read: docs/briefs/templates/COMMON.md · docs/briefs/m17/symbols1/SPEC.md · docs/briefs/m17/symbols1/ci-android.patch
changes: SENTRY_CLI_VERSION · Install sentry-cli · --split-debug-info=build/symbols/android · Upload the phone debug symbols to Sentry · Upload the TV debug symbols to Sentry
ci-patch: docs/briefs/m17/symbols1/ci-android.patch
turns: 20
expected-min: 8
tests-first: exempt CI configuration; tools/tests/symbols-guard-test.sh (job test) greps it and the one owner-approved manual run proves it
do:
1 Write the report only: summarise the patch in 12 lines or fewer (what each added step does, which secrets and vars it reads, what to check in the run). Change no other file.
allow: docs/briefs/m17/symbols1/android-report.md
check: format
report: docs/briefs/m17/symbols1/android-report.md
