# flow4b wave 6 review (f6): report

## Summary

Verdict: small fixes.
Counts: must 0, should 2, could 4.
1. `city_stop_panel.dart:91` is 121+ columns, in a file the job touched (pre-existing line, outside the diff hunks).
2. The panel's reveal-null clear (`city_stop_panel.dart:97-101`) has no test; the brief's exemption covers it, but Claude should confirm it.
3. The switch-back test's name claims "no timer is left", which no assertion checks (it relies on flutter_test's teardown check).

## Findings

- **should** packages/party_host/lib/src/ui/city_stop_panel.dart:91 The doc comment of `_stepsOf` is over 120 columns (grep `^.{121,}$` matches) in a file this job touched; the line predates the job but is in the touched file → rewrap the comment to 120 columns.
- **should** packages/party_host/test/city/stop_reveal_switchback_test.dart:79 The test name promises "no timer is left", but nothing asserts it; the only check is flutter_test's pending-timer teardown → rename the test to what it asserts (static map back, reveal map gone), or say in a comment that the teardown check is what covers timers.
- **could** packages/party_host/lib/src/ui/city_stop_panel.dart:97-101 The reveal-null clear is not observable from any widget test (a cleared cache and an uncleared one render the same), so no test can fail on the old code → accept the exemption explicitly in the job report with that reason (it does say "exempt", but not why the clear is unobservable), or count step computations in a test.
- **could** packages/party_host/lib/src/ui/city_stop_view.dart:58-60 The constructor doc says the map plays the reveal with `[before]` and `[revealSteps]`, but the field doc (lines 90-91) also needs `[nameOf]` and `[colorOf]` → add them to the constructor doc, or point to the field doc.
- **could** packages/party_host/lib/src/ui/city_stop_view.dart:61-73 The constructor has 11 parameters (10 besides `super.key`) against the limit of 5; the job did not add any, so this predates it → record as a later job (the report's question 2 already does).

## Decisions to confirm

- Tests-first exemption for the panel's cache clear (`city_stop_panel.dart:97-101`): the report's reason is "hygiene", but the change is not observable in a widget test; Claude to confirm the exemption stands.
- The switch-back test copies the rig (`_snapshot`, `_seats`, `_withTiles`) from `stop_view_thumby_test.dart` instead of sharing it; this duplicates about 40 lines. The brief asked to copy the rig, so this is as briefed, but a shared support file is the later fix.
- The report's self-check line 3 (pause, host away, player away, "Get ready", dropped link, results, leaving) is left "open", not checked; the job's code does not change those paths, so this is honest, and the wave 5 findings 8 and 10 stay open.

## Could not check

- Test results: the report claims `tools/mine.sh` passed (31 party_host tests, analyzer clean, three runs). I did not run anything; I could not confirm the counts or the analyzer result.
- Test values: `[1, 1]`, `[2, 1]`, `[2, 2]` in the switch-back test depend on `revealStartMs` and on the reveal step order in `stop_reveal_steps.dart`; I did not trace them.
- `_drawnTiles` uses `tester.widget<CityMapView>` and needs exactly one `CityMapView` on screen during the reveal; I did not check whether `StopRevealMap` builds a second one.
- The wave 5 finding 1 claim (the 20 s hold cap is missing, cited at `stop_reveal_map.dart:76`): line 76 is a doc comment, and the cap rule is in the wave 5 report, which I did not read.
- `run-findings.md` has no entry about f6; its three "passes on the old code" entries are about `city_stop_mount_screen_test.dart`, not this job.
- The f6 report's self-check line 6 (look coverage) is true for the new test (`forEachLook`); the existing thumby tests were not re-checked.

## Commit message — a draft: a subject line under 72 characters, a blank line, then at most 8 lines on what changed and why.

Not applicable: this review changes no code and commits nothing.

## Status row — one line for the milestone's STATUS.md: what is now done, and what is open.

flow4b wave 6 (f6) reviewed: verdict small fixes (0 must, 2 should, 4 could). Open: 120-column comment in city_stop_panel.dart:91, switch-back test name vs its checks, panel cache-clear exemption to confirm.

## Delete

- none
