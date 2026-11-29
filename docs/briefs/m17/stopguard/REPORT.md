# stopguard report (inline batch, one job, no runner)

Range: efa5b039..(this commit's parent e25ca6d7 is the code tip). Job s1 committed as e25ca6d7 "fixed s1". Done by the driver directly (about 25 lines of lib change, no worker); no ladder, no waves, no hand-fix events, no failures.

## Change
- city_night.dart: field `_stopDone` (game number whose stop is committed), `stopCommitted(round)`, `markStopDone(round)`; JSON key `stopDone`, read as optional (missing or bad = none committed). No protocol, wire or snapshot change; MatchSnapshot.version stays 2.
- city_night_provider.dart: `commitStop(round)` marks and saves (commit()).
- city_stop_provider.dart: run() returns at once when `stopCommitted(round)`; after the build it calls commitStop(round) instead of commit(). A skipped run returns normally, so the flow's `_stopEnded` -> `_afterStop` carries on (next how-to, or ceremony after the last game); it cannot hang.

## Tests (all new, all fail without the fix: 3 of the mount tests failed with stopCommitted forced false)
- (a) city_stop_mount_test.dart: restart (new container, same prefs) in the reveal hold of game 1: stop not re-run (no round built), builds and Bolts equal the pre-restart values, flow goes to how-to of game 2.
- (b) same file: committed stop of game 5 on a 5-game flow goes to the ceremony.
- (c) city_night_restore_test.dart: stopDone round trip; a save without the field loads with nothing committed.
- (d) same file: p1 last place picks Roadworks (reveal has roadCrew); after restart no stop round is built and the built tiles stay. Confirmed: a used Roadworks offer does not come back.

## Note for the owner (not a question, out of scope as told)
A real restart inside game 5's hold goes through the existing path where a night loaded after its last round has no flow controller (night_flow_provider.dart:27-28, the party night already counts game 5), so run() is not reached there. Test (b) covers the controller path (a last-game stop that is committed and run again on a live controller); the real game-5 restart is the known out-of-scope case and is unchanged.

## Results
- tools/check.sh --no-cache: All checks passed (810 s, 0 cached), tools suite PASS (427 s). A first run failed analyze on an import-order info in my test; fixed before the commit, rerun was clean.
- Findings: none. Fixed, unverified: none needing a device (restart behaviour is covered by tests; please check on a device after a stop restart).
- Proposed lessons: 0. Release notes copied unchanged from gate3a (iPad line kept).
- Calls: driver about 30; helpers: context pack 12 tool calls, two check waiters 22 and 8.
- STATUS: stopguard block added.
- proc-sweep output:
    ORPHAN 59740 flutter_tester 87940s C:/src/flutter/bin/cache/artifacts/engine/windows-x64/flutter_tester.exe --disable-vm-service --enable-checked-mode --ve
    proc-sweep: 1 process(es) listed (1 orphaned flutter_tester/dart)

no background command of mine is still running
