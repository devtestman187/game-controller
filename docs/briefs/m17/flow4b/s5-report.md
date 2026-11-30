# flow4b s5 report

## Files
- packages/party_host/lib/src/ui/stop_reveal_map.dart: new `StopRevealMap` (Timer-driven, key `stopRevealMap`) and the private callout pill (key `stopOvertake`).
- packages/party_host/lib/src/text/shop_text.dart: `ShopText.passes(name, rival)` = "A passes B!".
- packages/party_host/test/city/stop_reveal_map_test.dart: 5 tests, menu and TV look for the frame and callout tests.

## Checks
tools/mine.sh: ok (format, analyze, 83 tests in party_host). Tests-first: the widget did not exist before.

## Computed test values
Board before [2,2,0] (tiles built, seats p1..p3); p1 builds 2, p2 builds 1. Steps: p1 passes p2 (overtake), p2 (no pass), p1 passes p2 (overtake).
Times from mount: step 0 at 400 ms; step 1 at 400+1500=1900; step 2 at 1900+600=2500; onDone at 2500+1500=4000 ms.

## Self-check
1. TV and menu look: frame and callout tests run in both (forEachLook). Other host setups don't apply: no wiring yet.
2. State: timers start at initState, end at dispose or after the last step; an empty list calls onDone after the first frame (tested).
3. Pause, away, dropped link, results: not wired in this job (next wave).
4. Only allowed files changed.
6. The pill has no fixed height; the dot size follows the text size.

## Questions
1. onDone fires after the last step's own hold (600 ms, or 1500 ms for an overtake), not at the moment the last frame shows; the parent's settle (revealSettleMs) then comes on top or replaces it. Say if it should fire at the last frame instead.
2. The test mounts the widget after the host harness's mount, because pumpHost pumps fake time itself.

## Commit message
flow4b s5: StopRevealMap plays the stop reveal on the map

New StopRevealMap shows the board before the stop, then each built tile
every revealStepMs (longer on an overtake), with a "A passes B!" callout
pill at the top center. Timers are cancelled on dispose; onDone after the
last step. ShopText.passes added. Not wired in yet.

## Status row
s5: StopRevealMap widget and ShopText.passes done and tested in both looks; open: wiring into CityStopView/panel (next wave).

## Delete
- none
