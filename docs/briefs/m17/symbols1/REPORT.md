# symbols1 report

Range cff4cc85..48f71751 (code tip 48f71751; docs tip is the commit after it). RESULT: PASS (not pushed, no workflow triggered).
Jobs (all Haiku, ladder 1 except the script re-run): guard, script, android, ios, windows, testevent, docs, test. The first script run was parked (class: brief, the allow separator was written in the wrong encoding by my generator; briefs rewritten as UTF-8, rerun passed). One hand fix (review should-finding: sentry-upload.sh counted files inside an arithmetic expansion, so a failing find was ignored; now its own statement, test 22 of 22).
Check: full tools/check.sh --no-cache passed (839s). Symbols guard test 11 cases, upload script test 22 cases; mutation run (Play guard deleted in a copy): case 1 FAILs, exit 1.
Metrics: ios                 claude claude-haiku-5-5     9 10  7769  97579     0.7  1.1 0 (subtype=success, terminal_reason=completed)
run-review          claude claude-haiku-5-5    48 36 35593 932303     2.9    - 0 (subtype=success, terminal_reason=completed)
script              claude claude-haiku-5-5    10 20 18231 280363     1.4  1.9 0 (subtype=success, terminal_reason=completed)
test                claude claude-haiku-5-5    16 28 16292 496802     1.3  1.8 0 (subtype=success, terminal_reason=completed)
testevent           claude claude-haiku-5-5     6 12  3540 103137     0.4  1.3 0 (subtype=success, terminal_reason=completed)
wave1-review        claude claude-haiku-5-5    12 16 10958 198061     0.9    - 0 (subtype=success, terminal_reason=completed)
wave1-script-review claude claude-haiku-5-5    16 16 14547 271975     1.3    - 0 (subtype=success, terminal_reason=completed)
wave2-review        claude claude-haiku-5-5    15 16 20968 259582     1.6    - 0 (subtype=success, terminal_reason=completed)
wave3-review        claude claude-haiku-5-5    16 20 14726 299385     1.3    - 0 (subtype=success, terminal_reason=completed)
wave4-review        claude claude-haiku-5-5    23 22 15921 377121     1.3    - 0 (subtype=success, terminal_reason=completed)
wave5-review        claude claude-haiku-5-5    19 22 23037 375495     1.8    - 0 (subtype=success, terminal_reason=completed)
windows             claude claude-haiku-5-5     6 12  3801 108584     0.4  0.9 0 (subtype=success, terminal_reason=completed)
Cost: agent-cost since 2026-11-30 00:00: fable $1.14 (cw5m 0.00M cw1h 0.05M), haiku $0.53 (cw5m 0.94M cw1h 0.27M), opus $2.46 (cw5m 0.00M cw1h 0.12M), sonnet $7.28 (cw5m 0.17M cw1h 0.69M); total $11.40; sonnet resumes >5m 11 (0.02M written), >60m 0 (0.00M written); inline waits >1: 5 agents
proc-sweep: ORPHAN 59740 flutter_tester 184893s C:/src/flutter/bin/cache/artifacts/engine/windows-x64/flutter_tester.exe --disable-vm-service --enable-checked-mode --ve
proc-sweep: 1 process(es) listed (1 orphaned flutter_tester/dart)
no background command of mine is still running

## Guard lines (release.yml)
- :167 phone Play if: ... && github.event_name != 'workflow_dispatch'
- :177 TV Play if: same. GitHub Release step stays tag-only. upload-artifact unchanged.
- Test event step :140, if workflow_dispatch; name symbols-test-run_id for release and dist.

## Decisions and findings
- --obfuscate NOT used (only --split-debug-info). Debug files match by debug id, so no app change (release is version+build, no dist).
- sentry-cli pinned 2.46.0 (release.yml:41; codemagic.yaml hard-codes the same). No checksum check.
- Engine symbols: not uploaded by us; whether Sentry has a built-in Flutter engine symbol source is not provable from the repo.

## Open items (owner / deferred)
1. Check in each Sentry project: Settings, Debug Files, symbol sources for Flutter engine symbols (Android, Windows, iOS).
2. iOS upload is UNPROVEN (ignore_failure: true). Flip to fail-loud after one real build shows the upload in Sentry. Zip of dSYMs is tolerated if it fails (review should: log a line on failure, codemagic.yaml:185).
3. Windows PDB presence unproven; the upload passes if the Dart symbols exist.
4. Manual runs still upload symbols and send test events to the production Sentry projects; only Play is guarded (owner decision: this is intended for the test run).
5. Review coulds not done: test-case scoping in symbols-guard-test.sh (cases 7, 8, 10), SENTRY_ORG and usage tests, header comment in release.yml, a comment tying the two sentry-cli pins, A1-A6 self-check lines in two job reports, stale selftest claims in test-report/script-report. Commit messages of some CI commits mislabel their content (history kept).
6. The owner's one workflow_dispatch run proves: Play skipped, symbol uploads, test events (check both projects in Sentry).
7. SENTRY_AUTH_TOKEN secret and Codemagic group sentry must exist with that exact name.
Proposed lessons: 0. Lesson candidate for the driver: write briefs as UTF-8 (open(..., encoding='utf-8')); the middle dot became a lone byte and the runner saw files outside allow.
Calls: driver about 38; waiters: thumb-wait 4 agents (check wait included), thumb-haiku 1.
