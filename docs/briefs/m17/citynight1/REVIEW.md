## Summary

Verdict: one fix batch (three small files, plus a process check); no must findings.
Counts: must 0, should 6, could 6. Hand-fixes: 0 (no HAND-FIX line in run.log).
Five that matter most:
1. city_night.dart:125 `spend` writes a key for a player not in the night; `tryFromJson` then rejects the save and `CityNightSave.load` deletes the whole night.
2. city_night.dart:178 `lateJoin` keeps the start-count price, but `tryFromJson` re-prices from the owner count (line 224), so a restored night can cost differently from the live one.
3. night_settings.dart:46 the const constructor accepts `cityRush` with length three; the five-round rule holds only through `copyWith` and `tryFromJson`.
4. run.log:15, :43, :81 the runner checks tests-first on one file per job; f1's tests and g3x's and k5b's new tests have no run on the base commit.
5. city_night_save.dart:11 says the save is cleared when the night ends; nothing does that.
Fix-job sizing: A = city_night.dart (findings 1, 2; tests in city_night_test.dart); B = night_settings.dart (3; night_adapter_test.dart); C = night_setup_screen.dart (the `_nightTypeRow` rule, optional); D = city_night_save.dart (5; city_night_restore_test.dart wording). No controller_app file references these, so no finding is phone-pinned.
Owner questions: see Open questions (the first eight need an answer before the batch).

## Findings

- **should** packages/party_host/lib/src/city/city_night.dart:125 `spend('ghost', 0)` passes the held-zero check and writes `_bolts['ghost'] = 0`; `toJson` then has an extra key, `tryFromJson` returns null, and `CityNightSave.load` clears the save → make `spend` throw ArgumentError for an id with no token, as `setAbsent` does (line 148), with a test. (from: g3w)
- **should** packages/party_host/lib/src/city/city_night.dart:178 `lateJoin` leaves `rules` priced for the start count (`final` field, line 46), but `tryFromJson` re-prices from `owners.length` (line 224), so 4 players plus a late join restores at 2 Bolts a tile instead of 3 → re-price in `lateJoin` (or refuse a join that changes the price band) and add a round-trip test. (from: g3y)
- **should** packages/party_host/lib/src/night/night_settings.dart:46 the const constructor takes `cityRush: true` with length three; `copyWith` and `tryFromJson` are the only paths to five → add `assert(!cityRush || length == NightLength.five)` to the constructor and build the two test settings at packages/party_host/test/city/night_adapter_test.dart:116 and :128 with `copyWith`. (from: g3x, k5b)
- **should** docs/briefs/m17/citynight1/run.log:15, :43, :81 the tests-first phase checks one file per job: f1's tests (packages/party_host/test/city/city_night_test.dart:70), g3x's (night_settings_test.dart, night_setup_screen_test.dart) and k5b's (night_adapter_test.dart) have no failing run on the base → run each new file on its base commit and record the failures before the batch is accepted. (from: wave1, wave2, wave3 reviews)
- **should** packages/party_host/lib/src/ui/night_setup_screen.dart:83 `_nightTypeRow` returns a widget from a helper, which the build rule forbids ("extract named widgets, not widget-returning helpers") → extract a `NightTypeRow` widget, or record the exception in docs/code-health.md. (from: g3x)
- **should** packages/party_host/lib/src/city/city_night_save.dart:11 the class doc says the save "is cleared when the night ends", but nothing clears it at the end (`load` clears a finished night; `clear()` clears on request) → say that in the doc. (from: g3y; found by wave3 review)
- **could** packages/party_host/lib/src/city/city_night.dart:300 the restore readers (300-367) and the JSON writers (285-298) make the file 367 lines (184 at g3w, 356 at g3y, 367 after f1); docs/code-health.md:450 still says 356 → move the readers and the codec to a `city_night_json.dart` in one job and fix that line. (from: across jobs)
- **could** packages/party_host/lib/src/city/city_night.dart:190 `finalRanking` passes `distanceTiles: token.tilePosition` (tiles travelled), while `champions` uses tiles left to the Plaza (line 199), and rules.dart:7 names the field `distanceTiles` → rename the field to `tilesTravelled`, or say which distance it is in the doc. (from: across jobs)
- **could** packages/party_host/lib/src/city/city_night.dart:263 `_allStarts` repeats the start order of `assignStarts` (rules.dart:271-279); city_night.dart:351 `_gateKindNamed` repeats `_enumNamed` (night_settings.dart:167); city_night_save.dart:46 `_decode` repeats `NightSettingsStore._decode` (night_settings.dart:231) → one shared helper each. (from: across jobs)
- **could** docs/code-health.md:369 says "isKids is equality with the preset", which g3x changed (night_settings.dart:88 ignores City Rush while it is on) → reword the line. (from: across jobs)
- **could** packages/party_host/test/city/city_night_restore_test.dart:16 the group says "rejects", but two of its five tests expect a restore; line 9 says `_tokensIn` returns "the token maps", but it returns the token list → rename the group and fix the doc. (from: f2)
- **could** docs/briefs/m17/citynight1/f2-report.md:1 the report has no `## Summary` block (run-findings.md says the same) → add one at the next report. (from: f2)

## Open questions

1. Owner 8A values (rules.dart:17, :21) and places 5-8 (rules.dart:25): suggest keep them provisional until the owner sets them.
2. Kids chip turns City Rush off (night_settings.dart:255 `useKids`): suggest keep; the Kids chip is a preset.
3. Quick night after City Rush keeps five rounds (night_settings.dart:108): suggest keep five, as the brief's "keeps 3 or 5" reads.
4. A gate may stand on the Plaza tile (city_night.dart:346 accepts the last tile): suggest reject it in `_gateFromJson`, so the win tile stays open; the owner may decide otherwise.
5. `load`, `start` and `tryFromJson` default to the stub champion decider (city_night_save.dart:25, city_night.dart:29, :216): suggest make `decider` required in `load` and `tryFromJson`, so no caller gets stub champions silently.
6. `setAbsent` throws for an unknown id, `moveToken` ignores one (city_night.dart:145, :131): suggest keep the throw and make `spend` match (first finding).
7. `load` clears a corrupt save in the background (city_night_save.dart:30); the save test reads the key straight after: suggest keep, and make `load` async only if that test flakes.
8. New tests in existing files (city_night_test.dart:70 and :227, and the g3x/k5b files) against the G9 rule: suggest a later job moves them; accepted in this run.
9. city_night.dart:39 is still over 120 columns after the "format in check" verdict: suggest wrap it in batch A.
10. rules.dart:15 and :19 say "Shape Race team round": suggest confirm the night's team rounds are Shape Race rounds; if not, say "team round".
11. Nothing calls `cityNightFor` (night_adapter.dart:77) yet: suggest confirm that wiring is the next job.
12. The touch-target assertion was not added (g3x decision; night_setup_screen_test.dart): suggest accept, since the new keys are in `_chipKeys()`.

## Numbers against targets

- city_night.dart: 367 lines; target about 300, gate 380: over the target, under the gate.
- city_night_test.dart: 412 lines; target about 300, test gate 500: over the target.
- rules.dart 292, night_settings.dart 257, night_setup_screen.dart 190 lines: under 300.
- night_setup_screen.dart `_rows` (105-155): 51 lines against the 40-line function target: misses.
- city_night.dart:39: one line over 120 columns in the touched files (grep 121+): misses.
- Function sizes: `applyRound` 29 lines (85-113), `tryFromJson` 30 (216-245): under 40.
- `CityNight._` takes 5 named parameters: at the limit.
- Reported test counts, not re-run: 229 (g3w), 163 (g3x), 18 (k5b), 40 (g3y), 43 (f1), 11 (f2); no target.

## Could not check

- Unverified fixes (mark "Fixed, unverified: needs device check"; none is a device fix, so the label means "not measured"):
  - f1 city_night.dart:108, game count after the awards: by reading; f1-report.md:27 says not measured.
  - f1 city_night.dart:89, unknown team winner throws: by reading.
  - f1 city_night.dart:281, `laneOf` on lane roads: by reading.
  - f2 city_night.dart:315, :345, :346 reject checks: the mutation check was not run (f2-report.md:23, :33).
- I read the final files and the diff stat; I did not walk every hunk of the diff.
- Tests were not run (read-only): counts, mine.sh results and tests-first claims are not reproduced.
- Shape Race, Owner 8A and places 5-8 were checked against the code comments only; the PRD was not read.
- Layout and looks were not checked.
- shared_preferences mock timing (city_night_save_test.dart:63-70).
- night_setup_screen_test.dart was read by name and grep only, not in full.
- Hand-fixes: no HAND-FIX line in run.log, so none to check.

## Commit message — a draft

review: citynight1 run review (findings only)

Reads the run's commits (g3x, g3w, k5b, g3y, f1, f2) as one change against
the coding guidelines and review rules. Lists 6 should and 6 could findings,
the open owner questions, and the unverified fixes. No code or document
is changed; the fixes are for a follow-up batch.

## Status row

citynight1 run review: done (one fix batch; 0 must, 6 should, 6 could) — open: the six should findings (spend guard, late-join price, NightSettings length invariant, tests-first runs, the `_nightTypeRow` helper, the save doc), and the owner questions 1-8.

## Delete

- none

## Driver addendum (fix rounds)
Round 1 (this file): 0 must; the 6 should were fixed in f1, f2, f3, f4 or sent to docs/code-health.md (see REVIEW-VERDICTS.md). Rounds 2 and 3 are the wave 4 and wave 5 review reports: the two musts of wave 4 were one invalid (line 40 is 119 columns) and one fixed in f5 (tryFromJson startPlayers range); nothing is open.
