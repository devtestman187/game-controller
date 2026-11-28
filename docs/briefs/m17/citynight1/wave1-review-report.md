## Summary

Verdict: small fixes
Counts: must 0, should 8, could 1
Top three:
1. packages/party_host/lib/src/city/city_night.dart:88 · the game count rises before a throw at :96, so a failed round leaves the count one higher with no Bolts.
2. packages/party_host/lib/src/city/city_night.dart:181 · lane roads are built without `laneOf`, which the layout and painter read.
3. packages/party_host/test/city/city_night_test.dart:178 · the test named "absent player" moves an unknown id; the absent branch has no test.

## Findings

- **should** packages/party_host/lib/src/city/city_night.dart:88 `_gamesPlayed++` runs before the placing check at :96 can throw, so a throw leaves the count one higher with no Bolts awarded → move the increment to after the awards are computed.
- **should** packages/party_host/lib/src/city/city_night.dart:181 lane districts get no `laneOf`, though board.dart:23-24 says a lane names its corner, board_test.dart:22 sets it, and art/city_layout.dart:108-113 and art/city_painter.dart:111 read it, so a drawn lane would lay out as a corner → pass `laneOf: corner` for the four lane districts.
- **should** packages/party_host/lib/src/city/city_night.dart:102 a team winner id that is not in the night is ignored, so a typo gives no winner and no error → throw ArgumentError for ids not in `_playerIds`, with a test.
- **should** packages/party_host/lib/src/city/city_night.dart:129 `|| token.absent` is a branch that no test reaches and that nothing in this job can set → drop it until stop3a adds the setter together with its test.
- **should** packages/party_host/test/city/city_night_test.dart:178 the test "moving an absent player's token does nothing" moves `'ghost'`, a player with no token, so its name claims what it does not check → rename it to what it checks ("a player with no token does not move and gets no token").
- **should** packages/party_host/test/city/city_night_test.dart:187 no case lets the distance tie-break decide, since p2 and p3 both sit on tile 3 → also move p3 to tile 4 and expect the order p1, p3, p2 (distance beats Bolts: p3 has 2 Bolts, p2 has 3).
- **should** packages/party_host/test/city/rules_test.dart:126 the 'places 5-8' test passes on the old values (the old list already had 1 and 2) and fails on the old code only because the file no longer compiles, so it is a pass-on-old test → rename it to say it pins today's values, or keep it as the only pin and say so in the report.
- **should** packages/party_host/lib/src/ui/night_setup_screen.dart:105 `_rows` runs 51 lines (105-155), over the ~40-line guideline; the g3x report says so and leaves it → move the picker row (141-153) into `_pickerRow`, as `_nightTypeRow` (83-102) does.
- **should** packages/party_host/lib/src/city/city_night.dart:39 the Token entry is over 120 columns, so the file is not dart-formatted at 120 → wrap it the way dart format would.
- **could** packages/party_host/test/city/city_night_test.dart:100 the expected start order repeats `_allStarts` (city_night.dart:174-177) → expose the order from rules.dart, as the g3w report's question 5 suggests, or accept the duplicate.

## Decisions to confirm

- night_settings.dart:88 `isKids` no longer uses the brief's formula; the change is safe: a City Rush Kids night reads Kids, and a five-round Kids night does not. Confirm the formula.
- night_settings.dart (`copyWith`) Quick night pressed after City Rush keeps five rounds, which the brief did not say → owner to confirm.
- night_setup_screen.dart (Kids chip) pressing Kids turns City Rush off, because the Kids chip sets `NightSettings.kids` → owner to confirm.
- night_settings.dart:83 `cityRush` is a noun, but coding-guidelines §4 says booleans read as questions; the brief named it, so Claude decides whether to rename it (e.g. `isCityRush`).
- rules.dart:255 `forNight` calls `CityRules.standard.forPlayers`, not the brief's literal `forPlayers`, because a top-level function has no receiver. The g3w report does not list this; it is safe.
- rules.dart:197-207 the constants 3, 1 and 1 are provisional (Owner 8A and the places 5-8 value) → owner to confirm.
- night_setup_screen_test.dart:98 the g3x brief asked for one new touch-target assertion; none was added, because the new keys are in `_chipKeys()`, which the existing 48 dp loop already walks at both phone sizes and both looks. Accept, or add the assertion.
- city_night.dart:142 `roadOf` throws ArgumentError, which the brief did not name; the doc comment says so; minor.

## Could not check

- docs/briefs/m17/citynight1/run-findings.md does not exist, so there is no runner evidence on whether the new tests fail on the old code. I judged it by reading: the new files fail on old code by not existing, and the other new tests by compile errors.
- The counts in the reports (163 and 229 tests), the tests-first claim and the mine.sh results are not verified: I did not run the test suites.
- I ran `dart analyze` on city_night.dart only: no issues. The other touched files are not analyzed.
- Layout at the phone sizes and both looks: read from the test code, not run.
- The A3 claim that the settings stay read-only during a running night rests on the existing test named in the g3x report; I did not read the whole edit path.
- No docs in the wave describe the night settings or CityNight, so the docs check found nothing to compare; I did not read the PRD.

## Commit message — a draft

Review wave1 of citynight1 (g3x, g3w): findings only

Read g3x and g3w against their briefs, the coding guidelines and the
review rules, and the wave's diff. No code or document is changed.
The report lists 8 should and 1 could findings, most on city_night.dart:
a failed round advances the game count, lane districts lack laneOf,
an unknown team winner is ignored, and the absent-token branch is
untested. Fixes are for a follow-up job.

## Status row

citynight1 wave1 review: done — g3x and g3w reviewed, findings in wave1-review-report.md (0 must, 8 should, 1 could); open — the should findings, and the g3x/g3w decisions to confirm.

## Delete

- none
