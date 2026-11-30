# remoteshop1a j2: Q4, a default Save is final; stop grace 30 s; the gate winner getter

tests-first: the new and changed tests were written and run against the old lib first (choice_round: 4 failing, the two new wire/host tests on both transports; stop_controller: a compile failure on the missing `gateWinner`), then the lib was changed.

## Summary

Files changed:

- `packages/connection/lib/src/choice_round.dart`: `_storePick` ignores a new pick or an undo when the held pick is `byDefault`. For a connected phone it resends that phone's state (`_sendState`) once per ignored pick. No wire change. The host seat's `round.pick` goes through the same `_storePick`, so it follows the same rule.
- `packages/connection/test/choice_round_test.dart`: the old away-then-pick test (which expected a later pick to replace the default) now expects the default to stick. New test: a returning phone with a locked default gets one resend per ignored pick (a pick and an undo), and the default is the close outcome. Both transports. The "shop round" test is changed the same way (it asserted a pick could replace the default).
- `packages/party_host/lib/src/city/stop_controller.dart`: `stopGrace` 8 s → 30 s, with the doc comment updated. New getter `gateWinner` (`_gatePicker`, kept after the pick closes, null before a pick). The gate pick's null default is unchanged.
- `packages/party_host/test/city/stop_controller_test.dart`: `_rig` gets `placed` and `gateRound` options (both default off). Two new `gateWinner` tests (gate pick open, then closed; no gate pick gives null). The fake-clock "away longer than the grace" test is rewritten (see numbers below).
- `packages/party_host/test/city/city_stop_local_shop_test.dart`: the away-phone window (see numbers below).
- `packages/party_host/test/systest/stop_drop_rejoin_test.dart`: the "past the grace" test becomes "away inside the stop" (see numbers below). The import drops `stopGrace`, which is no longer used.
- `packages/party_host/test/city/city_stop_mount_test.dart`: not changed. It uses the `stopGrace` constant, so it follows the new value.

Rule for new tests: the brief allows only the listed files, so the new tests went into existing files, not a new test file.

## Computed values and reasons for each changed number

- `stopGrace`: 8 s → 30 s (owner Q4). Equal to `stopDuration` (30 s). An away phone holds its seat to the deadline.
- `stop_controller_test` "an away phone holds its seat to the deadline": steps `stopGrace - 1 ms` = 29 999 ms; `lockedIds` is empty. Before: stepped 8 s - 1 ms and then 2 ms past it. Reason: with the grace at the stop length, the stop closes on the same tick, and the close cancels the away timers. Nothing is locked after the close. The old assertion ("all four locked after grace + 1 ms") would fail, so it was rewritten.
- `city_stop_local_shop_test`: was `pump(stopGrace + 1 s)` = 9 s, expected p2 locked and the round open. Now: `pump(stopGrace - 1 s)` = 29 s, expects `lockedIds` empty and round open; the local player locks (`{'p1'}`); then `pump(2 s)` = 31 s total, expects the round closed. Reason: at 9 s the round is open only under the old 8 s grace; under 30 s the away default falls on the deadline.
- `stop_drop_rejoin_test`: `_pastGraceS` (stopGrace + 2 = 10 s under the old 8 s) removed. New `_heldAwayS` = `stopDuration - 10` = 20 s. Test "away inside the stop": after 20 s the phone is not locked; it is offered the round again with no pick; at the close it gets Save with `byDefault` true. Comment for `_shortAwayS` "8 s grace" → "30 s grace". The `_pastStopS` (32 s) test is unchanged and still passes.
- choice_round `_graceMs` (300 ms) and the `_longRound` (30 s) are unchanged; they are the connection test's own values.
- Test results: `tools/mine.sh` → format ok (6 files), analyze ok (connection, party_host), connection 42 tests OK, party_host 99 tests OK.

## Self-check (review-rules part A)

1. Host setups: stop tests run for the TV host (`stop_controller_test`, `city_stop_local_shop_test`, systest). The phone "Play on this phone" and "Show on this device" paths are covered by the local-shop test. A joined phone and a phone one build older: the wire test in choice_round uses the capable phone; the old phone (no capability) is not offered a round, so there is no change for it.
2. Kept state: `_picks` and `_awayTimers`. Start: `start()`. End: `close()` / `dispose()` (cancels timers). Nothing going on: no pick, no default.
3. Combinations: pause (unchanged, the away timer is not started while paused); host away and player away use the same grace; "Get ready" and the results are unchanged; a dropped link reconnects and is resent state; leaving: `dispose` cancels.
4. Only the allow-listed files changed.
5. Nothing overstepped. The gate pick, the wire and the UI are unchanged.
6. Looks: no UI change; not applicable.

## Hand-over

- Accepted and named (the Amendments): the phone has no field for "the host chose this". A returning player who was defaulted sees its Undo do nothing. A shop-block flag may fix it in 1b.
- The host seat: a local player never goes away (the away timer only runs for remote players), so the default cannot apply to the host seat in this code path. The rule is covered through `round.pick` on a remote id (choice_round test).

## Questions

1. The gate pick (`gatePickDuration` = 10 s) is shorter than the 30 s grace, so an away gate winner never gets a default: the pick closes first, and with no pick the gate is not placed. Is that intended (the brief says stopGrace applies to the gate pick too)?
2. A stop tested under the 30 s grace can no longer show "defaulted, then the stop still open". Should a separate shorter grace exist for a build stop, or is holding to the deadline the design?
3. `stop_drop_rejoin` "away inside the stop" uses 20 s. Is 20 s a fine window, or should it be a stop-length fraction?

## Suggestions

- A `ChoiceRound` log line on an ignored pick would make the resend visible in logs (not added; not asked for).

## Commit message — a draft

remoteshop1a j2: a default Save is final; stop grace 30 s

A pick the host applied by default (an away player after the grace) can no
longer be replaced or undone by that player; the ignored pick resends the
phone its locked state. The host seat's round.pick follows the same rule.
stopGrace goes from 8 s to 30 s (owner Q4), so an away phone holds its seat
to the deadline. StopController.gateWinner exposes the gate winner after the
pick closes. Tests: choice round wire resend, stop tests moved to the 30 s
window.

## Status row

j2 (Q4) done: a default Save is final with a resend, stopGrace 30 s, gateWinner getter; mine.sh ok. Open: the phone has no "host chose this" field (Undo does nothing for a returning player, accepted for 1b); the gate pick never defaults an away winner (question 1); j3 (2 s hold) not started.

## Delete

- none
