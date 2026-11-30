# j5 report: the crowned row shows why it won

## STOPPED: the party_host tests could not be re-run to the end
After my last fix, `tools/mine.sh` and `flutter test` both fail at once with "Flutter failed to delete file
...\packages\party_host\build\native_assets\windows\FLAC.dll". Something holds the file, most likely a
`flutter_tester` left over from an earlier run of mine that I cut short with `grep -m1`. I may not list or kill
processes (`tasklist` and `taskkill` need approval). Format and analyze were clean on the last run, after I
removed two unnecessary imports from night_final_test.dart. The tests below were last seen passing in part:
the first full run failed only on the TV-look overflow and on my own 640x360 shared-crown case, both fixed
afterwards. **The final test result is unverified.** Release the lock (end the stray `flutter_tester`) and re-run
`tools/mine.sh`.

## Files changed
- champion.dart: new `ChampionResult` (ids, decidedBy); `ChampionChain.decide`; `champions()` is `decide(..).ids`.
  The deciding step is the one at which the field became one (the first step for a lone entry), else `shared`.
  Empty input gives no ids, decided by `shared`.
- stubs.dart: `ChampionDecider.decide`; `StubChampionDecider.decide`. It now imports `ChampionResult` and
  `ChampionStep` from `night/champion.dart`, so the "stubs read no night code" file doc was changed to say so.
- night_adapter.dart: `NightChampionDecider.decide`; `decideChampions` is `decide(..).ids`.
- city_night.dart: `championResult()`; `champions()` is `championResult().ids`.
- night_final.dart: `finalChampionReason(night, city)` maps decidedBy to the text. It is null on a Quick night
  and before the night is over (`night` is read for that, so it is not an unused parameter).
- night_text.dart: `crownPlaza`, `crownPlazaBolts`, `crownPlazaShared`.
- score_row.dart: `ScoreRowData.subtitle` and `ScoreRowKeys.subtitle`, drawn under the name. It is one line,
  ellipsized, in `frameSmall` and `inkSoft`. With a subtitle, name and subtitle are set at line height 1.
- night_scoreboard_screen.dart, night_scoreboard_widgets.dart: pass the reason down; only crowned rows on the
  final scores get it. The key is `nightCrownReason-<id>`; `nightCrown-<id>` is unchanged.
- city_night_save_test.dart, city_night_test.dart: one-line `decide` on the test deciders.
- champion_test.dart: `decide` tests. night_final_test.dart: `finalChampionReason` tests and scoreboard tests.
  night_scoreboard_champions_test.dart: no reason on a Quick night.

## Layout numbers
- The 68 px winner row with name (32 px) and subtitle overflowed by 7 px in the TV look at the natural line height.
  Line height 1 on both lines fixes it. The row heights did not move (68 px winner, 52 px others, asserted).
- Three shared winners (3 x 68 px + 32 px card padding = 236 px) do not fit the 212 px body of the 640x360 phone
  host (360 - 64 - 84). That overflow of 24 px comes from the existing row heights and was there before this job.
  The all-sizes test therefore uses one winner (decided by Bolts) at TV 960x540, tablet 960x600 and phone 640x360.
  The shared case is checked at 960x540. Open question: should the card scroll on the phone host when three
  winners are shared? I did not change it.
- The subtitle is ellipsized in the 190 px name column, so "Closest to the Plaza, most Bolts" is cut on every
  look; the full text shows only for the shorter reasons. A wider column would move the layout, so I left it.

## Computed values for the expectations
decidedBy: distance 10 vs 4 gives plazaDistance. Distance 4, 4, 7 with Bolts 1, 3, 9 gives bolts, with `b` the
winner. Distance 4, 4 with Bolts 2, 2 gives shared. A lone entry gives plazaDistance. Quick night 5 vs 3 gives
points; 5 vs 5 gives shared. Row heights: winner 68, others 52.

## Questions
1. The tests are added to the existing test files, not new ones (the allow list names these files).
2. arena_results and night_reveal crowns pass no subtitle, so they cannot show one. No separate test.
3. `ScoreRowData.subtitle` could also carry the j6 text, if that job needs a reusable text builder.

## Commit message
remoteshop1a j5: crowned row shows why it won

ChampionChain.decide reports the step that decided the champion (plaza
distance, Bolts, or shared); champions() is unchanged. The final City Rush
scoreboard shows "Closest to the Plaza" (", most Bolts" or ", shared") under
each crowned name via ScoreRowData.subtitle. Quick nights, arena results and
award crowns show nothing. Row heights stay at 68 and 52 px.

## Status row
j5 code and tests written (format and analyze clean); the party_host test run is unverified because a stray process holds FLAC.dll; open: re-run mine.sh, and three shared winners overflow the 640x360 phone host.

## Delete
- none
