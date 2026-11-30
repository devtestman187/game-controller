# cityS1 f1 report

## Files changed
- systest_support.dart: `settle` on a socket link now alternates `_socketRounds` times between a real wait (`_waitForSocket`, inside runAsync) and `pump(Duration.zero)`, stopping early when `done` holds, then the final `pump(time)`. In-process path unchanged. Dartdoc updated. `systestWidgets` got `Object? skip` (testWidgets takes only a bool, so a reason string or true turns into `skip: true`; the reason is for the reader).
- next_start_vote_test.dart: BUG skip and `_bug` removed. Test 2 (Start now at the how-to card) now runs the vote and the votes on the start card, then `flow.next()`, then `startNow()`.
- phone_host_night_test.dart: `_bugSkip` and `_wireLimit` removed (the rig's default `until` limit is used); the 125-column comment went with `_bugSkip`.
- tv_host_night_test.dart: skip removed; `testWidgets` became `systestWidgets` so the host is closed (without it, the test failed on pending fake timers from the phones' connections).
- s4next-report.md: added the `## Self-check (review-rules part A)` section.

## Deviations from the brief (decisions for the driver)
1. `_socketRounds` is 5, not 3. With 3, `next_start_vote_test` failed (votes 1 of 2, "Expected 2, Actual 1", tests 1, 2 and 3); with 8 they passed; with 5 they passed twice. The brief said 3 alternations were measured on the scratch test (3 phones all voting at once, no other traffic); here more heartbeat traffic is on the wire. I did not find why 3 is not enough here.
2. Test 2's order changed. Cause (proven): entering the how-to card calls `reasonFor` -> `NightPickNotifier.pickFor(1)` (night_flow_provider.dart:34, night_flow_controller.dart:297, night_pick_provider.dart:51-63), which fixes a random pick when no vote has run. The old test opened the vote after `flow.next()`, so the vote result (pinball) differed from the fixed pick (block-castle). Not an app bug: the app runs the vote on the start card. Assertions are unchanged.

## Computed values
- Expected votes: 2 (phones 1 and 2 vote card 1), asserted as `result.votes == 2` in `_expectCounted`; `byChance` false.

## Runs
- `flutter test test/systest/next_start_vote_test.dart`: +4, run twice (after fix), All passed.
- `tv_host_night_test.dart` + `phone_host_night_test.dart` + `next_start_vote_test.dart`: +8, run twice, All passed.
- `flutter test test/systest` (whole folder): +26, All passed.
- `flutter test` in packages/party_host (whole package): +2328 ~104, All passed.
- `tools/mine.sh`: OK 8 tests packages/party_host, 4 files formatted, analyze clean.

## Questions / suggestions
1. Why do 3 alternations suffice in the scratch test but not in the vote tests (5 needed)? Heartbeat traffic is my guess, unproven.
2. `systestWidgets(skip:)` is unused now; the brief asked for it.

## Self-check (review-rules part A)
1. Hosts: TV-style host with remote WebSocket phones (tv_host_night_test, next_start_vote_test), phone host with 2 remote phones (phone_host_night_test); in-process path unchanged and covered by the rest of the systest folder.
2. Kept state: settle holds none; the vote result lifecycle is in next_start_vote_test.
3. Pause, away, dropped link, results, leaving: not in this job (other systest files pass unchanged).
4. Only the allowed files changed.
5. No lib or other test file touched; no wait window widened (only the number of alternations).
6. Looks: phone_host_night_test runs HostLook.menu and HostLook.tv.

## Commit message
Test: fix the systest WebSocket settle, un-skip the wave-2 tests

settle now alternates real waits and fake-zone pumps on a socket link, so
phone frames reach the host in time; the app was fine. Removes the BUG
skips and the wider wire limit, adds systestWidgets(skip:), closes the TV
test's host, and runs the how-to vote test's vote on the start card.

## Status row
cityS1 f1: WS settle fixed in the harness (5 alternations); next_start_vote, phone_host_night and tv_host_night live and passing; open: why 3 alternations are not enough in the vote tests.

## Delete
- none
