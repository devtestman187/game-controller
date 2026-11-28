# Wave 4 review: w2f, w2g, w2h (read-only)

## Summary

- Verdict: needs Claude
- Counts: must 2, should 2, could 6
- 1. Two new tests in `city_night_provider_test.dart` (team round, snapshot) pass on the old code: a `must` under the test rule. Claude decides: delete, or accept as regression guards.
- 2. `StopController.secondsLeft` is only frozen when `StopController.pause()` is used; a direct `round.pause()` (`choice_round_pausable.dart:30`) keeps the clock running through the pause. Latent: nothing in `lib` builds a `StopController` yet.
- 3. The grace, close and all-absent tests in `stop_controller_test.dart` have compile-only fail-first evidence; no test shows a changed behaviour failing on the old code except "changes is done" and "pause then resume with no read".

## Findings

- **must** packages/party_host/test/city/city_night_provider_test.dart:182 Test (b), "a team round won by a player who joined after the night started", passes on the old code (w2f-report.md:19 says so: the City notifier already filters winners) → delete it, or Claude accepts it by name as a regression guard before it stays.
- **must** packages/party_host/test/city/city_night_provider_test.dart:205 Test (c), "the City snapshot of a night has one token per player", passes on the old code (w2f-report.md:20 says so; the `!` removal is behaviour-neutral) → delete it, or Claude accepts it by name as a regression guard before it stays.
- **should** packages/party_host/lib/src/city/stop_controller.dart:80 `secondsLeft` promises "Frozen while the round is paused" and reads `_pausedAtMs`, which only `pause()` sets (line 119); a round paused by `round.pause()` (as `choice_round_pausable.dart:30` does) keeps the clock running and `resume()` adds 0 (line 128) → derive the pause from `round.isPaused` in one place, or keep `ChoiceRound` private to the controller so `pause()` is the only route (breaks review rule B2: a pause never counts as delay).
- **should** packages/party_host/test/city/stop_controller_test.dart:176 The grace (:176), close (:188) and all-absent (:202) tests are new, but their behaviour is unchanged by the diff (`_finish`'s absent loop and the grace timing); the only fail-first evidence is the compile break (w2g-report.md:8), so none is shown to fail on the old behaviour → add a note per test naming the old behaviour it guards, or give Claude the old-code run for them.
- **could** packages/party_host/lib/src/city/stop_controller.dart:135 `cancel()` sets no terminal state: when called before `start()` (`_round` is null), `start()` still runs a round while `changes` is already closed, so listeners never hear a pick → set a `_cancelled` flag that `start()` checks (line 90), or document it.
- **could** packages/party_host/test/city/stop_view_test.dart:176 The precondition checks `bottom > viewport.bottom`, so a row half in view passes, but w2h-report.md:13 says it "starts below the list's viewport" → assert `tester.getRect(last).top` at or beyond `viewport.bottom`.
- **could** packages/party_host/test/city/stop_view_test.dart:130 The name says "at least 12 real dp tall", but line 139 checks `fontSize * scale`, not a measured height → rename to "...font size at least 12 real dp" or measure the rendered height.
- **could** packages/party_host/test/city/stop_controller_test.dart:302 Bare `12000` (and `1000` at :335) in test expectations, next to named constants elsewhere in the file → name them (`_elapsedMs`), following `_pauseAtMs`.
- **could** packages/party_host/test/city/stop_controller_test.dart:221 `Future<void>.delayed(Duration.zero)` is used three times to flush events (also :232, :242) and the package's other test uses `pumpEventQueue` (city_night_provider_test.dart) → use `pumpEventQueue()`.
- **could** docs/briefs/m17/stop3a/w2g-report.md:1 The report has no `## Summary` block in its first 40 lines (run-findings.md:3 lists it) → add one as the template asks.

## Decisions to confirm

- `packages/party_host/lib/src/city/city_snapshot.dart:12`: w2f used `?night.tokenOf(playerId)` where the brief asked for `if (... case final token?)`; the worker says the analyzer's `use_null_aware_elements` flagged the brief's form. Same behaviour; confirm the lint wins.
- `packages/party_host/test/city/stop_controller_test.dart:176`: w2g used `testWidgets` with the binding's fake clock where the brief asked for `fake_async`; `fake_async` is not a party_host dev dependency and `pubspec` was out of allow. Confirm, or add the dependency in its own job (guidelines §9 names `fake_async`).
- `packages/party_host/lib/src/city/stop_controller.dart:23`: `StopRounds` is a second public type in the file; it only makes sense with `StopController`, so it fits the guidelines §3 exception. Confirm, or split it.
- `packages/party_host/lib/src/city/stop_controller.dart:142`: `cancel()` now closes `changes` even when the stop never started (see the could above). Confirm the behaviour.
- `packages/party_host/lib/src/night/party_night.dart:86`: the Quick-night clear sits in `start` as the brief asked, not in `build`; the worker's question 1 says so. Confirm.

## Could not check

- Tests were not run by this review (read-only). Pass/fail rests on run.log:139-141 (w2f, w2g, w2h each finished with result 0) and the reports; no fresh run.
- Expectations I checked by hand: stop_controller_test.dart pause/resume values 26 and 25 (clock 1000, pause at 5000, resume at 15000, end 41000); 29999/30001 and 7999/8001 fake-clock steps; "Build 2 = 6 Bolts" (rules.dart:51, tileCost 3). Not checked: `[3, 1, 1, 1]` in test (b) (line 199) and the quoted "Expected: null, Actual: <CityNight>" failure in w2f-report.md:18.
- Whether `onDone` fires for a listener added after a broadcast stream is closed (stop_controller_test.dart:235-243).
- Whether the 480 x 540 scroll case really scrolls (needs a run); whether the 0.4 frame fails without the floor (checked by reading `city_stop_view.dart:115`: 22 x 0.4 = 8.8 dp, 28 x 0.4 = 11.2 dp).
- Nothing in `lib` builds a `StopController` yet (grep), so the pause and fallback wiring can't be judged in use.

## Commit message — a draft

none: this review changes no file.

## Status row

wave4 review: w2f, w2g, w2h reviewed; 2 must (two tests that pass on the old code), 2 should, 6 could; open: Claude's decision on the two tests and the five decisions above.

## Delete

- none
