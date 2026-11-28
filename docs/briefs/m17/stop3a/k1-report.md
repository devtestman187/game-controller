# stop3a k1: the Kids chip keeps the chosen night type

## Files changed

- `packages/party_host/lib/src/night/night_settings.dart`: `NightSettingsNotifier.useKids` now calls `update(NightSettings.kids.copyWith(cityRush: state.cityRush))` instead of `update(NightSettings.kids)`, so a City Rush night stays City Rush (five games, Kids rules). Its doc comment says the night type is kept.
- `packages/party_host/test/night_settings_test.dart`: two new notifier tests after the existing `useKids` test:
  - "useKids keeps City Rush on: a Kids City Rush night is five games and still Kids" (brief case a, through the notifier and the saved prefs).
  - "useKids on a Quick night stays Quick: three rounds, not City Rush, and Kids" (brief case c).
- `packages/party_host/test/night_setup_screen_test.dart`: two new widget tests before "Done leaves the screen":
  - "City Rush then Kids: the night stays City Rush and the Kids chip reads chosen" (brief case a, through the chips: Kids and City Rush both selected, Quick not).
  - "Quick then Kids: the night is Kids with three rounds and is not City Rush".
- `docs/briefs/m17/stop3a/k1-report.md`: this report.

No change to `night_setup_screen.dart`, `rules.dart` or the City code; no new chip.

## Tests-first proof

- With the fix reverted (`useKids` back to `update(NightSettings.kids)`), `tools/mine.sh` failed on exactly the two City Rush then Kids tests: the notifier test ("Expected: true, Actual: <false>" on `settings.cityRush`) and the widget test ("City Rush then Kids…").
- The Quick then Kids tests, and the existing "Kids then City Rush" widget test (`a Kids night can be City Rush…`), pass on both versions, as the brief predicted.
- With the fix restored: `tools/mine.sh` gives `OK 186 tests packages/party_host`, and `RESULT: ok: 3 file(s) formatted, 1 package(s) analyzed, 1 package(s) tested`.

## Brief case (b) and (d)

- (b) "Kids on, tap the City Rush chip" was already covered by the existing widget test "a Kids night can be City Rush, and the Kids chip still reads chosen" (`night_setup_screen_test.dart`, around line 299). It passes on the base as the brief said, so I did not add a copy.
- (d) `cityNightFor(a Kids City Rush NightSettings).rules.kidsPreset` is true was already asserted by the existing test "a Kids City Rush night plays with no Roadworks offer and no gate offer" (`night_adapter_test.dart:107-113`). I wrote a duplicate, then removed it. `night_adapter_test.dart` is unchanged.

## Checks

- `tools/mine.sh`: OK (run three times: fixed, reverted to show the failures, fixed again). The analyzer reports no findings in `packages/party_host`.

## Commit message — a draft

Kids chip keeps the chosen night type

Tapping Kids used to replace the whole night with the Kids preset, which
dropped City Rush. useKids now keeps the current cityRush, so a City Rush
night stays City Rush as a Kids night (five games, no gate, no Roadworks).
A Quick night stays Quick. Tests cover both tap orders at the notifier and
the chips, and the reverted fix fails the City Rush then Kids cases.

## Status row

- k1 done: the Kids chip keeps City Rush on (notifier and chips, both tap orders tested, reverted fix fails the new cases). Open: none for this job.

## Delete

- none

## Questions and suggestions

1. The brief's case (d) already exists (`night_adapter_test.dart:107-113`), so I did not add it again. Say if you want the duplicate kept anyway.
2. The brief's case (b) already exists as a widget test (`night_setup_screen_test.dart`, "a Kids night can be City Rush…"). Same question.
3. Suggestion: `NightSettings.kids` has a Kids-length three rounds. `useKids` now relies on `copyWith(cityRush: true)` forcing five rounds. If a later change makes `kids.length` other than five, this still works, but the doc comment on `kids` ("a short night of easy games") does not mention City Rush. No change needed now.
