# g3x report: City Rush option in the night setup

## Summary

What changed:
- `NightSettings` gets `cityRush` (default false, const ctor param, in `copyWith`, `toJson` as `'cityRush'`, `tryFromJson`, `==`, `hashCode`).
- While City Rush is on, `length` is five: `copyWith(cityRush: true)` sets five, and `copyWith(length: three)` keeps five.
- `isKids` ignores City Rush (see Decisions), so a Kids night can be City Rush and still reads as Kids.
- The setup screen gets a first row "Night type" with two chips, `setupNightType-quick` ("Quick night") and `setupNightType-cityRush` ("City Rush"), and the help line "Five games. Bolts build your road to the Plaza." while City Rush is on.
- While City Rush is on the "3 rounds" chip has `onPressed: null` and "5 rounds" is selected.
- Texts are in `NightSetupText`.
- No game logic, no CityNight wiring, no new screen.

Test counts: `tools/mine.sh` reported `OK 163 tests packages/party_host`. I did not count how many of the 163 are new, and I did not run them against the old code (see Hand-over).

Computed values used in the expectations:
- Default `NightSettings().cityRush` is `false`.
- `copyWith(cityRush: true)`: length five.
- `copyWith(cityRush: true).copyWith(length: three)`: length five.
- `copyWith(cityRush: true).copyWith(cityRush: false, length: three)`: length three.
- `NightSettings.kids.copyWith(cityRush: true)`: length five, `isKids` true.
- `NightSettings.kids.copyWith(cityRush: true).copyWith(cityRush: false)`: `isKids` false (five rounds is not the Kids length).
- `NightSettings.kids.copyWith(length: five).isKids`: false.
- A save with `cityRush` removed: reads as `cityRush` false and equals `NightSettings()`.
- A save with `cityRush: true, length: 'three'`: length five.
- A save with `cityRush` as `'yes'` or `1`: null.
- Tap on "City Rush": `party_night_settings_v1` contains `"cityRush":true`; tap on "Quick night" saves `"cityRush":false`.
- Chip sizes: the new chips are in `_chipKeys()`, so the existing 48 dp / 14 dp checks at 360x640 and 320x640 in both `HostLook.values` cover them.

Self-check (review-rules part A):
1. Host setups: the new row is part of the setup screen both on a TV and on the menu look; the 360x640 and 320x640 phone checks run in `night_setup_screen_test.dart` (existing, with the new keys added to `_chipKeys`). A phone on "Play on this phone", "Show on this device", a joined phone and a peer one build older are not touched by this change (setup screen and settings only).
2. Kept state: `cityRush` is kept in the settings prefs and round-trips in `night_settings_test.dart` ("City Rush survives a JSON round trip ..."). Nothing is kept when nothing is going on: a save with no key reads as off.
3. Combinations: with a running night the chips are disabled (existing test "a running night shows the settings read-only", which covers the new keys through `_chipKeys`). Pause menu, host away, player away, "Get ready", dropped link, results and leaving do not read the setting; no change there.
4. Stayed inside `allow:` (see the file list in Hand-over).
5. Nothing was overstepped. Not touched: `night_setup_options.dart`, `night_setup_widgets.dart`, `night_setup_options_test.dart`.
6. Looks: the menu and TV looks run in the new loop "at 360x640/menu|tv City Rush is reached by scrolling and locks three rounds" and in the existing loops over `HostLook.values`. No fixed pixel height was added.

## Hand-over

Files changed:
- `packages/party_host/lib/src/night/night_settings.dart`: `cityRush` field, ctor param, `copyWith`, `toJson`, `tryFromJson`, `==`, `hashCode`, `isKids` ignoring City Rush.
- `packages/party_host/lib/src/text/night_setup_text.dart`: `nightType`, `quickNight`, `cityRushNight`, `cityRushHelp`.
- `packages/party_host/lib/src/ui/night_setup_screen.dart`: `_nightTypeRow` (new first row), three-rounds chip disabled while City Rush is on, `_rows` doc updated to six rows.
- `packages/party_host/test/night_settings_test.dart`: five new tests in the `NightSettings` group.
- `packages/party_host/test/night_setup_screen_test.dart`: new keys in `_chipKeys`, `nightType` in `_labelTexts`, three new testWidgets (tap test, City Rush at both phone sizes and both looks, Kids + City Rush).
- `docs/briefs/m17/citynight1/g3x-report.md`: this report.

Checks:
- `tools/mine.sh`: format, analyze and the touched tests. Result: `RESULT: ok: 5 file(s) formatted, 1 package(s) analyzed, 1 package(s) tested`; `OK 163 tests packages/party_host`. No analyzer findings were reported. mine.sh formatted the five changed Dart files, so their text on disk is the formatted version.

Not run: a fail-on-old-code check of the new tests (the runner does this; I did not run it myself). I did not run `tools/check.sh`, which the brief forbids.

## Decisions

- **`isKids` is not the brief's literal formula.** The brief says `copyWith(picker: kids.picker, cityRush: kids.cityRush) == kids`. That fails for a City Rush Kids night: City Rush forces length five, and the Kids preset is three, so the comparison is false. I wrote `copyWith(picker: kids.picker, cityRush: false, length: cityRush ? kids.length : length) == kids`, which ignores City Rush and its length only while City Rush is on. A Kids night with five rounds and City Rush off still reads as not Kids, as before.
- **Save with `cityRush: true` and length three reads as five** in `tryFromJson`, the same rule as `copyWith`. The brief did not say; the other choice was a broken save (null).
- **The "Kids night" chip sets `NightSettings.kids` as before**, which has City Rush off. Pressing Kids therefore turns City Rush off. I did not change `useKids`, since the brief says Kids keeps its preset.
- **The night type row is a private method `_nightTypeRow` returning a `NightSetupRow`,** in the same style as `_rows` and `_rangeRows`. `_rows` is now about 55 lines, over the 40-line guideline. Splitting it is a small follow-up if you want it.
- **Tests are in the existing three test files, as the brief says.** The coding guideline says new tests go in a new file. The allow-list has no new test file, so I extended the existing ones.
- **Quick night keeps five rounds** when pressed after City Rush: the length is not reset to three. The brief only said the Quick chip keeps 3 or 5.
- **The touch-target check** needed no new assertion: the two new chip keys are in `_chipKeys()`, which the existing 48 dp test already walks at both phone sizes and both looks.

## Commit message — a draft

Add a City Rush night type to the night setup

City Rush is a night of five games only. The setup shows a Night type row
with Quick night and City Rush chips; City Rush forces five rounds and
locks the three rounds chip, and shows the Bolts line under the row.
The setting is kept in the night settings prefs as cityRush (missing
reads as off). Kids nights can be City Rush: isKids ignores it.
No game logic yet; the rules wire City Rush in a later job.

## Status row

g3x done: City Rush is a saved night setting with its row in the setup (5 rounds only, Kids still reads Kids); open: no game logic, no CityNight wiring, fail-on-old-code run of the new tests not done here.

## Delete

- none
