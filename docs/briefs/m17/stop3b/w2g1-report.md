# w2g1 report: ChoiceRound can hold local players

## Summary

- `ChoiceRound` takes `localPlayers` (a `Set<String>`, default `const {}`). A local player gets no
  `ChoicesMessage` and no `ChoicesEndMessage`, is never timed as away, and is never defaulted by the grace timer.
  Its pick still goes through `pick()`, and at close an unpicked local player gets the default outcome.
- `OldPhoneChoices._syncPhones` skips local ids, so no buttons or status are set for them.
- No protocol message, `MatchSnapshot`, `maxCards`, UI or City code changed.
- Tests: new file `test/choice_round_local_test.dart`, 6 tests × 2 transports = 12 tests. `tools/mine.sh`:
  format OK, analyze OK (packages/connection), 12 tests OK in packages/connection.
- Tests-first: the test file was written before the lib change. I did not revert the lib to watch the new tests
  fail, because the job forbids git commands that change anything. The runner's churn/fail check is the proof.

Tests and the values each one computes (grace = 300 ms, past-grace wait = 600 ms, round = 30 s):

- `a local player is sent no choices and no end, while a remote player is sent both`: phone-2 is local and
  capable and connected; phone-1 gets 1 `ChoicesMessage` and 1 `ChoicesEndMessage`; phone-2 gets 0 of each.
- `a local player with no phone is never defaulted by the grace timer`: after 600 ms `lockedIds` is empty;
  close gives local-1 `ChoiceOutcome(save, 1, byDefault: true)`.
- `a local pick is stored, locked in, and kept at the close`: `pick(build, count 2, locked)` gives
  `lockedIds {local-1}` and close gives `ChoiceOutcome(build, 2, byDefault: false)`.
- `a local player is not defaulted after pause and resume`: after pause, resume and 600 ms, `lockedIds` is empty.
- `a round with a remote and a local player sends to the remote and defaults the away remote only`: phone-1 gets
  1 `ChoicesMessage`; after dropping all connections and the grace, `lockedIds {phone-1}`; close gives phone-1
  and local-1 both `ChoiceOutcome(save, 1, byDefault: true)`.
- `OldPhoneChoices sets up no buttons or status for a local id, even an old phone that is connected`:
  phone-2 is a connected old phone and local; `layouts` and `statuses` have no `phone-2` key.

## Decisions

- Local players get no `ChoicesEndMessage` either. The title says they are never sent to a server; the brief
  only named `ChoicesMessage`. Skipping the end keeps the rule whole.
- `localPlayers` is not asserted to be a subset of `players`. A local id outside `players` is never iterated, so
  it does no harm; the doc comment says it is a subset.
- The local loops use one getter, `_remotePlayers` (players minus local). The same filter covers start, resume,
  `_onServerChange` and `_sendToConnected`.
- The `phone2Capable` flag in the test helper picks between a capable phone and an old phone for phone-2.

## Self-check (review-rules part A)

1. Host setups: the test loops over both transports (web socket and in-process) for the host. Phone setups in the
   tests are a capable phone (phone-1, phone-2) and an old phone (phone-2 with `phone2Capable: false`). The
   "Play on this phone" and "Show on this device" UI setups are not in this job (no UI).
2. Kept state: `_connected`, `_awayTimers`, `_picks` start and end as before. Test
   `a local player with no phone is never defaulted by the grace timer` shows a local seat starts no away timer.
3. Pause and others: `a local player is not defaulted after pause and resume` covers pause. The host away, "Get
   ready", a dropped link and leaving are not covered by new tests; the existing remote tests in
   `choice_round_test.dart` cover them with `localPlayers` empty (the default, so no change).
4. Files: only the four files in `allow:` were changed (plus the report).
5. Nothing blocked.
6. Looks: no UI change; not applicable.

## Hand-over

- Changed: `packages/connection/lib/src/choice_round.dart` (the `localPlayers` parameter, the `_remotePlayers`
  getter, the guards in start, resume, `_onServerChange`, `_sendToConnected` and close);
  `packages/connection/lib/src/choice_fallback.dart` (`_syncPhones` skips local ids);
  `packages/connection/test/choice_round_local_test.dart` (new, 6 tests × 2 transports).
- Not run by me: `choice_round_test.dart` and `choice_fallback_test.dart`. `mine.sh` runs only the touched tests.
  The default `localPlayers` is `{}`, so their behaviour should not change; the runner's full run will confirm it.
- Not verified: that the new tests fail on the old code. The runner checks that.

## Questions

1. Should a local player get no `ChoicesEndMessage`? I chose no, from the title. Say so if the end should still go.
2. Should the constructor assert that `localPlayers` is a subset of `players`? I left it out.

## Suggestions

- Later waves (w2g3) could pass the host seat in `localPlayers` directly, so no phone-side code is needed for it.

## Commit message — a draft: a subject line under 72 characters, a blank line, then at most 8 lines on what changed and why.

stop3b w2g1: ChoiceRound can hold local players

ChoiceRound takes localPlayers: seats on the host phone that are never sent
to a server (no ChoicesMessage, no ChoicesEndMessage), never timed as away and
never defaulted by the grace timer. Their picks still come in through pick()
and an unpicked one gets the default at close. OldPhoneChoices skips them.
Protocol, MatchSnapshot and maxCards are unchanged.

## Status row — one line for the milestone's STATUS.md: what is now done, and what is open.

- stop3b w2g1: done — ChoiceRound localPlayers (no send, no away timer, no grace default, pick and close still work) and OldPhoneChoices skips local seats; 12 tests in choice_round_local_test.dart; open: the full suite run and the fail-on-old-code proof (runner).

## Delete

- none
