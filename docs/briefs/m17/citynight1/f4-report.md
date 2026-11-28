# citynight1 f4 report: NightSettings City Rush assert, doc and test-name fixes

## Summary

- `NightSettings` const constructor now asserts `!cityRush || length == NightLength.five` ("a City Rush night is 5 games"), so a City Rush night cannot be built with three rounds.
- Two City Rush settings in `night_adapter_test.dart` were built with `const NightSettings(cityRush: true)` and length three. They now use `const NightSettings().copyWith(cityRush: true)`, which forces five.
- New test in `night_settings_test.dart`: constructing `NightSettings(length: <three, from a list>, cityRush: true)` throws `AssertionError`.
- `city_night_save.dart` class doc: "the save is cleared when the night ends" is replaced with "a finished night's save is cleared when it is loaded, or by clear()".
- `city_night_restore_test.dart`: the group is renamed to say it covers restore and reject; the `_tokensIn` doc now says it returns the token list.
- Tests-first: the new AssertionError test was run before the constructor assert existed and failed ("Actual: returned NightSettings"). After the assert, `tools/mine.sh` passed.
- `city_night_save_test.dart` is in `allow:` but needed no change.
- `city_night.dart` and `rules.dart` were not touched.

Test counts: `tools/mine.sh` (run twice): first run FAILED on the new test only, 1 failure; second run `OK 193 tests packages/party_host`, analyze clean, 5 files formatted.

Self-check (review-rules part A):
1. Host setups: the assert is on the shared settings model, so it covers every host. The TV/PC and phone paths go through `copyWith` (`night_setup_screen.dart:98`) and `tryFromJson` (which already forces five); covered by existing `night_settings_test.dart` City Rush tests (round trip, and "a City Rush save with three rounds reads as five") — all in the 193 passing.
2. Kept state: no change to save/load behaviour; only the class doc. `load()` clears a finished night and `clear()` removes the key — the doc now says that.
3. Combinations: City Rush with Kids is covered by the existing "a Kids night can be City Rush" test, still passing; the adapter tests (Kids City Rush, City Rush, Quick throws) pass with the copyWith-built settings.
4. Files: only the allow-listed files changed.
5. Nothing stopped.
6. Look: no UI or look change; not applicable.

Decisions:
- The brief's step 1 says `const NightSettings().copyWith(cityRush: true)`. That is legal Dart (the `const` covers only `NightSettings()`), and the same form is already used at `night_settings_test.dart` for City Rush. Used as written.
- The brief's "~116 and ~128" are the two lines `cityNightFor(const NightSettings(cityRush: true), ...)`; both changed with one replace-all edit.
- The new test's non-const length comes from a list (`final lengthsAsked = [NightLength.three]`) rather than a `final` local, because `prefer_const_declarations` would flag a `final` local holding a const enum value.

## Hand-over

Done. Nothing open in this job. The one thing to note is the test-file rule in the worker extract (new tests in a NEW file) vs the brief (which names `night_settings_test.dart`); I followed the brief. See the question below.

## Commit message — a draft

```
citynight1: NightSettings asserts City Rush is five games

The constructor now asserts that a City Rush night has five rounds,
so a three-round City Rush cannot be built. Adapter tests build their
City Rush settings with copyWith, which forces five. Also fixes the
CityNightSave doc (a finished night is cleared on load or clear())
and renames the restore test group to say it covers reject as well.
```

## Status row

f4 done: City Rush length is asserted in NightSettings, tests build City Rush via copyWith, and the CityNightSave doc and restore test names are fixed; open: none in f4.

## Delete

- none

## Questions

1. The worker extract says new tests go in a NEW file, but f4 names `night_settings_test.dart` (an existing file). I added the test there as the brief says. Should the test move to a new file for later jobs?
2. `tools/mine.sh` takes no path arguments (it works on `git status`), so I ran it bare. Its output reported "5 file(s) formatted", and the note on disk said `night_settings_test.dart` changed after my edit — that is the formatter, not a content change I made.
