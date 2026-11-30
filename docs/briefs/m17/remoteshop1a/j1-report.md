# j1 report: lost night (D1 B)

The owner's first report stays open (two other suspected causes are not touched: host seat missing at "Start the night", >30 s background).

## What changed
- `route_handoff.dart` (new): `RouteHandoff` (holds the new route's future; `RouteHandoff.replace` does the `pushReplacement` with the handoff as the replaced route's result) and `followRoute` (awaits, follows handoffs; a handoff without a future ends the loop with the handoff, not null). Exported in `party_host.dart`.
- `night_start_screen.dart`: `_startNight` takes `Future<Object?>? Function()`, waits with `followRoute`, and drops (`dropIfUnplayed`, which still checks round 0) only when the final result is null. No route opened (empty pick pool) counts as null, as before. `_open` returns `Future<Object?>`.
- `join_screen.dart` `_start`, `puzzle_screen.dart` `_replaceWith`: use `RouteHandoff.replace` (routes are `MaterialPageRoute<Object?>`).
- `games_screen.dart` `openShapeRacePuzzle`, `night_pick_open.dart` `openNightPick`: return `Future<Object?>`, routes `MaterialPageRoute<Object?>` (explicit `push<Object?>`).
- `night_scoreboard_screen.dart`: no change needed (`unawaited(... ?? Future<void>.value())` and `!= null` still compile and mean the same).

## Cause seen
Only the picked path (director/shuffle/playlist/vote) reaches it: the start card's first route is the JoinScreen itself. On the host-picks path the awaited route is ShapeRaceScreen, with the JoinScreen on top of it, so the replace never completed the awaited route.

## Tests-first output (unchanged `_startNight`, test (a), menu look, City Rush on)
```
The following TestFailure was thrown running a test:
Expected: not null
  Actual: <null>
the replaced route did not drop the night
 ... night_start_replace_test.dart line 139
 (a) join -> Start keeps the night at the joinStart frame and after round 1, HostLook.menu, City Rush on
```
Both looks and City Rush on/off failed the same way (4 of 4) before `_startNight` followed the handoff. With the fix: 17/17 in the new file, `night_start_back_out_test.dart` passes, `tools/mine.sh`: ok, 1476 tests in party_host.

## Every pushReplacement / pushAndRemoveUntil in party_host/lib
- join_screen.dart:307 (Start): converted.
- puzzle_screen.dart:246 `_replaceWith` (play again, next puzzle, shuffle, `_changeTeams` in puzzle_pick.dart:241 and the 159/168/175/195 callers): converted. `_changeTeams` is not reachable in a night: a night round's results offer Next alone (night_round_test.dart:246 asserts no `changeTeams`), so (h) "Change teams at round 0" is covered by the chain test of `followRoute` over two replaces in a row (join -> round -> replace) and not by a button.
- night_reveal_screen.dart:114: not converted. Reached only after the last round is recorded (`night.isOver`), so the night has round > 0 and `dropIfUnplayed` does nothing.
- game_screen.dart:289 and puzzle_screen_results.dart:28 (`_showAfterNight`), puzzle_pick.dart:231 (`_next`): not converted. `pushAndRemoveUntil` completes the removed routes with null, but each is called only after `endNow(result)` / `recordRound` ran, so the round is recorded (> 0) and nothing is dropped. Read at the lines above each call.

## Tests (new file night_start_replace_test.dart, real WebSocket phones via `addPhone`, phones press A on the join screen)
- (a) 4 tests: menu and TV look x City Rush on/off: night alive at the join screen, at the round-1 frame after Start, and after `recordRound`; the city night follows the setting. Values: 2 phones (`phone-1`, `phone-2`), points `{phone-1: 3, phone-2: 1}`, round after record 1.
- (b) is the City Rush off half of (a). (i) is the TV look half of (a); no phone-host look (shareView) was tried.
- (c) Escape at the join screen drops. (d) Escape in round 1 drops; the frame arrow `hostTitleBarBack` on Shape Race's pick (host-picks card, 2 phones) drops: the join and round screens draw no frame arrow.
- (e) solo path (1 phone: no join screen, drops on Escape) and the host-picks path (drops on Escape).
- (f) a pop at round 1 keeps the night. (g) the whole tree gone while the join screen waits: no throw, night stays.
- (h) `followRoute`: two replaces then a pop gives null; a handoff with no future returns the handoff; a plain result comes back unchanged.
- Mutation: the tests-first run above is the mutation (without the `followRoute` call in `_startNight`, (a) fails).

## Questions / suggestions
1. The test file wraps `systestWidgets` locally to unmount the screens before the container closes (timers read the closed container otherwise). Other systests mount nothing with a JoinScreen; `systest_support.dart` could do it for all.
2. Teams, Change teams and the phone-host looks ("Play on this phone") are not run through the real socket path here.

## Commit message
j1: a replaced round route keeps the unplayed night alive

The join screen's Start replaces itself with the round, which completed
the route the night's start card awaited and dropped the night at
round 0. RouteHandoff passes the new route's future on and followRoute
waits for it; only a pop of the last route drops. Tests drive a real
phone host on both looks, City Rush on and off.

## Status row
j1 lost night: done (picked-path replace no longer drops the night; B-032 back-outs still drop); open: the owner's first report (host seat missing, >30 s background), phone-host looks not driven.

## Delete
- none
