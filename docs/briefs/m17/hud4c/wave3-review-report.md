# hud4c wave3 review of job b

## Summary
Verdict: needs Claude
Counts: must 1 · should 8 · could 3
1. The gate-marker check skips the "Time is up" caption, which the report says meets a tablet marker under the test font (city_hud_mount_test.dart:233).
2. Gate markers are narrowed by a guessed 0.6 Fredoka share that nothing measures (city_hud_mount_test.dart:41, :196).
3. "Revealed" never mounts the reveal map, and the dial check only tests its centre (city_hud_mount_test.dart:110; stop_view_test.dart:228, :249).

## Findings
- **must** packages/party_host/test/city/city_hud_mount_test.dart:233 The gate-marker check skips the "Time is up" caption, which the report says meets a tablet 4-seat marker under the test font, so the check is narrowed to pass → check the caption against the markers too, at the Fredoka width, or put the decision to Claude; do not exclude it.
- **should** packages/party_host/test/city/city_hud_mount_test.dart:196 `_fredokaWide` narrows every gate marker to a guessed 0.6 share (`_fredokaMarkerWidthShare`, line 41) that nothing measures, so a marker that is wider in Fredoka can overlap a room unseen → measure the Fredoka marker width the way city_marks_test.dart does for the Plaza pill, or keep the full width and let Claude decide.
- **should** packages/party_host/test/city/city_hud_mount_test.dart:110 `reveal: isRevealed ? …` passes no `before` board or `revealSteps`, so the "revealed" runs draw the static map and no test mounts the HUD over StopRevealMap, though the brief asks for revealed → pass a before board and revealSteps when isRevealed and check the rooms on that map.
- **should** packages/party_host/test/city/stop_view_test.dart:228 `map.contains(timer.center)` checks only the dial's centre, so a dial half outside the map passes; the same at :249 → assert that both the dial's topLeft and bottomRight lie in the map.
- **should** packages/party_host/lib/src/ui/city_stop_view.dart:76 `this.game = 1`, `this.games = 5`, `this.totalSeconds = 30` are literal defaults that duplicate `nightGames` (rules.dart:74) and `stopDuration` (stop_controller.dart:19), and the real caller always passes all three, so a caller that forgets shows "1 of 5" and a 30 s ring without any error → make the three required, or read them from the rules and the controller, and update the test callers that rely on the defaults.
- **should** packages/party_host/lib/src/ui/city_stop_view.dart:64 The constructor now takes 13 named parameters (the job added three), past the 5-parameter rule → group the HUD numbers into one value object passed as one parameter.
- **should** packages/party_host/lib/src/ui/city_stop_view.dart:58 The dartdoc says the timer "reads 'Time is up'", but the dial now reads 0 and the caption sits in the HUD → reword to say the HUD's caption reads "Time is up" and the dial reads 0; line 52 also breaks mid-sentence ("Once the stop is over the" / "map plays") → rewrap it.
- **should** packages/party_host/test/city/city_hud_mount_test.dart:178 The `_gateMarkers` signature line is over 120 columns → wrap it as dart format does.
- **should** docs/briefs/m17/hud4c/b-report.md:1 The report has no Summary and no part A self-check (guidelines §11 requires the six one-line answers), and run-findings.md logs the missing Summary → add the six answers, each with the test that shows it: the mount test covers the TV, tablet and phone frames (A1); no timer or pause state is added (A2, A3, A4, A5); the look is covered by forEachLook (A6).
- **could** packages/party_host/test/city/city_hud_mount_test.dart:87 `_pump` takes six parameters (tester, look, f, seats, isRevealed, hasBanner) → fold the seat count and the two flags into one value object.
- **could** packages/party_host/test/city/city_hud_mount_test.dart:149 The phone flag is computed a third time (city_hud.dart:128, city_map_view.dart:110), so the test can drift from the rule it checks → read the flag from one shared function used by all three call sites.
- **could** packages/party_host/test/city/city_hud_mount_test.dart:202 The first test's body runs about 47 lines with four nested loops → move the per-room checks into a named helper.

## Decisions to confirm
- The caption is left out of the gate-marker check (city_hud_mount_test.dart:233). It is listed only as the report's Question 1, and it hides a possible real overlap.
- The 0.6 gate-marker width share (city_hud_mount_test.dart:41) is an estimate; the report says so, but it decides whether a real overlap can pass.
- The defaults `game = 1`, `games = 5`, `totalSeconds = 30` (city_stop_view.dart:76-78). The brief asked for them, but they duplicate two constants and hide a missed caller.
- The old "timer under the map" check is replaced by "the dial stands in the map", and the new check is centre-only (stop_view_test.dart:222-228, :249). The brief said to change nothing else in these tests.
- "Revealed" in the new file means the static map with the reveal data (city_hud_mount_test.dart:110). The report says so (Question 2); the reveal map with the HUD is untested.
- StopSeatColumn's build is now a bare LayoutBuilder (stop_seat_column.dart:69-70), which the report does not mention. I checked it: `_seatList` returns a SingleChildScrollView, which fills the height it is given in both the row and the stacked layout, so the seats keep their place.

## Could not check
- Test results: I ran no tests or analyzer (read-only job). run.log's combined check has no pass or fail line for this job, and b-report.md gives no analyze result.
- Unused imports in city_hud_mount_test.dart: needs dart analyze.
- The real Fredoka widths of the gate markers and the caption: needs a render with the real font.
- The report's claim that the thumby, banner-render, flow4b and mount tests still pass with the dial digits: I checked by grep only (they find stopTimer and assert no "s left" text).

## Commit message — a draft
review of wave3 hud4c b: findings written

Review only; no code or test changed. Findings: 1 must, 8 should, 3 could.
Open for Claude: the caption skipped by the gate-marker check, the guessed
0.6 marker width, the centre-only dial check, the reveal map untested under
the HUD, the literal defaults in CityStopView, and the missing part A self-check
in b-report.md.

## Status row
hud4c wave3 review of b: findings written (1 must, 8 should, 3 could); open: caption check and marker width (Claude's decision), reveal map under the HUD untested, b's self-check missing.

## Delete
- none
