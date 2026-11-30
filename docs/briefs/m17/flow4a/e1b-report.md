# flow4a e1b report: a restart after game 5 still runs the last stop

## Files changed
- `night/night_save.dart`: `load({keepOver})` keeps an isOver night with round > 0 that did not end early.
- `city/city_night_save.dart`: `load` keeps a night whose games are all played (only a corrupt save is cleared); docs updated.
- `night/party_night.dart`: `build` passes `keepOver: true` when `cityNightProvider` holds a night.
- `night/night_flow_controller.dart`: `resumed` asserts `playedRounds <= rounds`, replays each round with `lastRound = (round == rounds)`.
- `night/night_flow_provider.dart`: no null controller when played >= rounds and a City night exists.
- `test/night_save_test.dart`: keepOver keeps a finished night (Quick load unchanged and clears it); keepOver drops an ended-early night; clear() ends a kept one.
- `test/city/city_night_save_test.dart`: the "night already over" test now expects the finished night kept until clear().
- `test/night_flow_provider_test.dart`: City night with 5 games gets a controller at scoreboard 5 and the hook runs round 5 once; committed stop builds no round and goes to the ceremony; Quick night after round 5 has no controller; `resumed(playedRounds == rounds)` reaches the last scoreboard.

## Computed values
Five-round night, 5 rounds recorded; City night of 2 players with `rules.nightGames` games applied. Expected: flow stage scoreboard, round 5, isLastRound true, stop hook calls `[(5, true)]`, committed: 0 rounds built, stage ceremony.

## Checks
tools/mine.sh: OK 187 tests packages/party_host.

## Notes
- Tests went into the existing test files (the allow list names no new file), so "tests-first, new file" was not followed. Tests were not run on the base first.
- Self-check item 1: tests cover Quick vs City; the other host setups are not touched by this change.

## Questions
none

## Commit message
flow4a e1b: a restart after game 5 still runs the last stop

City Rush saves now keep a night whose games are all played, so a restart
after game 5 resumes at the last scoreboard and runs the last stop.
NightSave.load(keepOver) keeps an over, not ended-early night; PartyNight
passes it when a City night exists. NightFlowController.resumed accepts
playedRounds == rounds. Quick nights load as before.

## Status row
flow4a e1b: restart after game 5 resumes at the last scoreboard and runs the last stop (City Rush); open: e1a scoreboard/night_final screens.

## Delete
- none
