# flow4afix g2 — the "every seat away" no-stop test reaches the away check

## Summary

- Changed: `packages/party_host/test/city/city_stop_no_stop_test.dart` only. No lib edit, no `commitStop` change, no protocol change.
- Cause: `city_stop_provider.dart:116` reads `if (rounds == null || seatIds.every(night.isAbsent)) {`. The old `_nightWithGames` overrode `cityStopRoundsProvider` with `null`, so the first operand was true and the "every seat away" test returned before the away operand was evaluated.
- Fix: `_nightWithGames(int played, {bool withRounds = false})`. The first and third tests keep `null` rounds. The away test passes `withRounds: true`, so `rounds` is non-null and the stop reaches `seatIds.every(night.isAbsent)`.
- New stub `_unusedRounds` (a `StopRounds` with `nowMs: () => 0` and a `roundFor` that throws `StateError`). If the stop ever builds a round, the test fails. The stop must return before building one, so the throw never fires on the correct code.
- The away test now starts with `expect(container.read(cityStopRoundsProvider), isNotNull)`, which proves the rounds operand is false.
- Import added: `package:party_host/src/city/stop_controller.dart` (where `StopRounds` is defined; `party_host.dart` does not export it).
- Test counts seen: `tools/mine.sh` ran the touched file: 3 tests, all OK. Format and analyze on `packages/party_host`: no findings.
- Tests-first: exempt. The test pins behavior already correct on the base (the last game's stop with every seat away commits).
- Decisions: `roundFor` throws rather than returning a fake round, so a regression that skips the away check fails loudly instead of building a round. The helper parameter is `withRounds` (a bool that asks a question), with default `false` so the first and third tests are unchanged.

## Self-check (docs/review-rules.md part A)

1. Host setups: the test uses a party night with a fixed City Rush setting and fake prefs; it is a host-logic test, so the TV host, "Play on this phone", "Show on this device", joined phone and older-peer cases do not apply. Test: all three tests in `city_stop_no_stop_test.dart` (3 OK).
2. Kept state: the stop's `state` is null before `run` and the night's `stopCommitted` is false before `run`; the test checks the commit after `run`. Test: the away test expects `stopCommitted(_lastGame)` true.
3. Combinations with pause, host away, player away, "Get ready", dropped link, results, leaving: not exercised by this test; the away test covers only the every-seat-away case. Not changed.
4. Stayed inside `allow:` (the test file and this report).
5. Nothing overstepped; no stop needed.
6. Look: no UI in this change; the look check does not apply.

## Hand-over

- Files changed: `packages/party_host/test/city/city_stop_no_stop_test.dart` (helper parameter, stub, import, one assertion, the away test passes `withRounds: true`).
- Checks: `tools/mine.sh` — "OK 3 tests packages/party_host", "RESULT: ok: 1 file(s) formatted, 1 package(s) analyzed, 1 package(s) tested".
- The full suite was not run here (the runner runs it once per wave).

## Commit message — a draft

Test: the every-seat-away no-stop test reaches the away check

The helper overrode the stop rounds with null, so the "every seat away" test returned at the rounds
check in city_stop_provider.dart before the away operand ran. The helper now takes withRounds; the
away test passes a stub that fails if a round is built, and asserts the rounds are not null, so the
test reaches seatIds.every(night.isAbsent). No lib change.

## Status row

flow4afix g2 done: the every-seat-away no-stop test reaches the away check (rounds stub, rounds non-null assertion; 3 tests OK). Open: none for this job; the full suite runs once per wave.

## Questions

1. Should the first and third no-stop tests also pass a rounds stub, so every path is exercised the same way? Left as null to follow the brief.

## Suggestions

- The stop's `rounds == null` check and the every-seat-away check could each get a test that proves the other operand is false; a single-operand test would make a regression easier to pin.

## Delete

- none
