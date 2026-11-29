## Summary

New systest `packages/party_host/test/systest/city_night_frame_test.dart`: 3 tests, all pass under `tools/mine.sh` (3 tests, format and analyze clean). The screen is the real `NightScoreboardScreen` over the systest container, view 1200x540 at DPR 1, `HostFrameInfo(scale 0.667, frame 1200x540)` as stop_view_test does. The host is a real `ServerGameHost`: a host-phone local player (`local-0`) plus phones `phone-a` and `phone-b` on the in-process link.

- Test A (menu look and TV look, 2 tests): the whole City Rush night, 5 games. R1 solo, R2 team round (A and B beat L), R3 the gate game (L, the host-phone player, wins outright and picks A on the local panel), R4 solo, R5 solo (last, doubled). Every seat picks Build when it holds 3 Bolts and has a tile left, else Save. No exception. After every round the Bolts match the hand count, and at the end the night is over with a champion decided. The gate is placed once and stays on the same tile.
- Test B (restart): R1 played and stopped, R2 recorded, the R2 stop open with L's Build locked. The container is disposed and rebuilt on the same `DiskPrefs` directory. Today the stop is **resumed from its start**: gamesPlayed 2, Bolts and tiles equal the pre-restart values, the flow resumes at R2's scoreboard, the next step runs the R2 stop again (roundNumber 2, no locked picks), it pays once, and R3 pays once.

Computed values (3 seats, tileCost 3, saveBonus 2, placement Bolts 5/3/2, last game x2, team win 3, team loss 1):
- R1 L5 A3 B2. R2 L+1 A+3 B+3. R3 L5 B3 A2. R4 A5 B3 L2. R5 B10 A6 L4. Builds and saves from the reveals are added on the spot as -3 per Build or Open gate and +2 per Save.
- B: the pre-restart Bolts equal the hand count (expect(before, first.expected)).

Decisions:
- `openSystest` got an `overrides` parameter (systest_support.dart, in allow) to pass the manual night schedule and the TV look.
- Both looks run for A only; B runs in the menu look.
- B ends with R3 recorded and its stop open, since R3 is the gate game and a phone winner would be asked for a rival.

No lib change.

## Owner question: stop not saved

After a restart the open stop is not lost or skipped: the resumed flow (`NightFlowController.resumed`) arms the stop of the last recorded round again, and it runs from its start with no picks kept (test B). Nothing is paid twice, because the stop's builds are applied only at its close (`commit()`).

Not tested, found by reading `nightFlowControllerProvider`: a restart after the LAST game is recorded builds no flow controller (`played >= length.rounds`). The stop of round 5 is then skipped, and the night shows the final scores with no last stop. Is that intended?

## Self-check (R part A)

1. Setups: a joined phone (2 phones), the host phone's local player (the gate pick), and a TV or PC host (the same server host, not separate) are covered. "Show on this device" and a peer one build older are not (A, B).
2. Kept state: starts at start and recordRound; the stop's builds are saved at commit; a restart mid-stop resumes it (B).
3. Pause menu, host away, "Get ready", a dropped link: not covered. The results and leaving are covered by the final isOver in A.
4. Stayed in the allowed files.
5. No stop was needed.
6. Menu look and TV look run in A, with no fixed pixel heights. The frame is 1200x540 at 0.667 only; the other frames are covered by stop_view_test.

## Hand-over

Decide the restart-after-last-round question above.

## Commit message

Systest: a whole City Rush night on the phone-host frame, with a restart

A City Rush night is played end to end on the 1200x540@0.667 frame, in the
menu and TV looks: team round, gate pick, stops and champion, each round
paid once. A second test restarts the host with a stop open and pins what
happens today: the stop runs again from its start and nothing pays twice.
openSystest takes overrides.

## Status row

gate3a p6: whole-night City Rush systest (both looks) and restart-mid-stop test done and green; open: owner question on the stop after the last round (skipped by a restart).

## Delete

- none
