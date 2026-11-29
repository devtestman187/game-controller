# wave1 review (g3p1): gate_round.dart and its tests

## Summary

- Verdict: small fixes
- Counts: must 0, should 2, could 1
- 1. `gatePickDuration` (gate_round.dart:12) repeats the rules value `gatePickSeconds` (rules.dart:76) as a literal.
- 2. `gateOn` (gate_round.dart:50-52) has an untested ArgumentError branch.
- 3. The card-id test (gate_round_test.dart:132) builds its expected id from the constant, so a prefix change is not caught.

## Findings

- **should** packages/party_host/lib/src/city/gate_round.dart:12 `gatePickDuration` is `Duration(seconds: 10)`, a second copy of `CityRules.standard.gatePickSeconds` (rules.dart:76, value 10) → write `const gatePickDuration = Duration(seconds: CityRules.standard.gatePickSeconds);` so the value lives in one place (the brief gave the literal; see Decisions).
- **should** packages/party_host/lib/src/city/gate_round.dart:50 the `ArgumentError` branch of `gateOn` has no test; a call with an unknown id is never run → add a test in gate_round_test.dart under "the gate on a rival" that expects `throwsArgumentError` for `gateOn(night, 'nobody')`.
- **could** packages/party_host/test/city/gate_round_test.dart:132 expected ids are written `'${gateCardPrefix}p2'`, so the test reads the prefix from the code it checks → write the literals `'gate:p2'` and `'gate:p3'` as the gateTargetOfCard test does (line 170).

Checked and found true: the 20 test names match the report's list; the Plaza boundary is tested at both sides (tilesBuilt = roadLength - 1 is excluded at test line 114, roadLength - 2 is kept at line 120); gatePickDue is tested for every round 0..nightGames; gateOn's tileIndex and kind are asserted and placeGate accepts it (line 161); gateTargetOfCard covers 'gate:p2', 'save', null and the bare prefix. Imports match the brief (protocol for ChoiceCard). No print, TODO, commented-out code or scratch file in the two files. Doc comments exist for every public member. Self-check line 3 ("lastPlaces is not saved, so after a restore gateWinnerOf returns null") is consistent with a grep: `lastPlaces` appears only in the getter (city_night.dart:68) and the setter (197), and not in the save map (around city_night.dart:285-300); not read in full.

## Decisions to confirm

- `gatePickDuration` uses the literal 10 instead of the rules value. The brief asked for the literal, so the job followed it; the duplicate can drift from `gatePickSeconds`. Claude to decide whether to change the brief or the code (finding 1).
- `gateOn` throws `ArgumentError` for an unknown player. This is listed in the report, not in the brief's numbered items. It is a safe choice for a pure helper, but it needs test coverage (finding 2).
- `gateTargetOfCard('gate:')` returns null rather than an empty string. Listed in the report; safe, and tested.
- `gateWinnerOf` returns null on a team round with two winners. Listed in the report; matches the owner's Q-G (nobody gated when there is no single winner) as far as it goes. Tested.

## Could not check

- run-findings.md does not exist (`docs/briefs/m17/gate3a/run-findings.md`), so there was no runner evidence to compare with the report's claim of 20 passing tests.
- The report's `tools/mine.sh` output and `dart analyze` result were not re-run; this review ran no commands that change anything and installed nothing.
- docs/coding-guidelines.md and docs/review-rules.md were not re-read in full; the rules used are the worker extract in the system prompt.
- city_night.dart was read only by grep, so the "passes on the old code" test check and the pass/fail of the team-win tests (lines 61-73) rest on the report, not on a run.
- No docs were touched by this job, so the docs check is nothing to judge.

## Commit message — a draft: a subject line under 72 characters, a blank line, then at most 8 lines on what changed and why.

docs: review of wave1 (g3p1) gate_round.dart and tests

Adds the wave1 review report for g3p1: 0 must, 2 should, 1 could.
Findings: the pick duration repeats gatePickSeconds; gateOn's
ArgumentError branch is untested; the card-id test builds its
expected id from the constant. No code changed; the fixes are
for the owner to schedule.

## Status row — one line for the milestone's STATUS.md: what is now done, and what is open.

- wave1 review (g3p1) done: 0 must, 2 should, 1 could in wave1-review-report.md. Open: duration literal vs gatePickSeconds (should), gateOn ArgumentError test (should), literal card ids in test (could); run-findings.md absent.

## Delete — the files to delete, one `- path` line each (only files you may change), or `- none`. You can't delete files: the script deletes these after you finish.

- none
