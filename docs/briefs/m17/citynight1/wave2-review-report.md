# Wave 2 review: k5b and g3y (read-only)

## Summary

- Verdict: needs Claude (two rule conflicts in g3y need a decision; the rest is small).
- Counts: must 0, should 7, could 2. k5b: no should or must findings; one could.
- 1. `city_night_save.dart:26`: `load()` has no decider, so a restored City Rush night names every player as champion (stub), not the real chain.
- 2. g3y put 148 test lines in an existing file (`city_night_test.dart:227`), against the rule "new tests in a new file", and left `city_night.dart` at 356 lines with the JSON codec in it. Both were brief-versus-rule conflicts that should have been stopped.
- 3. `city_night_save.dart:8` says the night "is saved after each change"; no code in the job calls `save` on a change (the self-check at `g3y-report.md:82` says the same).

## Findings

- **should** `packages/party_host/lib/src/city/city_night_save.dart:26` `load()` gives no decider, so `tryFromJson` falls back to `StubChampionDecider` (`city_night.dart:212`, `stubs.dart:70`) and a restored night names every player as champion → give `load` a `ChampionDecider` parameter and pass `NightChampionDecider()`; list it under Decisions.
- **should** `packages/party_host/test/city/city_night_test.dart:227` the 148 new test lines go into an existing file, against the worker-extract rule "new tests in a NEW file" (G9), and the job followed the brief instead of stopping (`g3y-report.md:90-94` admits it) → Claude decides; move the new groups to a new test file.
- **should** `packages/party_host/lib/src/city/city_night.dart:274` the JSON codec (`_tokenJson` to `_stringList`, lines 274–356) sits in the night model, and the file is 356 lines, over the ~300 guideline; the split file was not in `allow:`, so the job should have stopped → Claude decides; move the codec to its own file in a follow-up job.
- **should** `packages/party_host/lib/src/city/city_night_save.dart:47` `_decode` catches `FormatException` and returns null with no `LogSink` call, against guideline §2 ("log it through `LogSink`"); the brief's constructor `CityNightSave(SharedPreferences)` has no `LogSink`, so brief and rule conflict → Claude decides: pass a `LogSink` or document the storage boundary as the exception.
- **should** `packages/party_host/lib/src/city/city_night_save.dart:8` the doc says "The night is saved after each change", and `g3y-report.md:82` says `save` "writes after a change"; nothing in this diff calls `save` on a change (the brief leaves that to stop3a w2d) → reword both to say the caller saves after each change, once wired.
- **should** `packages/party_host/lib/src/city/city_night.dart:304` the duplicate-road reject (`!roads.add(roadId)`) and the gate rejects (`city_night.dart:224-226`, `332-335`) have no test; removing any one leaves the suite green → add a test each in the new test file: two tokens on one road gives null; a gate off the board gives null.
- **should** `packages/party_host/lib/src/city/city_night.dart:39` the line is over 120 columns (a grep for 121+ characters matches it) → break the `Token(...)` entry across lines.
- **could** `docs/briefs/m17/citynight1/g3y-report.md:33` says `load`'s `unawaited(remove)` is "as `NightSave` does", but `night_save.dart` `load` (line 28) removes nothing; only its `save` and `clear` use `unawaited`. The clear-on-load pattern is in `night_settings.dart:221` and `night_played_store.dart:26` → correct the report text.
- **could** `docs/briefs/m17/citynight1/k5b-report.md:27` self-check line 2 cites the test `a Kids City Rush night...` as covering kept state, but that test checks only the rule flags; the honest answer is "not affected" → change the line.

## Decisions to confirm

- g3y: a restored night uses the stub champion chain (`city_night_save.dart:26`). The report does not list this decision, and it gives wrong champions after a restart once the flow is wired.
- g3y: a restored gate may stand on the Plaza tile (`tileIndex` up to `roadLength - 1`, `city_night.dart:335`; `board.dart:92` accepts it). The brief does not say whether the rules allow a gate on the Plaza.
- g3y: `setAbsent` throws `ArgumentError` for an unknown id, while `moveToken` ignores one. The worker listed this; keep it only if the flow treats an unknown id as a bug.
- g3y: `CityNightSave.save` and `clear` return `Future<void>`, unlike `NightSave`'s `void`. The worker listed it; the flow must await them.
- g3y: `load` clears a corrupt or finished save in the background (`city_night_save.dart:28`). The worker listed it; the flow cannot know the clear has finished when `load` returns.
- k5b: `cityNightFor` throws `StateError` for a Quick night rather than returning null. The brief asked for this; listed here for the owner to see.

## Could not check

- `docs/briefs/m17/citynight1/run-findings.md` does not exist, so there is no runner evidence on whether the new tests fail on the old code. The g3y and k5b test files do not compile on the old code, so every test in them fails there; that says nothing per test.
- Test counts (g3y: 40 in party_host; k5b: 18) and `dart analyze` were not re-run; this job is read-only. k5b did not run `dart analyze` on its own; the worker says `mine.sh` covers it.
- The `roadLength` (6) and `gateGame` (3) values behind the k5b expectations were not read; the fields are at `rules.dart:105` and `:112`.
- `shared_preferences` mock timing: whether the store applies `remove` before `load` returns (the corrupt-save test at `city_night_save_test.dart:52-53` assumes it does).
- `night_settings.dart` beyond line 88: I read only the `isKids` line and the `copyWith` signature, which is what k5b's Kids test depends on.
- Docs: the only touched documents are briefs; I did not check whether a registry of prefs keys needs `party_city_night_v1`.

## Commit message — a draft

(no commit: this is a review, not a change)

## Status row

Wave 2 review of k5b and g3y: needs Claude; open: the restored-night champion decider, the test-file and file-size rule conflicts, the LogSink decision, the save-doc claim, and the untested reject branches.

## Delete

- none
