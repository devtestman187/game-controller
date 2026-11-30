job: symbols1 ios — iOS (UNPROVEN): groups firestore and sentry, split debug info, dSYM upload with ignore_failure
stop: do not edit .github/ or codemagic.yaml by hand (the runner applies the patch), ios-fallback.yml, any app code.
read: docs/briefs/templates/COMMON.md · docs/briefs/m17/symbols1/SPEC.md · docs/briefs/m17/symbols1/ci-ios.patch
changes: ios-testflight groups · --split-debug-info=build/symbols/ios · Upload debug symbols to Sentry (UNPROVEN) · symbols and dSYMs zip saved as Codemagic files
ci-patch: docs/briefs/m17/symbols1/ci-ios.patch
turns: 20
expected-min: 8
tests-first: exempt CI configuration; tools/tests/symbols-guard-test.sh (job test) greps it and the one owner-approved manual run proves it
do:
1 Write the report only: summarise the patch in 12 lines or fewer (what each added step does, which secrets and vars it reads, what to check in the run). Change no other file.
allow: docs/briefs/m17/symbols1/ios-report.md
check: format
report: docs/briefs/m17/symbols1/ios-report.md
