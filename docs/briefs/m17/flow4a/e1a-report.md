# flow4a e1a report

tests-first: exempt new provider and crown rule (night_final_test.dart written with the code).

## Files changed
- `lib/src/night/night_final.dart` (new): `nightFinalProvider` (over and, on City Rush, ended early or last stop committed) and `finalChampions` (City: `city.champions()`, Quick: `championsAmong`).
- `lib/src/ui/night_scoreboard_screen.dart`: celebration (initState and listen), the chip, the confetti, the crown set and the row's final text read `nightFinalProvider`; crown set is `finalChampions`, empty before final. The footer and vote keep `isOver`.
- `lib/src/ui/night_scoreboard_widgets.dart`: `_ScoreChip`, `_Scoreboard`, `_ScoreCard` take `isFinal` and `champions`; label, confetti, crown, winner mark and medals follow them.
- `lib/src/night/city_stop_provider.dart`: `run()` commits the stop of the last game when no stop can run (no rounds or every seat away), so the night still becomes final.
- `test/night_final_test.dart` (new): provider tests (Quick, no night, City game 5 pending/committed, ended early) and `finalChampions`; widget tests in menu and tv looks (pending: no crown/confetti; closest to Plaza beats points; Bolts tie-break; shared crown).
- `test/systest/city_night_frame_test.dart`: whole-night test checks no crown before the last stop and the crown on `night.champions()` after `finishStop(5)`.

## Computed values
- Each round: points p1 9, p2 5, p3 2, p1 wins; P1 therefore has the most points and Bolts.
- Plaza case: tokens p1 two tiles short, p2 on the Plaza, p3 one short; champion p2, while `championsAmong` says p1.
- Bolts case: all one tile short; p1 has the most Bolts, so p1 alone.
- Shared case: all one tile short, Bolts equalized with `spend`; all three crowned.

## Checks
`tools/mine.sh`: format, analyze, 46 tests in party_host PASS.

## Questions / suggestions
- The no-stop commit in `run()` is limited to `round >= rules.nightGames` (the last game), as the brief says. A stop that cannot run for an earlier game still does not commit (unchanged).
- The footer ("Back to games") still follows `isOver`, per the brief's list of unchanged readers; it is hidden while a stop runs, but shows in the gap before the stop opens. e1b or a later job may want it on `nightFinalProvider`.
- No new test for the "no stop can run" commit in `run()`; `city_stop_mount_test.dart` was not touched.

## Commit message
flow4a e1a: City Rush night is final only after the last stop

Add nightFinalProvider and finalChampions. The scoreboard shows the
final label, confetti, crown and celebration only once a City Rush
night has committed its last stop, and crowns the Plaza champion
(closest to the Plaza, then Bolts, then shared). A last stop that
cannot run still commits so the night ends. Quick nights unchanged.

## Status row
e1a done: City Rush final scores, crown and celebration wait for the last stop and crown the Plaza champion; open: e1b restart after game 5, footer still on isOver, no test for the no-stop commit.

## Delete
- none
