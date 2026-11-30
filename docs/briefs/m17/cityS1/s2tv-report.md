# cityS1 s2tv report

## Summary

- New `packages/party_host/test/systest/tv_host_night_test.dart`: scenario 2 (TV host, no local player, `HostLook.tv`) for 5 and 8 remote phones, one whole 5-game night each, built on `CityRig`.
- Both tests are **skipped** (`skip: true`, reason in the comment: `BUG: remote phones' stop picks are intermittently lost on a TV host with 5+ phones`). `testWidgets` takes only a bool for `skip`, so the reason text lives in the comment above it.
- The checks written (they ran up to the point the picks got lost): every seat has a token in the `before` and `after` snapshots of every stop; every seat is in the reveal; Bolts match the hand count after each game and each stop; the gate offer to the remote winner (game 3) lists `min(phones-1, 6)` rivals and not the winner; every offer a phone got has 1..6 cards; night over, champions not empty, no exception.
- The gate winner is a remote phone (game 3, winner = seat index 2) and picks over the wire.
- Test counts: 2 skipped, 0 failed. `tools/mine.sh`: format, analyze, tests OK. I did not run the new test twice for stability: it is skipped.
- Nothing in lib/, city_rig.dart or other tests changed.

## Tests and what each guards

- `a TV host plays a whole night with 5 remote phones and no local player`: tokens, reveal, Bolts, offer size on a TV host with 5 phones.
- `... with 8 remote phones ...`: same, and the gate offer is cut to the 6 furthest rivals (7 rivals exist).

## Mutation (one)

`packages/party_host/lib/src/city/gate_round.dart:47`: change `.take(ChoicesMessage.maxCards)` to `.take(ChoicesMessage.maxCards + 1)`. The 8-phone test fails on `the gate offer lists at most 6 rivals` (the message itself would also throw on 7 cards at `choices.dart:162`). The mutation can only be proved once the skip is lifted.

## Bugs found

### BUG 1: remote stop picks intermittently never reach the host (5+ phones, no local player)

- Severity: **medium** if real (a TV night would stall to the stop timeout and default every phone to Save), but the cause is **not established**; it may be the test harness (fake clock against a real socket) rather than the app.
- Where: no line found. The round code (`packages/connection/lib/src/choice_round.dart:243-250`, `_onMessage`) was not reached: a `server.messages` listener I added saw no `choice_pick` at all in the failing stops.
- Repro (before the skip): `CityRig.open(tester, remotePhones: 5, localPlayer: false, look: HostLook.tv)`, then per game `rig.play(...)`, `rig.finishStop(game)`, with `rig.gatePick(...)` in game 3. Ran about 8 times at 5 phones.
- What I saw:
  - Games 1 and 2 always passed, every phone's pick arrived.
  - The failure came in game 3 (the stop after the remote gate pick, whose own wire pick always arrived) or game 4. Then `finishStop` waited 10 s (fake) on `lockedIds.length == seats.length` and failed. `lockedIds` was empty or held only the first phone.
  - It was intermittent. With 2 phones the same flow passed in some runs and failed at game 4 in others.
  - At the failure all phones showed `isConnected` true on both sides, none away, every phone had the round's offer, and the offered cards were valid and enabled (`cardsFor`). A direct `round.pick(...)` on the host was stored. So the host round is fine; the phone-to-host picks did not arrive.
  - Waiting longer in fake time (`elapse`) made it worse, not better.
- Suspect, unproven: real socket delivery against the fake clock in `Systest.settle` (40 ms real wait per 50 ms fake step) when several phones vote in the same instant. If so it is a harness limit, not an app bug. I could not tell with the files I may change.
- To resolve: someone with access to `systest_support.dart` or the connection logs should check whether picks sent in the same instant are lost on the socket, or whether `HostConnection` drops them.

## Self-check (review-rules part A)

1. Hosts: TV host with 5 and 8 remote phones, no local player (both tests). Phone host, "Show on this device", joined phone and older-build peer: not this job.
2. Kept state: a night start to end; before/after boards per stop (both tests, skipped).
3. Pause menu, host away, dropped link, leaving: not this job. Gate and results: both tests.
4. Stayed in the allowed file and this report.
5. Stopped on: no app-code hook needed; the lost picks are reported as a skipped bug, not worked around.
6. Looks: TV look only (`HostLook.tv`); no widget is mounted, so no layout size applies. Menu look is the phone-host job.

## Decisions

- Skipped both tests rather than add retries or longer waits: that would hide a possible real loss.
- Used `gateRivals(...).first` as the gate target so the pick is always one the offer lists.
- Placement Bolts use the rules function `placementBolts`, as `CityNight` does, not a second hand table; the tile cost comes from `night.rules`.

## Hand-over

- Lift the skip once BUG 1 is understood; run `flutter test packages/party_host/test/systest/tv_host_night_test.dart` twice then.
- Question: is it the harness or the app? The first step is a log of `HostConnection._handle` on the failing pick.

## Commit message

cityS1: TV host whole-night system test (skipped, BUG)

Scenario 2 for 5 and 8 remote phones, no local player, TV look: tokens
before/after each stop, every seat in the reveal, Bolts by hand, offers of
1-6 cards, gate offer cut to 6 rivals, remote gate winner over the wire.
Both tests are skipped: remote stop picks are intermittently lost with 5+
phones (cause unproven, maybe the harness). Details in s2tv-report.md.

## Status row

cityS1 s2tv: TV-host whole-night test written for 5 and 8 phones, skipped as BUG (picks lost intermittently); open: find out if it is the harness or the app, then lift the skip.

## Delete

- none
