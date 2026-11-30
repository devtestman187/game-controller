# s1phone report

## Summary
- New `packages/party_host/test/systest/phone_host_night_test.dart`: a whole 5-game City Rush night, phone host (local player `Keys`)
  plus 2 REMOTE WebSocket phones (`phone-1`, `phone-2`), `CityRig.open(mount: true)`, in the menu and the TV look.
- Plays: game 1 solo (phone-1 SAVE by wire), game 2 team round (phones BUILD by wire), game 3 gate game (remote winner
  phone-1 gates phone-2 by wire), games 4 and 5 (last pays double); then checks Bolts against the hand count, `isOver`,
  champions and the crown keys `nightCrown-<id>` on the mounted screen (none before the last stop, champions only after).
- **The test is SKIPPED: `BUG: a remote phone pick takes 0.4 s over the WebSocket in game 1 and over 50 s by game 4`.**
  `systestWidgets` has no `skip:` argument and may not be changed, so the skip is on the wrapping `group`.
- Status: stopped on a probable app bug (cause unconfirmed, see below); the assertions after game 4 were never reached.
- No lib, rig or other test file changed.

## Tests and what each guards
- `phone host night` group, 2 tests (menu, TV look), one body (`_nightTest`): remote Save and Build by wire are applied
  (reveal `saved`, `builds > 0`), remote gate pick by wire puts the gate on the rival's road once, Bolts equal the hand
  count after 5 games, no crown before the last stop, crown = City Rush champions, no exception.
- Local helpers (rig may not be edited): `_lockPhones` (sends each phone's pick by wire, waits up to 60 s clock for the
  host to hold it locked, then hands the same picks to `CityRig.finishStop`) and `_gatePickByWire` (copy of
  `CityRig.gatePick` for a remote winner with the 60 s window). The rig's own waits are 10 s.

## Bug found (BUG, severity: medium, cause unconfirmed)
- Where: remote pick path host side, `packages/connection/lib/src/choice_round.dart` (ChoiceRound start/_onMessage) and
  the WebSocket transport; may also be the harness (`systest_support.dart:122-136`: the socket is served 40 ms real time
  per 50 ms clock step). I did not separate the two.
- Repro: `flutter test packages/party_host/test/systest/phone_host_night_test.dart` after removing the group's `skip:`.
  Open rig (2 remote phones, local player), play stops 1-4 with phones picking by wire.
- Measured real wait from the phone's vote until the host's `lockedIds` held it (menu look, run with timers in the test):
  game 1: 0.4 s / 0.9 s; game 2: 1.3 s / 2.9 s; game 3: 3.7 s / 10.3 s; game 4: 11.7 s / 50.8 s (phone-2 of game 4 still
  not locked after 60 s on the clock). Phones stayed connected (host sees both, `phoneConn=true`). The latency grows with
  the night; with the rig's 10 s limit `CityRig.finishStop` fails at game 3 or 4 (`the state was not reached in 0:00:10`).
  A first pick sent at game 4 was applied only after about 5-8 s (consistent with a late/lost first message, or the away
  default overwriting it; not proven).
- Severity: medium if real (a phone host would feel picks lag late in the night); low if it is a harness artefact of the
  fake clock with a real socket.
- Also seen on failure only: `StateError ... ProviderSubscription.read on a subscription that was closed` in
  `CityStopPanel` (`city_stop_panel.dart:78`) when the mounted screen outlives a failed test's container; not seen when
  the night is not aborted.

## Mutation (ONE) for the driver
Un-skip first. Then break the crown rule: `CityNight.champions()` (`packages/party_host/lib/src/city/city_night.dart`, the method named `champions`): return the
player with the most Bolts only (ignore the closest-to-Plaza ordering). The main test's crown/champion loop and Bolts
check fail. (Not run: the test is skipped.)

## Run results
- `flutter test packages/party_host/test/systest/phone_host_night_test.dart`: ran 6+ times while the test was active;
  failed every time at game 3-4 (wait for a remote pick), never reached the crown assertions. With the skip: 2 skipped.
- `tools/mine.sh`: `OK tests packages/party_host`, `RESULT: ok: 1 file(s) formatted, 1 package(s) analyzed, 1 package(s)
  tested`. `dart analyze` on the file: clean.
- Computed values: none beyond the rig's hand count (`placeBolts`, `teamWinnerBolts` 3, `teamLoserBolts` 1); never asserted
  past game 4.

## Self-check (review-rules part A)
1. Hosts: phone host with a local player + 2 remote WebSocket phones (the test); TV host, joined phones, old build: other jobs.
2. Kept state: the night's Bolts/tokens from `start` to the crown (test, skipped).
3. Pause/away/dropped link/restart: not in this job (jobs 5-7).
4. Only the allowed test file and this report changed.
5. Stopped on the latency bug rather than editing lib or the rig.
6. Looks: menu and TV via `HostLook.values`; no fixed pixel height in the test.

## Questions / suggestions
1. Is the growing pick latency in the app or in the rig's 40 ms socket slices? A rig-free check: run an idle rig with
   2 remote phones for 60 s of clock and time the real seconds.
2. `systestWidgets` would need a `skip:` argument to mark a single test; I used `group(skip:)`.

## Hand-over
Un-skip when the latency is explained; the test is otherwise complete (helpers use a 60 s wire window).

## Commit message
cityS1: phone host whole-night system test (skipped on a BUG)

Adds phone_host_night_test.dart: a 5-game City Rush night with a local
player and 2 remote WebSocket phones (Save, Build and the gate pick by wire,
crown keys on the mounted screen). Skipped with BUG: remote pick latency
grows to over 50 s by game 4 on the socket; report has the numbers.

## Status row
s1phone: whole-night phone-host test written (menu and TV look) but skipped on BUG (remote pick latency grows over the night); cause (app or rig) open.

## Delete
- none
