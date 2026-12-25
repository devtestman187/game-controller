# Thumb Party system test plan

## 0. Status box (read this first when resuming)

| Field | Value |
|---|---|
| Last updated | 2026-12-02 (branch m17; regression cases C1-C19 added in plan1) |
| Current phase | M17b: City Rush build batches; live state in docs/briefs/m17/STATUS.md |
| Next step | see the Resume line at the top of docs/briefs/m17/STATUS.md. Open gaps: settle() in packages/party_host/test/systest/systest_support.dart still waits one real 40 ms per socket settle; until() now ends it early when its condition holds (tooling1 tl2, f1; suite still 10 s, cause unmeasured); real shared_preferences file untested (checklist D3 covers it on a device). |
| Owner decisions pending | None blocking for S3, the probe or S1. Old-build APKs are done (Nov 27), so the Dec 20 action is cleared. Pending: the Pixel Tablet setup check (Android version, `adb shell wm size` and `wm density`, stays connected) before roadmap 7; the iPad lock experiment is not decided (roadmap 4) |
| Built since Nov 27 | guards1 (Dec 1, 17 jobs, not pushed); remoteshop1a2 (Dec 1: harness fix, k3 caption, k4 map-stop music hold); remoteshop1a (Nov 30: host-side, lost night fixed on the picked path); cityS1 (Nov 30: City Rush system play tests, 7 scenarios over a real WebSocket); audio6a (Nov 30: City Rush music and sounds, 3 synced theme stems); hud4c (Nov 30: stop screen HUD over the map); flow4b (Nov 30: TV tile-by-tile stop reveal with overtakes) |
| Last full system run | 2026-12-10, phonehost: `tools/emu-night.sh --phone-host` on the m7_android12 emulator passed 3 runs in a row (111-113 s, each started on an already-running emulator, which the script now stops and boots fresh), and `tools/emu-night.sh` on the m8_pixel_tablet emulator passed as a regression (`PASS emulator night (93s, emulator-5554)`). Real phones and the network: the m17.1 device-test list is still the nearest thing (sections 2 and 6) |

Decisions taken (owner, 2026-11-27):
- Q1 tablet: a Pixel Tablet, latest generation. Android version is recorded at setup. Assume it stays connected to this PC (USB or adb over Wi-Fi); checked once at setup.
- Q2 yes: the agent runs the emulator probe from a terminal tab; no owner hands.
- Q3 golden tool: plain `matchesGoldenFile` on pinned CI ubuntu.
- Q4 the owner approves golden diffs, but the agent triages them first and sends only real changes, batched.
- Q5 an emulator job of 15-25 min in GitHub Actions on tags only is OK.
- Q6 dark mode and accessibility are out of scope for now.
- Q7 keep the m16.3 phone and m16.6 TV builds durably. Fact found after review: no APK was stored anywhere before Nov 27. The m16.3 and m16.6 GitHub releases carry only the Windows zip; `release.yml` builds AABs only, into the `play-bundles` artifact with `retention-days: 30` (`.github/workflows/release.yml:125-129`), so m16.3's copy expires around Dec 24. Old Android builds were not kept before Nov 27. Done Nov 27: the one-off rebuild of phone and TV APKs from tags m16.3 and m16.6, attached to those GitHub releases and copied to a local archive folder on this PC (see the "Old-build APKs" row). Still open: a step in `release.yml` that attaches the APKs on future tags (roadmap 3b). An old iOS build cannot be kept (TestFlight expires), so an old-iPhone check may be impossible. The agent-run old-phone check is no longer blocked (the m16.3 APK exists; m16.3 was released Nov 24, build 1429).
- Q8 iPad: the owner wants it locked to landscape. Status after review: an experiment, not decided (roadmap 4); the fallback is to keep all four orientations and make the layout cope.
- Q9 zero owner-hands time per tester build by default. Owner time is requested only in the narrow cases in section 6, asked once, batched, with the reason and a rough duration.

How to update: change the tables here and tick roadmap rows (section 5) in the same commit as the work. Add a dated entry to the run log. A later session reads this box, then section 5 for the first unticked row.

State of each item (update state, commit and batch folder as work lands):

| Item | State | Commit | Batch folder |
|---|---|---|---|
| S1 systest gap batch | done Nov 27: 12 tests in packages/party_host/test/systest/, verify PASS | 3cbc2002 (tests), 4950ad13 (docs) | docs/briefs/m17/systest |
| cityS1 City Rush system play tests | done Nov 30: 7 scenarios over a real WebSocket, see docs/briefs/m17/cityS1/REPORT.md; party feel checklist in 2b (hand, owner) | see REPORT.md | docs/briefs/m17/cityS1 |
| S2 layout matrix tests | not started | - | - |
| S3 device checklist file | done | f4077333 | - (docs/test/device-checklist.md) |
| Emulator probe (roadmap 2) | done: WHPX works; AVDs m7_android12 and m8_pixel_tablet boot headless in ~32-37 s; 10.0.2.2 reachable. Gotcha: run `adb shell wm size reset` and `adb shell wm density reset` first (a leftover 75% override was found) | 865b74c2 | - (docs/test/emulator-probe-2026-11-27.md) |
| Old-build APKs (Dec 20 dated action) | done Nov 27: m16.3 (0.14.0, build 1429) and m16.6 (0.16.6, build 1737) phone+TV APKs attached to those GitHub releases, debug-key signed ("-testsigned", not Play-installable), archived at the AI folder/old-builds/<tag>/ | - | - |
| iPad landscape lock (code item) | not started | - | - |
| L1a golden harness + 5-8 stable screens | not started | - | - |
| L1b City Rush map goldens | not started | - | - |
| L2 emulator runs (probe first) | not started | - | - |
| L3 Pixel Tablet periodic run (also a device test of the shared_preferences disk file, S1 note 3) | not started | - | - |
| L3b Pixel Tablet + Windows dev TV real-Wi-Fi night (unverified idea) | not started | - | - |
| L4 iOS simulator runs | not started | - | - |
| L5 hardware-only list (deferred, section 4) | n/a | - | - |

S1 notes (Nov 27):
1. The helper lives in packages/party_host/test/systest/, because party_host cannot import connection/test.
2. The grace tests run over a WebSocket with a fake clock plus 40 ms real waits. That is a moderate CI flake risk. To-do: poll on a condition instead.
3. The disk save uses a DiskPrefs stand-in writing to a real temp dir. The shared_preferences plugin file itself still needs a device test, so it is added to L3 above.
4. An old phone must list the layout and status capabilities, or it gets no labels.

Exact command per layer (rows marked "planned" do not exist yet; replace with the real command when built):

| Layer | Command | Where |
|---|---|---|
| Everything automated today | `bash tools/check.sh` | repo root |
| One package | `cd packages/connection && dart test` (Flutter packages: `flutter test`) | package folder |
| Load measure | `bash tools/load8.sh` | repo root |
| Smoke | `bash tools/smoke.sh` | repo root; full steps from an agent terminal tab, not the sandboxed shell |
| S1 systest | planned: `cd packages/party_host && flutter test test/systest` | |
| S2 layout matrix | planned: `flutter test test/layout` in controller_app and party_host | |
| L1 goldens | planned: CI job "goldens"; update by the manual "update goldens" workflow | GitHub Actions |
| L2/L3 integration | planned: `flutter test integration_test -d <device>` | agent terminal tab (adb device or emulator) |

Run log path: the "Run log" section at the bottom of this file (one dated row per full or partial run, with the suite components that existed at that time). Raw outputs, if kept, go in `docs/test/runs/<date>/`.

## 1. What is tested today

| Layer | What it covers | Where | Runs |
|---|---|---|---|
| Unit / logic | Protocol, game rules, night save, snapshots | `packages/*/test`, `controller_app/test` | `tools/check.sh`, CI, Codemagic |
| Widget | Screens with fakes. Some layout checks exist: narrow width plus large text (`controller_app/test/connect_narrow_test.dart:34`), `night_result_fit_test.dart`, `packages/party_host/test/award_explanation_size_test.dart`. No systematic size matrix | `controller_app/test`, `packages/party_host/test` | same |
| Headless multi-client | Real `HostServer` on localhost WebSocket or in-process link (`packages/connection/test/helpers.dart`, `startHost()`), real `ControllerClient` / `ServerGameHost`. About 48 tests (owner count): `player_away_test`, `host_away_test`, `reconnect_test`, `choice_round_test`, `choice_round_pause_test`, `choice_fallback_test`, `choices_gate_test`, `load_eight_phones_test` (measure with `tools/load8.sh`). `wire_phone.dart` is a raw-frame phone that sees frames as the host wrote them | `packages/connection/test` | same |
| Night vote and save (party_host) | 5 s vote, tie, nobody votes, double start, countdown, one capable phone via a real server; mid-night resume, round 0 and ended nights not resumed (FakePrefs only) | `packages/party_host/test/night_vote_test.dart` (:108 close, :125 nobody, :140 tie, :172 double start, :192 countdown), `night_save_test.dart` (:79 resume, :109 round 0, :119, :135 ended) | same |
| Smoke | Windows dev TV (`tools/tv-dev.sh`) plus one simulated phone (`packages/connection/bin/sim_controller.dart`), log-line asserts. `--emulator` adds an Android emulator via `tools/emulator.sh` (adb) | `tools/smoke.sh` | by hand. On this PC the flutter tool crashes silently, so disconnect, reconnect, frames and emulator steps are skipped (`docs/dev-tools.md:403`; the same paragraph says tv-dev.sh ended the crash for the early steps and the skip rule still stands) |
| CI (GitHub) | Ubuntu: format, analyze, `tools/coverage.sh` (all package tests once), controller and TV APK builds. Windows: release build. No emulator | `.github/workflows/ci.yml` (Flutter 3.47.8) | push to main, PRs (docs-only skipped) |
| Codemagic | Mac: protocol, connection, controller_app tests, then unsigned or signed iOS build | `codemagic.yaml:59-61` | main (manual since Nov 26), tags |
| Hand-run integration | One test only: sound | `tv_test_app/integration_test/sound_test.dart` | by hand |
| Emulator night | `tools/emu-night.sh`: the real TV app booting on the Android emulator, then the systest five-game City Rush night drawn by the Android engine. Phones are fake WebSocket clients of a host on the device (localhost); no real phones, home network or controller app. PASS needs the boot line, the crown line and a green test run inside the 420 s cap | `tools/emu-night.sh`, `tv_test_app/integration_test/city_night_emu_test.dart`, `tools/tests/emu-night-test.sh` (self-test, no emulator), `tools/tests/emu-night-lock-test.sh` (heavy-lock cases, no emulator) | every feature's gate, run by main from a terminal tab (the flutter tool crashes in the sandboxed shell) |
| Godot game (`newgame/`) | GDScript tests (`test_*.gd`): party, join, race, rally, shape and town areas | `newgame/tests/`, run by `tools/newgame-tests.sh` | the `newgame` check (needs `GODOT`; see `docs/dev-tools.md`) |
| Manual device tests | Owner on real Android TV, Windows TV, Android and iPhone/iPad phones, home Wi-Fi | m17.1 list (section 2), older `docs/checklists/m*.md` | per tester build |

Not present: golden tests (no `matchesGoldenFile`), patrol, flutter_driver, any CI emulator, any real mDNS test (discovery is `FakeDiscovery`, `controller_app/test/support/fakes.dart:230`).

Facts the plan relies on (checked in code):
- Grace is 30 s on both sides: `packages/connection/lib/src/server_game_host.dart:55`, `controller_app/lib/src/host_grace.dart:6`.
- `protocolVersion` is 1 (`packages/protocol/lib/src/version.dart:6`), same in m16.3 and m17.1, so the mismatch message cannot be triggered on devices this build.
- The phone app is landscape-only: `controller_app/lib/main.dart:21`, Android `sensorLandscape` (`AndroidManifest.xml:21`), iPhone landscape; iPad lists all four orientations for App Store rules but is forced to landscape at run time (`Info.plist:76-82`; iPhone `:67-71`). The TV app is `landscape` (`tv_test_app/android/app/src/main/AndroidManifest.xml:25`). So the size matrix is landscape only.

## 2. Gap map (m17.1 device-test list)

| Item | Status | Why |
|---|---|---|
| Full night, 3+ phones, non-Vote picker modes | Partly | Headless choice rounds and 8-phone load exist; no party_host night with 3+ real clients |
| Full night, Vote mode, 3+ phones | Gap | Server-backed vote test uses one capable phone (`night_vote_test.dart` ~:217-280) |
| Phone drops during a vote | Gap | No test |
| Old phone (no `choices` capability, `OldPhoneChoices`, `packages/connection/lib/src/choice_fallback.dart`) in a party_host night | Gap | Raised as a "should" review item in `docs/briefs/m17/phone1b/REVIEW.md:31`. The connection-level fallback is tested; the party_host path is not |
| TV restart resume, logic | Partly | Resume tested with FakePrefs only; no real-disk save |
| TV restart resume, real process on Android TV and Windows | Manual-only | Needs a real TV process kill |
| Drop under and over 30 s grace | Covered at logic level (`player_away_test` with 5 s grace, `reconnect_test`); on device manual-only | Smoke steps skipped on this PC |
| "Search again" | Partly | Widget tests with FakeDiscovery (`home_view_test.dart`, `phone_home_screen_test.dart`); real mDNS is manual-only |
| Kids preset / settings reset | Partly | Logic and widget tests; persisted settings on a real device are manual |
| Old app vs new app pairing | Manual-only | Protocol version equal, so only a real m16.3 phone with an m17 TV (and the reverse) shows it. Not blocked: the one-off rebuild of the m16.3 APK is done Nov 27 (see the "Old-build APKs" row; section 7 item 10) |
| Overlapping or clipped text on other screen sizes | Partly | A few fit tests; no matrix (S2, L1) |

## 2b. Party feel (hand checklist, City Rush)

The system tests (docs/briefs/m17/cityS1) prove the rules and the wire. They cannot say whether the night feels like a party. Play one real night (TV, 2-4 phones) and tick each line. A "no" is a walkthrough flag: reported, not auto-fixed (owner 4A).

- [ ] Start to first game: from the start card to the first game takes under 20 s with no dead screen.
- [ ] Every phone always shows something to do or a clear "wait" line; nobody stares at a blank phone for more than 5 s.
- [ ] A vote or a stop pick is acknowledged on the phone at once (tap feedback) and on the TV when the round ends.
- [ ] The stop reveal is readable from the sofa: who built, who saved, whose token moved; no one has to ask.
- [ ] The gate winner knows what the gate does and the rival knows why they got the offer.
- [ ] A phone that locks its screen or drops and returns rejoins without the host touching anything, and its player is not lost.
- [ ] The crown and the last standings make the winner obvious; the losers still get a laugh, not a shrug.
- [ ] "Play again" starts a fresh night with no leftover Bolts, tokens or crown.
- [ ] Nothing in the night makes one player wait while others do all the work for longer than one game.
- [ ] The whole night length feels right for the chosen length (3 or 5 games); note how long it took.

## 2c. Regression cases since cityS1 (added Dec 2)

Cases from the batches built after cityS1, for the next full run. "Automated?" names the systest file in `packages/party_host/test/systest` that covers the case (checked by title), or says not automated yet, or "not in systest" with the unit or widget test that covers it.

| Id | Play | Must see | From batch | Automated? |
|---|---|---|---|---|
| C1 | A City Rush night with 2+ players | The night continues into round 1 (`packages/party_host/lib/src/city/night_adapter.dart:89-93`, `night_start_screen.dart:41-44`) | remoteshop1a | partly: `phone_host_night_test.dart` (whole night, two remote phones) |
| C2 | Save a stop on a phone that is away | The save sticks; a phone gets 30 s before it counts as away (`packages/connection/lib/src/choice_round.dart:156`, `packages/party_host/lib/src/city/stop_controller.dart:24`, stopGrace) | remoteshop1a | partly: `stop_drop_rejoin_test.dart` (title only checks the default Save; the made save is not asserted) |
| C3 | Every phone locks in | The reveal starts after the last phone locks in: a hold of 5 s, capped by the stop's time left (countdown1; `packages/party_host/lib/src/city/stop_controller.dart`, lockInHold, was 2 s before) | remoteshop1a | partly: `stop_lock_hold_wire_test.dart` (title only checks the hold closing by itself; the hold's length is asserted by `stop_countdown_wire_test.dart`, countdown1) |
| C4 | Finish the last game of a night | The crown reads "Closest to the Plaza" (`packages/party_host/lib/src/text/night_text.dart:59`, crownPlaza; `packages/party_host/lib/src/ui/night_scoreboard_widgets.dart:189`); scoreboard layout fits | remoteshop1a, flow4b | partly: `night_end_restart_test.dart` (crown, not the wording) |
| C5 | A local winner gates a remote rival | The gate banner clears; the seat list shows the gate location (`packages/party_host/lib/src/ui/city_stop_panel.dart:128`, `:132`; the banner at `:192-200`); the banner does not cover the countdown (no line found) | remoteshop1a, flow4b | partly: `gate_test.dart` (banner and gate only) |
| C6 | Start card with a phone that has no seat | The start card waits for a seat (`night_start_screen.dart:176`, the no-seat comment) | remoteshop1a2 | not automated yet |
| C7 | A map stop | A map stop silences the lobby music (`packages/party_host/lib/src/ui/city_stop_panel.dart:71` calls `holdSilent`, `packages/party_host/lib/src/ui/lobby_music.dart:135`) | remoteshop1a2 | not automated yet |
| C8 | A night with a crown reason | The crown reason is shown in full (`packages/party_host/lib/src/ui/night_scoreboard_widgets.dart:189`, the row's subtitle: `score_row.dart:153`) | remoteshop1a2 | not automated yet |
| C9 | A tie on level | "Same level again" shows only when true (`packages/party_host/lib/src/night/night_captions.dart:43`, the phrase; `packages/party_host/lib/src/night/night_director.dart:118-119`, the reason is `steady` only when the tier equals last round's) | remoteshop1a2 | not automated yet |
| C10 | A phone away over 30 s in game 1 | The night goes on, and the phone's row is greyed rather than away (`packages/party_host/lib/src/night/party_night.dart:69`, the roster rows the night keeps) | remoteshop1a2 | partly: `night_grace_save_test.dart` (night goes on with a greyed row after 30 s) |
| C11 | A phone joined to a screen | The screen stays on while a controller is connected (`packages/party_host/lib/src/keep_awake.dart:34-35`, KeepAwakeNotifier) | remoteshop1a2 | not in systest (unit test `keep_awake_test.dart`) |
| C12 | City Rush play | City Rush music and stingers play (`packages/party_host/lib/src/city/city_audio.dart:149`, the theme; `:185`, the stingers) | audio6a | not automated yet |
| C13 | The stop screen | Shows title, dial and legend (`packages/party_host/lib/src/ui/city_stop_view.dart:138-145`, the HUD; class doc `:51`) | audio6a | not automated yet |
| C14 | The stop reveal | Roads appear tile by tile with an overtake pop-up (`packages/party_host/lib/src/ui/stop_reveal_map.dart:92`, the hold with `revealOvertakeExtraMs`; the pop-up at `:108`) | audio6a, flow4b | not automated yet |
| C15 | The phone shop | Shows Bolts and why Build is greyed (`packages/party_host/lib/src/ui/local_shop_panel.dart:80`, the Bolts reason; the balance line at `:190`) | audio6a | not in systest (widget test `packages/party_host/test/local_shop_panel_test.dart:293`) |
| C16 | The stop HUD | Shows dial, legend and the locked-in counter (`packages/party_host/lib/src/ui/city_stop_view.dart:138-145`, the HUD with `locked:` at `:143`) | hud4c | not automated yet |
| C17 | The stop screen with seats | The seats fit (`packages/party_host/lib/src/ui/stop_seat_column.dart:140`, the rows planned from the height given) | hud4c | not automated yet |
| C18 | The phone shop | Shows Bolts and road (`packages/party_host/lib/src/text/shop_text.dart:52`, the road line; `:61`, the Bolts line); landscape shop cards fit (widget test local_shop_panel_test.dart:351) | hud4c, flow4b | not in systest (widget test local_shop_panel_test.dart:351 covers the landscape fit only) |
| C19 | The Last round screen | Escape does nothing (screen: `packages/party_host/lib/src/ui/last_round_beat.dart:9`; the Escape binding is empty while the beat is up: `packages/party_host/lib/src/ui/night_scoreboard_screen.dart:181-183`) | hud4c | not automated yet |

## 2d. Wind-Up Rally play cases (batch 4, added Dec 13)

Play cases for the Wind-Up Rally night slices (plan batch 4, slice 4g). They are written before the code they test: red until slices 4c, 4d-2 and 4e land, then green. Fixture names describe the host and the phones.

| ID | scenario | expected | fixture | test file |
|---|---|---|---|---|
| W1 | A night that includes Wind-Up Rally, not as the last game | Each human's night points follow the places RallyHostView reports: 5, 3, 2, 1 for the first four places | tablet host, 4 phones, pool with Wind-Up Rally | packages/party_host/test/systest/wind_up_rally_night_test.dart |
| W2 | Start a night on the Kids preset with Wind-Up Rally in the pool | The rally runs 3 laps with Strong steering help | tablet host, Kids preset, 2 phones | packages/party_host/test/systest/wind_up_rally_night_test.dart |
| W3 | Tablet host with Wind-Up Rally in the default pool | The setup offers Wind-Up Rally, and the pick can choose it | tablet host, default settings, 2 phones | packages/party_host/test/systest/wind_up_rally_night_test.dart |
| W4 | Phone host, default pool | The setup offers Wind-Up Rally, and the pick can choose it | phone host, default settings, 2 phones | packages/party_host/test/systest/wind_up_rally_night_test.dart |
| W6 | Phone host, a rally round | Each phone's view follows its own car (playerId set, wholeMatch false); the round plays and pays by the places | phone host, pool with only Wind-Up Rally, 2 phones | packages/party_host/test/systest/wind_up_rally_night_test.dart |
| W7 | Set Car size to 50%, run a Wind-Up Rally race | The race view and the phones' snapshots carry 0.5. The Kids settings keep 100% | tablet host, 2 phones | packages/party_host/test/systest/wind_up_rally_night_test.dart |
| W8 | A Wind-Up Rally race on a phone (the race bar), then its results card | The bar is up while the race runs, never more than one message under it, and nothing of the bar or a message once the results card is up | phone host, one own player | packages/party_host/test/systest/race_bar_cases_test.dart |
| W9 | Between games, change Laps from the TV Settings screen (remote), then start the next Wind-Up Rally race. A player pad presses A on Settings | The pad cannot open the screen. The remote can, Laps saves as 3, and the next race runs 3 laps | TV host, shuffle pick, pool with only Wind-Up Rally | packages/party_host/test/systest/race_bar_cases_test.dart |
| W5 | Set the night's Drift to Slow (the default and the Kids preset are Normal), then run a Wind-Up Rally race | The race runs on Slow: a drift starts after a 0.45 s hold and tier 1 comes at 0.5 s of drift | tablet host, 2 phones | packages/party_host/test/systest/wind_up_rally_night_test.dart |
| W10 | Wind-Up Rally look switched on (New look), 20 s of a race replayed through the board painter (frame-time probe, not a systest) | The engine's build and raster p90 are each 16.7 ms or less; the probe prints `CLAY_FRAMES build_p50 build_p90 raster_p50 raster_p90` | emulator night (probe), 8 computer cars on loopA, no phones | tv_test_app/integration_test/rally_look_probe_emu_test.dart |

guards1, tools6, docs1, tune5: no gameplay change; regression only.

### Host away over 30 s in a party night (hostaway1, added Dec 4)

From solo playtest S4 and S11: hiding the phone host app for more than 30 s during a City Rush night used to land on the game picker with the night and the City night gone. Automated in `packages/party_host/test/systest/night_host_away_test.dart` (widget harness with a fake host service, a HostPresence on an injected clock). The phones' wire is the fake's `hostAways` and `viewEnds`.

| Id | Play | Must see | From batch | Automated? |
|---|---|---|---|---|
| H1 | Game 1 on its results card, host app hidden 60 s | Still on the results card; night round 0 and the City night kept; hostAways [30, null]; no view_end; Next leads to the scoreboard | hostaway1 | night_host_away_test.dart |
| H1b | As H1 on a Shape Race results card | Same as H1 | hostaway1 | night_host_away_test.dart |
| H2 | Game 2 playing, hidden 60 s | view_end abandoned; the night's scoreboard shown; round and gamesPlayed unchanged; the line "The game ended because you were away too long."; Start plays game 3 and the night crowns after 5 counted games | hostaway1 | night_host_away_test.dart |
| H2v | As H2 with the vote as picker, and a second abandon in the replayed game | The vote runs once per slot: a replayed slot reuses its settled vote, so no second vote runs after either abandon; the night still crowns | hostaway1 | night_host_away_test.dart |
| H3 | Game 1 playing, hidden 60 s | The night's start card with the same line; night (round 0) and City night kept; Start plays game 1 again to its end: scoreboard, round 1, City gamesPlayed 1 | hostaway1 | night_host_away_test.dart |
| H3b | As H3 with Shape Race as game 1, through the join screen | Same as H3 | hostaway1 | night_host_away_test.dart |
| R1 | Hidden 20 s in a night | The round resumes; night kept; hostAways [30, null]; no view_end | hostaway1 | night_host_away_test.dart |

### fixes5 cases (added Dec 4)

City music after a sound engine restart (X3), TV Start focus (X2), a phone dropping and returning on the join screen and in a TV-host stop (X4), and the frame-times readout. The ids are for this feature (fixes5 R1 is not hostaway1's R1). M1 to M6 are unit tests in `packages/party_host/test/city_audio_test.dart`, with a fake player and a fake backend. Tests cannot hear the music, so a real device check stays: on a phone host, hide the app during a stop and show it again.

| Id | Play | Must see | From batch | Automated? |
|---|---|---|---|---|
| M1 | The theme is playing, then the sound engine restarts | One new 3-stem start, in step; 4 live sources and none left over; the old sources forgotten once | fixes5 | city_audio_test.dart (fails before the fix: no second start after the restart) |
| M2 | The build loop is playing, then the engine restarts | Exactly one new voice | fixes5 | city_audio_test.dart (fails before the fix: no second start after the restart) |
| M3 | A stop with a fade, and no restart | No forget and no second load: a healthy engine never reloads | fixes5 | city_audio_test.dart |
| M4 | The engine restarts but is still down, then restarts again once it is up | No throw and no start the first time; the music comes back at the second restart | fixes5 | city_audio_test.dart |
| M5 | A restart while a load is in flight; a restart after dispose; a one-shot event | Exactly one start; dispose after a restart does not throw; a restart after dispose does nothing (no forget, no load); a one-shot `onEvent` still plays | fixes5 | city_audio_test.dart |
| M6 | The start throws once after a restart | Nothing escapes; the next restart brings the music back | fixes5 | city_audio_test.dart |
| F1 | TV look, Start card open with an empty roster, then a phone joins (Shape Race Start, the director picker's Start, and City Rush on) | Focus is on the Start button, and Select starts the night; the same with Enter | fixes5 | not automated yet (night_start_focus_test.dart, slice 2) |
| F2 | Focus moved to the setup button by the D-pad while waiting, then a phone joins | Focus stays on the setup button | fixes5 | not automated yet (night_start_focus_test.dart, slice 2) |
| F2b | The default focus was on another button at mount, no D-pad move, then a phone joins | Start still takes the focus at the join | fixes5 | not automated yet (night_start_focus_test.dart, slice 2) |
| F3 | A double Select on Start | One night starts (the `_isStarting` guard) | fixes5 | not automated yet (night_start_focus_test.dart, slice 2) |
| F4 | Control: a roster present when the card opens | Start has the focus at once | fixes5 | not automated yet (night_start_focus_test.dart, slice 2) |
| D1 | A real WebSocket phone on the join screen drops and returns, on a TV host and on a phone host | The phone keeps its side, shows as away, then is back; Start is not blocked; the night starts with it in it | fixes5 | yes: `join_drop_return_test.dart` (TV host and phone host; a drop, a return, and Start while away) |
| D2 | TV host (no local player): a locked Build phone drops 3 s during the stop and returns; another is away past 30 s | The first keeps its lock and builds; the second gets Save | fixes5 | yes: `stop_drop_rejoin_tv_test.dart` (TV-host twins; three remote phones, since there is no local player) |
| R1 | The frame-times switch in Look and sound | Off by default and saved on the device; the frame line is absent when off and present over the stop map and the reveal map when on; the map fills the same rect; in the TV look the switch is reachable and toggled with arrow keys and Select | fixes5 | not automated yet (slice 2, if the owner approves the readout) |

### countdown1 cases (added Dec 4)

The hold before a build stop closes is 5 s, capped by the stop's time left (owner decision, Dec 1), and every connected remote phone is told its time left (`endsInMs`). Real WebSocket phones over the system-test rig; the timers run on the test's fake clock and the host's time left on a real stopwatch, so the cases that read a number move both. Written before the lib work; CD1, CD2, CD4, CD6b, CD7, CD8, CD10 and CD11 failed on purpose then; all pass now, and CD3, CD5, CD6 and CD9 were controls.

| Id | Play | Must see | From batch | Automated? |
|---|---|---|---|---|
| CD1 | Every remote phone locks in | Each phone's last offer has `endsInMs` about 5000 and locked true; the stop is still open at 4.2 s of the hold and closed by about 5.5 s (not 2 s) | countdown1 | `stop_countdown_wire_test.dart` |
| CD2 | Phone 1 undoes its lock about 2 s into the hold | Every phone (phone 2 too) gets an offer with the real time left (well above 5 s); the stop does not close at the old hold end | countdown1 | `stop_countdown_wire_test.dart` |
| CD3 | Phone 1's undo arrives after the round was closed | No crash; one reveal; each phone gets the end message once (control) | countdown1 | `stop_countdown_wire_test.dart` |
| CD4 | A locked phone drops and returns during the hold | It is offered the round again with `endsInMs` about the hold's time left, locked true; the stop closes at the original hold end | countdown1 | `stop_countdown_drop_test.dart` |
| CD5 | A phone is away and unlocked while the others lock | No hold; the others see the real time left; the away seat's default lands at the stop's deadline (control) | countdown1 | `stop_countdown_drop_test.dart` |
| CD6 | Gate pick round: the winner locks | No hold and no resend to any phone; the pick round stays open (control) | countdown1 | `stop_countdown_drop_test.dart` |
| CD6b | The build round after the gate pick, every seat locks | As CD1: every phone is told about 5 s | countdown1 | `stop_countdown_drop_test.dart` |
| CD7 | Pause with about 3 s of the hold left, then resume | Every phone gets paused true and `endsInMs` about 3000; after resume the stop closes about 3 s later | countdown1 | `stop_countdown_pause_test.dart` |
| CD8 | The host seat locks last (phone host, and TV host with a keyboard seat), then undoes | The hold starts (phones told about 5000); the undo gives every phone the real time left | countdown1 | `stop_countdown_wire_test.dart` |
| CD9 | The stop ends after a hold | No timer or frame is left pending (the harness's teardown check; control) | countdown1 | `stop_countdown_drop_test.dart` |
| CD10 | An undo sent right as the countdown starts | Every phone ends on the real time left; no hold is left running | countdown1 | `stop_countdown_wire_test.dart` |
| CD11 | Every seat locks with about 3 s of the stop left | Phones are told about 3000 (never 5000); the stop closes at its own deadline, once | countdown1 | `stop_countdown_pause_test.dart` |

### opening1a cases (added Dec 4)

The "Meet the city" opening runs on a City Rush night between "Start the night" and game 1 (long version 20 s, short 8 s). The cases drive the real start card on a TV host (remote phones only) and on a phone host (its own player), on fake time. Remote phones are the fake host's controllers, so traffic to them is counted by type on the fake game host. The cases are written before the opening exists and use only its contract: `Key('openingScreen')`, `Key('openingSkip')`, `Key('openingShort')`, `Key('nightShowIntro')`, the prefs key `opening.longSeen` and the words of the mockups. Written before the lib work; OP1, OP2, OP3, OP4, OP7, OP8, OP9, OP10, OP12 and OP13 failed on purpose then (no `openingScreen`); all pass now, and OP5, OP6 and OP11 were controls.

| Id | Play | Must see | From batch | Automated? |
|---|---|---|---|---|
| OP1 | City Rush, 4 players, TV host: Start the night | The opening shows before the puzzle pick or join screen; the flow is still at stage setup and no round has started; after 20 s of fake time game 1 opens as today | opening1a | `opening_night_test.dart` |
| OP2 | Skip on beat 2 (about 5 s in), by tap or by Enter on the focused button | The opening closes at once, game 1 opens, the night and the City night stay saved | opening1a | `opening_night_test.dart` |
| OP3 | Back or Escape during the opening | It acts as Skip: game 1 opens and the night is not dropped | opening1a | `opening_night_test.dart` |
| OP4 | The long version runs to its end; a second night on the same device; "Show the intro" on; a skipped long version | The second night shows the short version (8 s); "Show the intro" gives the long version again; after a skip the long version comes again; `opening.longSeen` is true only after a full long run | opening1a | `opening_night_test.dart` |
| OP5 | A Quick night: Start the night (control) | No opening; game 1 opens as today | opening1a | `opening_night_test.dart` |
| OP6 | Remote phones during the opening (control) | No view, frame, result, away, haptic or rating message to the phones beyond today's start-card traffic (counted by type); Bolts and the city are unchanged | opening1a | `opening_night_test.dart` |
| OP7 | Music during the opening | The lobby loop is silent, the City theme starts, and the lobby loop is back when the opening is over (the hold count returns to its value before) | opening1a | `opening_night_more_test.dart` |
| OP8 | The host is hidden at 5 s, then shown; and hidden over 30 s | The clock freezes while hidden and resumes from 5 s (still up at 5 + 14 s of visible time, gone soon after 5 + 15 s); hidden over 30 s abandons nothing (the opening is not a round) and the opening resumes | opening1a | `opening_night_more_test.dart` |
| OP9 | Vote picker: the phones vote, then the opening | The vote comes first; the opening then shows "Game 1: " and the voted game's name | opening1a | `opening_night_more_test.dart` |
| OP10 | Phone host with only its own player | The solo opening: "Reach the Plaza in 5 games." and "Shape Race pays 5" | opening1a | `opening_night_more_test.dart` |
| OP11 | A phone joins during the opening, another drops (updated for latejoin, no longer a pure control) | The joiner is not seated during the opening, the dropped phone keeps its seat and does not stall the opening; price, tags and Bolts unchanged; game 1 opens, and the joiner is in at game 1 (LJ2) | opening1a | `opening_night_more_test.dart` |
| OP12 | Rotating picker: game 1 is not known | The opening shows, with no "Shape Race pays" box and no "Game 1:" line | opening1a | `opening_night_more_test.dart` |
| OP13 | The opening route pops with null (a system pop) | It counts as Skip; if the start card is still up, game 1 opens and the night is kept; if the start card is gone, the unplayed night is dropped | opening1a | `opening_night_more_test.dart` |

### seating 5-8 cases (added Dec 5)

On a City Rush night with 5 to 8 players every Shape Race seats everyone, 3 or 4 a side, on Medium or harder, and a night that allows only Easy plays Bumper Round in those rounds. The cases drive the real start card on a TV host (remote phones only), the hand pick, the join screen, the puzzle round and the night's picker, and the real Bumper Round, on fake time. They are written before the lib work and use only what the host shows today: seats per side, the "Game full, watching" line, the levels the picker yields or the hand pick offers, Bumper start spots and the Bolts paid. Written before the lib work; SE1-SE6, SE10 and SE12-SE14 failed on purpose then (a failed expectation, never a compile error); all pass now, and SE7, SE8, SE9 and SE11 were controls that passed before and after.

| Id | Play | Must see | From batch | Automated? |
|---|---|---|---|---|
| SE1 | City Rush, 5 phones, Shape Race Medium: all press A, Start, the round plays to its end | The join screen seats 3+2 and nobody watches; the round plays; winners get 3 Bolts, losers 1 | seating58 | `seating_test.dart` |
| SE2 | 6 phones, Shape Race Medium | The join screen seats 3+3, nobody watching | seating58 | `seating_test.dart` |
| SE3 | 7 phones, Shape Race Hard | The join screen seats 4+3, nobody watching | seating58 | `seating_test.dart` |
| SE4 | 8 phones, Medium, the host setting "players per side" = 2; the round plays to its end | The join screen seats 4+4 whatever the setting says; winners get 3, losers 1 | seating58 | `seating_test.dart` |
| SE5 | An Easy-only City Rush night (Hardest = Easy), 6 phones | The night never offers Shape Race: every picked round is a Bumper Round (a seeded run over all rounds); the Bumper Round gives all 6 phones a place and ends normally | seating58 | `seating_test.dart` |
| SE6 | An Easy..Hard City Rush night, 5 phones | The picker never yields Easy Shape Race (seeded run over all rounds), and the host's hand pick shows no Easy Shape Race | seating58 | `seating_test.dart` |
| SE7 | City Rush with 4 phones (control) | Easy Shape Race is still possible; Easy seats 2+2 as today | seating58 | `seating_test.dart` |
| SE8 | A Quick night with 6 phones (control) | The join screen seats 2+2 by default and the other two see "Game full, watching", as today | seating58 | `seating_test.dart` |
| SE9 | A roster phone that has not joined when the host starts (control) | It stays unseated and is paid as a loser (1 Bolt, 2 on a draw), unchanged: the owner's watcher-pay answer | seating58 | `seating_more_test.dart` |
| SE10 | Opening beat 4 at 6 players with game 1 Shape Race | The team pay boxes show, with "2 Bolts a tile" | seating58 | `seating_more_test.dart` |
| SE11 | A phone joins during a round (control) | It is not seated in that round | seating58 | `seating_more_test.dart` |
| SE12 | An Easy..Hard City Rush night, 5 phones, director picker | Game 1 is not Easy Shape Race; it is a Medium-or-harder Shape Race or a Bumper Round (any level) | seating58 | `seating_more_test.dart` |
| SE13 | An Easy-only City Rush night, 6 phones | Game 1 is Bumper Round and the opening's beat 4 shows no team pay boxes | seating58 | `seating_more_test.dart` |
| SE14 | A City Rush night started with 6 phones; a 7th phone joins between rounds | The next Shape Race seats the 6 roster players 3+3; the 7th watches, is not paid (it is not in the city) and can never take a roster seat by tapping first | seating58 | `seating_more_test.dart` |
| SE15 | A City Rush night, 6 phones, game setting Shape Race only, levels Easy only | The night plays Bumper Round in those rounds; the games list shows no Shape Race tile | seating58 | `seating_more_test.dart` |

### LJ late-join cases (added Dec 5)

A phone that connects after a City Rush night has started enters at the next break: the next game's how-to card or the next stop, whichever comes first. It is never seated in a game already running. On entry it gets the first free road, the slowest present tile, the fewest tiles built and the fewest Bolts any present player holds; the tile price stays the start-night price. The last entry point is the last game's how-to card; a ninth phone watches. The cases drive a TV host with real WebSocket phones through the City rig (the real flow controller, stop, pay and save), on fake time. Written before the lib work (latejoin slice 1, no lib change); LJ1, LJ2, LJ3, LJ4, LJ5, LJ9, LJ10, LJ12 and LJ13 failed on purpose then (a failed expectation, never a compile error: nothing called the late join; LJ4 stayed red until the Bolts rule of slice 3); all pass now, and LJ6, LJ7, LJ8 and LJ11 were guards that held before and after. The TV map needed no art change: LJ10 went green with the entry hook alone. LJ10 reads the board's scene (roads, tokens, Bolts strip) of the mounted stop screen.

| Id | Setup | Expected | Result | Automated? |
|---|---|---|---|---|
| LJ1 | 3 phones; a 4th joins during game 2 | Not seated in game 2. At the stop after game 2 it has a token on the first free road, the slowest tile, the fewest tiles built, is offered stop choices, is seated in game 3 and is paid for game 3 | failed on purpose, passes now (slice 2) | `late_join_test.dart` |
| LJ2 | 3 phones; a 4th joins during the opening (the flow is at its start card) | It gets no opening, has a token at game 1's how-to card (before seats open) and plays game 1 | failed on purpose, passes now (slice 2) | `late_join_test.dart` |
| LJ3 | 3 phones; a 4th joins while the stop after game 1 runs | Not in that stop and offered none of it; in at game 2's how-to card and plays game 2 | failed on purpose, passes now (slice 2) | `late_join_test.dart` |
| LJ4 | Present players hold 9, 4 and 7 Bolts; a 4th joins | The joiner holds 4; the others keep theirs | failed on purpose until latejoin slice 3 (Bolts rule), passes now | `late_join_test.dart` |
| LJ5 | 4 phones, an Easy-only night; a 5th joins | The tile price stays the 4-player price; the next games follow the 5+ rule (Bumper Round, no Easy Shape Race) | failed on purpose, passes now (slice 2) | `late_join_test.dart` |
| LJ6 | 8 phones; a 9th joins | It watches: no token, no error, the night goes on | guard, held before and after | `late_join_more_test.dart` |
| LJ7 | A roster phone drops for 35 s (past the 30 s grace) and comes back | Same token and road, no second token, paid on its own token | guard, held before and after | `late_join_more_test.dart` |
| LJ8 | A phone joins during game 5 (after the last how-to card) | It watches: no token, the last stop admits nobody, not in the final ranking | guard, held before and after | `late_join_more_test.dart` |
| LJ9 | A phone joins; the night is saved and loaded from the host's prefs | The joiner is in, on the same road and tile, with the same Bolts, tiles built and tile price | failed on purpose, passes now (slice 2) | `late_join_more_test.dart` |
| LJ10 | 4 phones; a 5th joins during game 1, the stop screen is mounted | The map scene draws the joiner's lane lit, its token and its Bolts card | failed on purpose, passes now (slice 2) | `late_join_more_test.dart` |
| LJ11 | A Quick night; a phone joins | As today: a row on the party night, no City night, no error | guard, held before and after | `late_join_more_test.dart` |
| LJ12 | A joiner admitted at game 2's how-to card takes no seat in a team round that a roster player also sits out | Both are paid the team loser Bolts (1); the winners 3; no special pay | failed on purpose, passes now (slice 2) | `late_join_more_test.dart` |
| LJ13 | A phone joins while game 5's how-to card shows | In before seats open, plays game 5 (paid double), and is in the final ranking | failed on purpose, passes now (slice 2) | `late_join_more_test.dart` |

### OB opening and map-first shop cases (added Dec 5)

A joined phone gets the opening frame and, at each City stop, a map-first shop. Part A is the wire and host side (no visible change): an optional `shop` block on `choices`, an `opening` message (`Capability.opening`) and a `city` message (`Capability.city`), all decoded leniently (a bad block or message is ignored, never a closed link). Part B is the joined phone. The part is in the second column. The Part A cases drive a TV host (and, for OB8, a host with a local player) with raw WebSocket phones that list exactly the capabilities the case names, through the City rig, on fake time. Written before the lib work (opening1b slice 1); every Part A case fails on purpose then (compile errors count: the new protocol types do not exist yet).

| Id | Part | Setup | Expected | Result | Automated? |
|---|---|---|---|---|---|
| OB1 | A | An older phone (lists no `opening`, no `city`) against the new TV, through a stop | It gets no `opening` and no `city`; its choice screen data is today's, its pick reaches the stop, the link stays | failed on purpose | `opening1b_wire_test.dart` |
| OB2 | A | A new phone (lists `opening` and `city`) against an older-style host (a round with no shop and no city broadcast) | No `shop`, no `opening`, no `city` arrive; the choices are plain and the pick works | failed on purpose | `opening1b_wire_test.dart` |
| OB3 | A | A malformed `shop` block (non-map, wrong-typed fields, out-of-range values), `opening` or `city` message | The codec decodes `choices` with no shop, and `opening` or `city` to null; it never throws, so the phone stays connected | failed on purpose | `opening1b_wire_test.dart` |
| OB4 | B | A joined phone during the opening shows its spot and goal; cleared on active false, skip, abort, after 30 s, and on reconnect when no active true comes again; a phone that returns while the opening runs gets it again with the map | Host side: Skip ends it on the phones and a later return is given no new `opening` (`opening1b_phone_test.dart`; finish, Back and the return are OB-wire). Phone side: the opening provider holds it and clears it on every path above (fake time for the 30 s). The overlay itself waits for B4 | written (provider cases red until B3) | `opening1b_phone_test.dart`, controller_app `opening_provider_test.dart` |
| OB5 | B | A joined phone at a stop shows the map shop with its own Bolts and Build price; Build 2 plus Lock in reaches the TV and the stop pays it as today | Host: the shop carries the seat's Bolts, the Build card its price, and Build 2 plus lock pays two tiles. Phone: the map-shop provider carries both and Build 2 plus Lock in sends one locked pick of two. The screen waits for B5 | written (provider cases red until B3) | `opening1b_phone_test.dart`, controller_app `city_provider_test.dart` |
| OB6 | B | A gated next tile shows Open gate; Less is hidden | The gated shop says `nextTileGated`, Build reads Open gate as one pick, and the city before it carries the gate. The host never offers Roadworks while the next tile is gated, so the rail has no Roadworks card there. The screen waits for B5 | written | `opening1b_phone_test.dart`, controller_app `city_provider_test.dart` |
| OB7 | A+B | A phone drops and returns mid-stop | Wire side (A): it gets `shop` and `city` again (`city` then `choices` with the shop), carrying its picked and locked state; `byDefault` is never sent today (the away grace equals the stop length and is armed after the end timer, so no default pick happens while the round is open) | failed on purpose | `opening1b_wire_test.dart` |
| OB8 | A | A host with a local player | Remote new phones get `opening` and `city`; the host's own player is never sent either (no recipient but remote sessions) | failed on purpose | `opening1b_wire_test.dart` |
| OB9 | B | A late joiner admitted at a stop gets the map shop with its token drawn | The joiner is sent the shop and a city whose tokens include its own; the phone's map shop is built from that city. The drawing waits for B5 | written (provider case red until B3) | `opening1b_phone_test.dart`, controller_app `city_provider_test.dart` |
| OB10 | A | 8 new phones | The `city` message is measured (bytes in the report) and decodes to a state with all 8 tokens, 8 Bolts entries and the rules' road length | failed on purpose | `opening1b_wire_test.dart` |
| OB11 | B | The dots menu shows the TV row and the modes; changing the mode changes the controller mode | Today's seam: the bar's mode labels change the controller mode. The dots menu itself waits for B5 | written (mode part only) | controller_app `opening1b_capabilities_test.dart` |
| OB12 | A | A Quick night (no City Rush) | No `opening`, no `city`, no `shop`: today's messages | failed on purpose | `opening1b_wire_test.dart` |
| OB13 | A+B | The gate game (game 3) with a sole winner who gates a rival | Wire side (A): the `city` sent at the build round's start carries the gate placed by the pick and comes before that round's `choices`; a city from an earlier stop is not used for it. Phone side (B): the city provider is cleared on disconnect, host-away and the night's end, so no old city pairs with a new `shop`; a phone with a `shop` but no city shows the plain screen | failed on purpose | `opening1b_wire_test.dart` |
| I1 | A+B | Play test: one remote phone of the new build (a real controller client) through the start card, the opening, game 1 and a City stop, on the TV host and on the host phone | The phone is sent `opening` active true with its seat, then active false (Skip, so the run stays short); at the stop it gets `city` before `choices`, and the choices carry a `shop`; it picks Build 2 and locks in, and the stop pays two tiles and their Bolts as today. No screen of the phone is drawn here (the controller_app tests draw them) | written (passes at once: it joins parts A and B) | `opening1b_remote_flow_test.dart` |

### map-home (MH) cases, Part A (added Dec 6)

The map becomes the home of the host phone and, in Part B, the TV. Part A is one shop UI for both phones (the joined phone's rail, moved to party_host), tap for info and no top bar on map screens. Cases are written first (slice A1) and are skipped, with the slice that lifts the skip named, until the code exists; the red run of each is in the A1 commit message. MH5 to MH15 belong to Parts B and C.

| Id | Part | Setup | Expected | Result | Automated? |
|---|---|---|---|---|---|
| MH1 | A | Host phone at the stop after game 1, 4 and 8 players, a gate-pick round | The stop shows the shared rail (`mapShopRail`), not the old local panel; Build 2 plus Lock in reaches the stop and pays as today; the gate-pick round shows the rival cards in the rail and no Bolts row | written, skipped until A4 | `maphome_shop_test.dart` |
| MH2 | A | Phone host on a map screen | No top bar strip; the dots open the host menu (`hostMenu`, rows Code, TV, Controller mode, Settings, Diagnostics, End night, Stop hosting; Pause only if it does something at a stop); End night asks first; Back asks; the strip returns on a screen that is not a map | written, skipped until A5 (the last case, the strip on the picker, runs today) | controller_app `maphome_host_menu_test.dart` |
| MH3 | A | Zoomed map on a joined phone and on the host phone | A tap on a token opens a card (place, "N to go", Bolts); a tap on a gate opens a card (the road's owner, how it opens, never who placed it); close button 48 pt or more; a tap on nothing does nothing; every tap on the whole-city map is ignored; the gated rail has no Roadworks | written, skipped until A6 (the no-op case runs today) | controller_app `maphome_tap_test.dart`, `maphome_tap_test.dart` (systest) |
| MH4 | A | Six scripted City Rush nights | Players ranked by tiles to the Plaza, then Bolts, tied players one number; the rank-1 players are the `finalOutcome` champions | written in A3, runs | `maphome_standing_test.dart` |
| MH16 | A | The opening1b guard list | Every opening1b OB case and the guard tests stay green, unedited, after each slice | run before and after A2 | `opening1b_*` tests in controller_app and party_host |

### map-home (MH) cases, Part B (added Dec 6)

Part B makes the map the home of the TV and of the host phone between games, on City Rush nights only; a Quick night keeps today's scoreboard. Cases are written first (slice B1) on the existing rigs, with the widget keys the later slices must use (listed at the top of `maphome_tv_test.dart` and `maphome_flow_test.dart`). A case that tests behavior new in Part B is skipped, with the slice that lifts the skip named, once its red run is recorded in the B1 commit message; a case that holds today's behavior runs now.

| Id | Part | Setup | Expected | Result | Automated? |
|---|---|---|---|---|---|
| MH5 | B | TV stop at 4 and at 8 players (1920x1080) | No points on screen; rank lines (4) or corner lines (5-8), one per player; the header's second line says "Shop: on your phone" (4) or "N of M locked in" (8) at the stop and "Closest to the Plaza leads" between games; no road tile under any line, header line, chip or (at 4 players) legend card (rects from the widgets, not pixels); each line stands in its seat's room and only its rank number changes; the legend card ("Built road / Not built yet") shows at the stop at 4 players only; the gate banner, while the gate is picked and once it is placed, is clear of road tiles, lines and chip | runs (B4, B5-B6) | `maphome_tv_test.dart` |
| MH6 | B | TV stop at 4 and at 8 players, game 1 and the stop before the last game | The banner and the chip end left of the timer; the last-round banner shows before the last round only | runs (B4) | `maphome_tv_test.dart` |
| MH7 | B | City Rush night, auto-start and Start game N, also with the stop held by a pause | Timing as today: results wait, scoreboard 8 s, stop, how-to 6 s, auto-start opens the picked game, gap under `NightPacing.maxGap` (runs today); "Start game N" never shows before the stop ends and starts the game once at once after; the wait bar fills over the how-to card; a stop that ends while paused shows no Start game N until resume; the host's two game buttons wait for the same how-to card | runs (B5) | `maphome_flow_test.dart`, `city_stop_local_shop_test.dart` |
| MH8 | B | Vote picker, 3 phones, between games | The vote strip keeps one height before, during and after the vote; the winner starts (same winner and timing assertions as `next_start_vote_test`, which drives the controller and never mounted the strip); the strip says the call to vote and the games while open and the winner once settled | runs (B5) | `maphome_flow_test.dart` |
| MH9 | B | Reveal at 4 and 8 players, and a gate opened | Outline on each new tile; "+1 tile" at 4 players only; overtake line; the gate line names who opened it; "+2 Bolts" for a saver; the lines re-rank at once (the rank number changes, the line stays); the gate line clear of road tiles | runs (B6) | `maphome_tv_test.dart` |
| MH10 | B | Final scores on the TV; the last-round beat | The crown on the map with the reason; the celebration plays once; Back asks to end; Escape asks to end except under the last-round beat (the beat half runs today) | final and beat halves run (B4) | `maphome_tv_test.dart` |
| MH11 | B | Host phone between games, night picks and host picks | The map, the rail with Bolts, the next-game card, the wait bar and Start game N (P3); the two game buttons (P3b); a tap on a game starts it once; no top bar strip (a map screen); a rank chip per player; the final scores crown the champions with the reason and offer one Back to games button | runs (B8) | `maphome_flow_test.dart` |
| MH12 | B | The map home in a landscape phone, a tablet, the TV and a tall screen | The map, lines, chip, timer and header line keep out of Thumby's side column or bottom strip; the empty `ThumbySlot` stays and draws nothing | runs (B7) | `maphome_tv_test.dart` |
| MH13 | B | A Quick night between games | Today's points scoreboard and footer (Next text, Start now); no map home, no Start game N | written, runs today (holds today's behavior) | `maphome_flow_test.dart` |
| MH14 | B | The last-round beat where the host (or the rotation) picks | At the last how-to card the beat shows and absorbs taps for the card's wait, no Escape dialog under it; then it lifts and a game button starts game 5, and the night completes | runs | `maphome_beat_test.dart` |
| MH15 | B | The road crew's line on the TV reveal | "Road crew! X built a tile" once per crew player, clear of the road, the rank or corner lines and the countdown; Roadworks (and "by default") on the player's line once the tiles are down; none without a crew | runs | `maphome_crew_test.dart`, `map_home_crew_note_test.dart` |
| MH16 | B | The way on while a stop or a vote runs | No game button or Start game N while a stop runs (host picks) or while the vote runs (vote picks); the buttons come with the how-to card | runs, green at once | `maphome_wayon_hidden_test.dart` |

### MH map-home cases (added Dec 6)

Part C of map-home: the night's start card at 7 and 8 names, and the host phone away over 30 s in game 1 (the map screen stays a hand check until the map-home parts that add it land). The other MH ids belong to parts A and B.

| Id | Part | Setup | Expected | Result | Automated? |
|---|---|---|---|---|---|
| MH14 | C | The night's start card at TV size (960x540 frame, 392 px body) with 7 and with 8 players of long-ish names | No RenderFlex overflow, no scrollable (DESIGN rule 6), every line inside the body | written first | `packages/party_host/test/night_start_names_fit_test.dart` |
| MH15 | C | The host phone hidden 35 s from game 1's start card, and separately from round 1, then shown again | The night and the City night are kept (round 0); the start card is back with the away line after round 1; no game picker | written first | `packages/party_host/test/systest/maphome_away_test.dart` |

### TB topbar1 cases, Part A (added Dec 6)

No top bar on any phone: two floating 50x50 buttons, 4 px from the top and 8 px from the right (Pause, only over a game or in a round; the three dots), one shared menu (PartyMenu), the pad using the whole height. Cases are written first (slice 1); the red run of each is in the commit message. TB8 to TB11 belong to Part B. The controller_app cases are widget tests in `controller_app/test/topbar1_*_test.dart`; the host side is in the systest folder.

| Id | Part | Setup | Expected | Result | Automated? |
|---|---|---|---|---|---|
| TB1 | A | Host phone: picker, join screen, a round, a map home, "Show on this device" | No top bar and no strip over the frame; the dots at top 4, right 8 (a map screen keeps its rail's dots); Pause only in a round; a frame header's chip ends before the corner | written first | `controller_app/test/topbar1_corner_test.dart`, `packages/party_host/test/systest/topbar1_header_test.dart` |
| TB2 | A | Joined phone: lobby, round, timed round, link lost | No top bar, the dots there; Pause only over a game; in a timed round the strip ends 8 px left of the corner and Pause and the strip both work; a red dot on the dots while the link is down | written first | `controller_app/test/topbar1_corner_test.dart` |
| TB3 | A | The menu on a host picker, host night, host round, "Show on this device", joined lobby and joined round | The items the plan's table gives that screen, each at least 48 high; a card under the dots, a tap outside closes it | written first | `controller_app/test/topbar1_menu_test.dart` |
| TB4 | A | Pause from the floating button and from the menu, joined and host | Both pause the game for everyone and Resume goes on | written first | `controller_app/test/topbar1_menu_test.dart` |
| TB5 | A | Mode and Tune from the menu | The pad's mode changes, Tune opens its dialog, a mode the game does not allow does nothing | written first | `controller_app/test/topbar1_menu_test.dart` |
| TB6 | A | Stop hosting, End night, New code, Leave game, Settings, Diagnostics and the connection row from the menu | Each does what the bar's item did; End night asks first | written first | `controller_app/test/topbar1_menu_test.dart` |
| TB7 | A | The pad at 852x393, 640x360 and 1180x820 in D-pad, Gyro and Sticks | No corner button meets any pad rectangle or touch area (gap above 0); the squares move 10 px down at 852x393 only; RB ends 8 px before Pause | written first | `controller_app/test/topbar1_geometry_test.dart` |
| TB7b | A | A game's HUD on a joined phone and on the host phone | The HUD rects hold the corner group | written first | `controller_app/test/topbar1_corner_test.dart` |
| TB7c | A | Window 540x301, 540x302, 539 wide, and a map screen at 540x250 | TooSmallView under 302 tall or 540 wide; the pad at 540x302; the map still shows at 540x250 | written first, the map half runs today | `controller_app/test/topbar1_corner_test.dart` |
| TB7d | A | A layout that hides Start; a game's label for Start | No Pause when the game hides Start; the game's label is the button's semantics label and the menu row's text | written first | `controller_app/test/topbar1_corner_test.dart` |

### TB topbar1 cases, Part B (added Dec 6)

The start card's code, the link banner and the greyed Pause. Written first; the red run of each is in the commit message. TB8's card half is a host test, the rest are phone-app widget tests.

| Id | Part | Setup | Expected | Result | Automated? |
|---|---|---|---|---|---|
| TB8 | B | The night's start card on a host phone at 852x393, then New code from the menu | The header shows a code pill with the pairing code, left of the rounds chips; the chips end before the corner; New code changes the pill to the new code | written first | `packages/party_host/test/systest/topbar1_b_test.dart`, `controller_app/test/topbar1_banner_test.dart` |
| TB9 | B | A joined phone in a timed round loses the link (attempt 3), taps Retry now, then reconnects | Amber banner "Connection lost. Trying again (3)" with a Retry now button in the round strip's slot (the strip is hidden), ending 8 px before the corner and clear of the face buttons' touch areas; Pause greyed and not tappable; red dot on the dots; Retry now calls the client's `retryNow()` and never `connect()`, so the count stays 3; on reconnect the banner goes and the strip is back | written first | `controller_app/test/topbar1_banner_test.dart` |
| TB10 | B | A host phone's link to its TV drops mid-round, then returns | "TV link lost" banner with no button, Pause still works, red dot on the dots; the banner clears when the link returns | written first | `controller_app/test/topbar1_banner_test.dart` |
| TB11 | B | A tablet round at 1180x820, joined, with the link lost | The same corner (dots at top 4, right 8) and the same menu; the banner takes the strip's slot and ends before the corner | written first | `controller_app/test/topbar1_banner_test.dart` |

### playbugs cases (added Dec 7)

The music switched back and forth between the menu song and the City Rush map song (B1): the stop panel faded its city song over 300 ms while the lobby loop started a frame later, so both sounded. The city engine in these tests keeps a faded voice audible until its fade ends.

| Id | Play | Must see | From batch | Automated? |
|---|---|---|---|---|
| S-music | City Rush night on a TV host: results close, map home, stop picks, reveal, stop end, next game starts | One song at a time and it is the city theme: it fades in over 1.5 s on the map home (lead off), plays on through the picks, the lead rises at the reveal and falls after, the theme is never restarted and the build song never plays, the menu song never sounds on the map, and the theme fades out over 1 s when the next game opens. A dialog over the map does not cut it; a hidden app stops it and a shown app brings it back; the night's final reveal keeps it with the lead up and the menu song returns only on leaving the night | playbugs, citymusic | `packages/party_host/test/systest/music_switch_test.dart`, `city_music_flow_test.dart` (the whole order) and `city_music_cases_test.dart` (dialog, round, hidden app, sliders, opening, night end); widget cases: `packages/party_host/test/music_switch_test.dart` |
| S-dots | A map stop or a result card closes on a joined phone | The menu dots return | playbugs | another coder writes this test in `controller_app` |

### transitions cases (added Dec 7)

Every page push and pop now fades in with a slight scale (iOS keeps the Cupertino slide). The route test walks a whole round on the TV host, so a page left half faded would show here.

| Id | Play | Must see | From batch | Automated? |
|---|---|---|---|---|
| S-route | City Rush night on a TV host: map home -> a game round -> back to map home with the new page transition | The round starts, plays and returns to the map; no page is left half faded | transitions | `packages/party_host/test/systest/route_transition_test.dart` |

### maplife cases (added Dec 7)

The City Rush map's characters now blink, bob and cheer from the map clock, which runs only while the map life is on. The case plays a stop whose reveal lifts a token a tile.

| Id | Play | Must see | From batch | Automated? |
|---|---|---|---|---|
| S-map-life | City Rush night on a TV host with the map life on: map home, a city stop flow finishes, back on the map | The stop flow finishes and returns; the map clock runs only on the map; a character whose tile was built shows the happy face | maplife | `packages/party_host/test/systest/map_life_test.dart` |

### maplife2 cases (added Dec 8)

The map's life layer is always drawn: street lamps along the roads that light when the road tile beside them is built, and (slices 2 and 3) swaying trees and bushes and hopping critters. With the life off or "remove animations" set, it draws one still frame and nothing moves.

| Id | Play | Must see | From batch | Automated? |
|---|---|---|---|---|
| S-map-lamps | City Rush night on a TV host with the map life on: map home, a stop's reveal builds a road tile | Every lamp is dark before the build; the lamp beside the built tile turns lit with a flare (the glow climbs above its resting width and settles), then glows steadily on map home; lamps of unbuilt tiles and roads stay dark | maplife2 | `packages/party_host/test/systest/map_lamps_test.dart` |
| S-map-life2 | City Rush night on a TV host with the map life on: a stop flow finishes, then map home sampled every 0.5 s over 60 s of pumped time | The stop flow finishes and returns; the map clock advances at every sample and the windows warm up. Slice 2 adds: tree crowns differ between samples. Slice 3 adds: every critter stays in an open cell | maplife2 | `packages/party_host/test/systest/map_life2_test.dart` |

### startseq cases (added Dec 8)

The start sequence: a title scene on the phone's cold start (sunny look T1, night look T2), the Play here map lobby on the host, Display here with the same lobby by touch, and a stripe wipe between main screens. Slice 1 writes the cases as skipped placeholders; slices 2-5 fill them.

| Id | Play | Must see | From batch | Automated? |
|---|---|---|---|---|
| S-start-splash | Phone cold launch, not paired; then paired; a tap on the title; then reduced motion | Not paired: the title shows for at least 0.8 s, then Home with its buttons. Paired: the title, then the pad, then the consent prompt, visible. A tap skips the beat. Reduced motion gives the still frame | startseq | `controller_app/test/systest/start_splash_test.dart` |
| S-play-here-night | Play here on a TV host with City Rush saved, then with it off, then with a running night | The lobby opens and 3 joining players appear; the Settings round trip keeps the session and code; Start night, then (with Vote) the vote, the opening, Skip, the first stop; with City Rush off the night card; with a running night that night's map; 2 host taps from Home to the opening | startseq | `packages/party_host/test/systest/start_play_here_night_test.dart` |
| S-display-here | Display here (`controls: false`): the lobby by touch | With 0 players Start is disabled; 2 phones join and Start works; City Rush off shows the night card; a running night shows its map; the consent prompt is shown above the lobby on first host | startseq | `controller_app/test/systest/display_here_test.dart` |
| S-transitions | A main-screen change (Home to host, lobby to Settings or Other games, night card to night); then with reduced motion; then the night's how-to stage | The wipe takes 0.5 s; under reduced motion it is a cut; the title card shows at today's timing with no Ready gate | startseq | `packages/party_host/test/systest/transitions_test.dart` |

### phone-host emulator cases (added Dec 9)

Device-only cases, run by `tools/emu-night.sh --phone-host` on the phone emulator (m7_android12). Status is "not yet run" until main fills in the first device run. They are outside check.sh.

| Id | Play | Must see | From batch | Automated? |
|---|---|---|---|---|
| S-play-here-emu | Fresh install; Play here; the map lobby; Start night; Skip; the first stop | The lobby opens with the hosting phone's own player; Start night opens the night; Skip reaches the first stop, printed as `EMU PHONE first stop`. Status: passed on the emulator, 2026-12-10 (3 runs) | phonehost | device only: tools/emu-night.sh --phone-host; `controller_app/integration_test/play_here_night_emu_test.dart` |
| S-latch-emu | Scripted socket taps on the phone emulator: a press and release back to back (L1); 20 taps 250 ms apart (L2); taps while paused, then resume (L3); a 300 ms hold (L4) | Exactly one edge per tap in every case; no drops or doubles; the frame gap stays under 100 ms; printed as `EMU LATCH ok L1 L2 L3 L4`. Status: passed on the emulator, 2026-12-10 (3 runs) | phonehost | device only: tools/emu-night.sh --phone-host; `controller_app/integration_test/press_latch_emu_test.dart` |
| S-godot-phone-emu | A whole hosted night on the phone with the Godot map home (the godotTest build with the Godot pack): visit 1 an adb tap on Godot's Start (rect from the `GODOT-BUTTON 'start'` logcat line); visit 2 BACK; visit 3 held; visit 4 the `:godot` process killed | The night moves on after the tap (`GODOT PHONE visit 1 start tap moved the night on`); a `GODOT-BUTTON 'leave'` line shows (touch UI on); after BACK the 2D map home is in front, no host_away, and the next visit is 3D again; after the kill the night carries on in 2D; no host_away and no stall in the night; each map-home visit's length is printed and any over 30 s is flagged SLOW. Status: not yet run | godot-phone | device only: `ANDROID_SERIAL=<device> bash tools/godot-phone-night.sh <pack.pck>` (an emulator or a device); `controller_app/integration_test/godot_night_phone_test.dart` |

### polish cases (added Dec 10)

The host's Settings carry a Bolts section (build cost, Bolts per finishing place 1 to 8, save bonus, Reset to defaults). A night reads the values once, when it starts.

| Id | Play | Must see | From batch | Automated? |
|---|---|---|---|---|
| S-bolts-tunable | Host Settings: build cost 2 and +1 on every place (6, 4, 3, 2, 2, 2, 2, 2), then start a night and play one stop; then Reset to defaults and start a new night with one stop | The section shows 2 and 6, 4, 3...; the night's tile cost is 2; round 1 pays the three players 6, 4 and 3; the Build card (host panel and phone offers) shows cost 2 with up to 3, 2 and 1 builds; after a build each holds 4, 2 and 1. After Reset the section shows 3, 5 and 2, a new night costs 3, pays 5, 3 and 2, and the card shows up to 1, 1 and a greyed 1 | polish A5 | `packages/party_host/test/systest/bolts_tunable_test.dart` |
| S-guide-cards | A City Rush night with a joined phone of the new build (lists `opening`) and, in a second case, one that does not; the first sends Next four times from the first card; the second sends it four times | The opening shows 1 of 4, then 2, 3 and 4 of 4 after one phone Next each; the fourth Next ends the opening and the first stop opens. A phone that did not list `opening` moves nothing: the opening stays on 1 of 4. A phone Next while the host app is hidden is ignored (widget case) | polish B1b | `packages/party_host/test/systest/opening1b_next_test.dart`, `packages/party_host/test/opening_screen_test.dart` |
| S-winner-structure | A City Rush night with three seats: game 1 a Shape Race win by the second seat whose side finished with a hexagon, a stop, then game 2 a Bumper Round win by the third seat | After game 1 the city snapshot lists one structure for the second seat: the hexagon shape, game 1. After game 2 it lists two: the first unchanged, the second a trophy kiosk for the third seat, game 2, on another tile. No Bolts change (the painter slice draws them) | polish B2a | `packages/party_host/test/systest/winner_structure_test.dart`; unit cases: `packages/party_host/test/city/city_structures_test.dart`, `packages/puzzle_game/test/match_round_test.dart` |

Note: a night saved and restored after a host restart rebuilds its rules from the standard rules (`city_night_restore.dart`), so custom Bolts values are lost on restore. Known gap from A5a, not covered by this case.

City Rush less-text batch M (Dec 10): no gameplay change, regression only. No new systest cases.

### map-redesign cases (added Dec 11)

Written first, in map-redesign 1a, before any map code. The play tests are skipped until the named batch un-skips them (`skip:` in `packages/party_host/test/systest/map_redesign_cases_test.dart`).

| Id | Play | Must see | From batch | Automated? |
|---|---|---|---|---|
| S-map-roads | An 8-player night game, with 3 players on one color | 8 distinct road shapes; the lamps light in the road colors | map-redesign batch 2 | `packages/party_host/test/systest/map_redesign_cases_test.dart` (skipped until batch 2) |
| S-map-new-road | A road built mid-game | Its new lamp glows; the glow field is rebuilt once; the existing pools are unchanged | map-redesign batch 2 | `packages/party_host/test/systest/map_redesign_cases_test.dart` (skipped until batch 2) |
| S-map-time-alternate | Map time on Alternate, over 2 games | The first game follows Look, the second the other time; the TV and phone overlays agree | map-redesign batch 4 | `packages/party_host/test/systest/map_redesign_cases_test.dart` (skipped until batch 4) |
| S-map-time-set | Map time on Day, then on Night | Every game follows the setting | map-redesign batch 4 | `packages/party_host/test/systest/map_redesign_cases_test.dart` (skipped until batch 4) |
| S-map-time-reveal | Map time on Mix, over a 5-game night from a Sunny start | After each game, the build turn, the stop's reveal and the map home after it all draw the coming game's time; the reveal does not flip; a screen already open follows the recorded round | revealtime (Dec 12) | `packages/party_host/test/systest/map_redesign_cases_test.dart` (runs now, not skipped) |
| S-map-reduced-motion | Reduced motion and Effects off | Sparkles, flicker and flare are frozen | map-redesign batch 3 | `packages/party_host/test/systest/map_redesign_cases_test.dart` (skipped until batch 3) |
| S-map-small-tiles | A phone host with 40 px tiles | The patterns still differ; motifs are at least 10 px | map-redesign batch 2 | `packages/party_host/test/systest/map_redesign_cases_test.dart` (skipped until batch 2) |
| S-map-old-phone | An older phone without the new field | The overlay shows night and nothing breaks | map-redesign batch 4 | `packages/party_host/test/systest/map_redesign_cases_test.dart` (skipped until batch 4) |

### map-motion cases (added Dec 12)

Written first, in map motion mo1, before any motion code. The play tests are skipped until the named map-motion batch un-skips them (`skip:` in `packages/party_host/test/systest/map_motion_cases_test.dart`).

| Id | Play | Must see | From batch | Automated? |
|---|---|---|---|---|
| S-motion-trees | An 8-player night on the TV host | The four big trees sway out of step; no canopy touches a road, the Plaza, a house, a name bar, a lamp or the HUD at full sway | map motion mo2 | `packages/party_host/test/systest/map_motion_cases_test.dart` (skipped until mo2) |
| S-motion-pond | A night with the pond on the map, 20 s of map life | Every ripple ring stays inside the water | map motion mo3 | `packages/party_host/test/systest/map_motion_cases_test.dart` (skipped until mo3) |
| S-motion-shimmer | Two seats, one with a built road and one unbuilt | A shimmer band travels from the outer end to the Plaza on the built road only; the Plaza never shimmers | map motion mo4 | `packages/party_host/test/systest/map_motion_cases_test.dart` (skipped until mo4) |
| S-motion-still | Calm, reduced motion, and Effects off | The trees rest at zero sway; the ripples and shimmer are not drawn | map motion mo4 | `packages/party_host/test/systest/map_motion_cases_test.dart` (skipped until mo4) |
| S-motion-times | The same board at day, dusk and night | Each look moves; the dusk tint is in the tree sprites | map motion mo4 | `packages/party_host/test/systest/map_motion_cases_test.dart` (skipped until mo4) |
| S-motion-hosts | A tablet TV host and a phone host | The clear-space checks of S-motion-trees hold at both sizes | map motion mo4 | `packages/party_host/test/systest/map_motion_cases_test.dart` (skipped until mo4) |

### city night memory cases (added Dec 16)

A manual emulator probe for the City Rush night look; the unit tests named in the row pin the code paths.

| Id | Play | Must see | From batch | Automated? |
|---|---|---|---|---|
| S-city-night-memory | A phone host (about 2868x1320 px) starting City Rush at night with the new look on, then the same with the look off, on an emulator memory probe at fixed 1x pixel ratio; plus auto day/night at 21:09 for 60 s | Peak memory with the look on is within 25 MB of look off and at most 380 MB; the map bakes 4 times or fewer at home; the auto run stays flat over 60 s; this shows the look's extra memory is gone, not that the iOS kill is fixed (that is checked on the iPhone) | city night memory (Dec 16) | No, a manual emulator probe; unit tests: `packages/party_host/test/city/art/city_glow_bake_test.dart`, `city_overlay_glow_test.dart`, `city_sprite_scaled_load_test.dart`, `city_sprite_family_test.dart` |

### Godot-host night cases (added Dec 17)

The real host UI does not call the Godot map home yet, so the test calls `GodotMapHome` itself where map home starts and ends. The night under it (votes, points, timers) is the real 2D night's code, run once without Godot and once with it.

| Id | Play | Must see | From batch | Automated? |
|---|---|---|---|---|
| S-godot-night | A 3-phone, 3-round night with Vote, run once as the 2D night and once in Godot-host mode with a fake feed client over the real feed server | Same totals (9, 6, 3), same vote counts and same close times as the 2D night; one launch and one `init`; `show` and `hide` once per map home in night order; vote counts and the wait bar stream live; `bye` at night end | godot-host step 2 (E) | `packages/party_host/test/systest/godot_night_test.dart` |
| S-godot-kill | The same night, the Godot client killed during round 2's vote | The night falls back to 2D with no stall: the vote closes on its own 5 s timer, same points as the 2D night; no more calls to Godot in round 3 | godot-host step 2 (E) | `packages/party_host/test/systest/godot_night_test.dart` |
| S-godot-input | A City Rush night with 3 phones and Vote, played to round 2's vote, its stop and the how-to card, run once with 2D taps (the phones vote, the flow's Start now) and once with a fake feed client over the real feed server that sends `input` for the host phone's own vote (`vote`, `i` 0) and for Start (`start`) | The night ends in the same state: the same vote winner (card 1) with 2 votes and no chance pick, round 2 in play, the same points (3, 2, 1); `voteHere` is true at the scoreboard with no `startWords`, and `startWords` is "Start game 2" at the how-to card; a `leave` after the vote sends Godot to the back (launch, front, back) and the next map home is 3D again (front) | godot-phone (B) | `packages/party_host/test/systest/godot_input_night_test.dart` |
| S-godot-home-2d | A City Rush night with Vote as picker, played with the 2D map home on screen and the Godot home driver attached to the same night (a stand-in that keeps the last `home` message): game 1 to its scoreboard with the vote open and voted, then its stop (every seat saves) and the next game's how-to card. Two cases: the TV with 8 players (places 4 to 8 level), and a hosting phone with 4 | At the scoreboard and at the how-to card the 2D widgets and the last `home` message agree: each player's rank, tiles to go and Bolts (`mapHomeRank-`, `mapHomeToGo-`, `mapHomeBolts-` on the TV; the chips' rank text, `hostHomeToGo-`, `hostHomeBolts-` on the phone), the TV's `mapHomeTitle` and `mapHomeHeaderLine`, the phone's `railBolts` words, `mapHomeNext` and the TV card's round line, and the phone's `mapHomeStartsIn` ("Starts in 6 s", then "Starts in 4 s" 2.2 s on). By-hand literals as well: title "After game 1 of 5"; first place 5 then 3, 2, 1 Bolts and, after the stop, 7, 5, 3; level players share rank 4; tiles to go the road's length less one; the TV's line "Closest to the Plaza leads"; the phone's "5 Bolts" then "7 Bolts"; the next card "Game 2", "Next: ..."; no `startsIn` and no `mapHomeStartsIn` on the TV | godot-match 3 (D3) | `packages/party_host/test/systest/godot_home_matches_2d_test.dart` |
| S-godot-home-gaps | What the row above leaves out, on a TV with 3 players. A Vote night to game 4's how-to card (every seat saves, except that in game 4 the gate's rival builds and opens the gate), and a night where the host picks, also to game 4's how-to card. Two cases | Vote night: at each scoreboard and how-to card the header's second line (`mapHomeHeaderLine`) equals the message's `line`, and the bolt and "x2" inside the header show exactly when `lastGame` is sent (only at game 4's two cards: "Last game!", no `lastRound` while the vote strip stands in the chip's slot). The message's `structures` equal, as `owner:kind:gx,gy`, what the map view hands its `CityLifePainter` (here one trophy kiosk per game, all the first seat's, each on its own tile). `bridge` is sent exactly when the `CityOverlayPainter`'s gate is open (never with no gate in games 1 and 2, nor with the gate shut after game 3's stop; `{open: true, words: "Bridge open"}` after game 4's). Host-picks night: `lastRound` is sent exactly when the chip's `nightLastRoundBanner` shows (game 4's cards only, no vote on screen), `lastGame` never; no `next` in the message and no `mapHomeNext` at any how-to card. Not covered: the final map. The feed sends no `home` message for it (the driver leaves at the ceremony; the last message still says "After game 5 of 5" and "Closest to the Plaza leads", where 2D says "Final scores" and "Closest to the Plaza, most Bolts"), so there is nothing to compare | godot-match 3 (D4) | `packages/party_host/test/systest/godot_home_gaps_test.dart` (helpers: `godot_home_support.dart`) |

### Party cases (added Dec 24)

The new Godot game's party, over real loopback with scripted phones and time fed as numbers, in newgame/tests/; at most 60 s more in the newgame check.

| Id | Play | Must see | From batch | Automated? |
|---|---|---|---|---|
| S-party-champion | Four phones play a party of 3 games to the champion | Points equal the tables after each game (Rally 3/2/1/1; the last game counts double); the champion has the most points | party B | planned, newgame/tests/ |
| S-party-alone | 1, 2 and 3 phones; then alone on the device, both games in turn | Rally with 1 to 4 cars (3 computer cars alone); alone, Rally and Shape Race take turns; points as the tables | party C | planned, newgame/tests/ |
| S-party-phone-drop | A phone drops in every phase and comes back; the phone app restarts | Its place and points are still there; it comes back with its secret; if the host says unknown_secret, the code is asked | party B | planned, newgame/tests/ |
| S-party-leader-drop | The leader drops; then everyone drops | The next player still here in seat order can go on; with everyone away the party waits and starts nothing | party A | planned, newgame/tests/ |
| S-party-host-restart | The host restarts during game 1, then again after game 2 | Every player keeps the same number, seat, color, name and points; a new player in the next lobby gets a new number | party B | planned, newgame/tests/ |
| S-party-winner-away | The winner's phone goes away after the finish | The win and its points stay | party A | planned, newgame/tests/ |
| S-party-lapsed | A lobby player who lapsed (away past 30 s) tries to come in during a party, and then as a fifth | During a party it hears "A party is on. Join the next one!"; as a fifth it hears "The party is full." | party B | planned, newgame/tests/ |
| S-party-join-later | A new phone joins during a party; then a fifth phone tries | The new phone hears "A party is on. Join the next one!", asks again every 3 s and gets in when a lobby opens; the fifth hears "The party is full." | party B | planned, newgame/tests/ |
| S-party-pause-taps | Pause in each phase; then 200 random taps on every button | Each pause stops the race clock, the stand-ins and the 3-2-1; the pauser or the leader goes on; no run skips a game or sticks | party C | planned, newgame/tests/ |
| S-party-version | A phone with another version joins | It is turned away with "Update the game on both devices." | party B | planned, newgame/tests/ |

## 3. Short-term improvements

**S1 "systest" gap batch, before B9.** One helper in `packages/party_host/test/support/`: `startHost()` plus N `ControllerClient`s plus one `wire_phone` without the `choices` capability. 4 to 6 tests: (1) a 3-phone night per picker mode incl. Vote; (2) a phone drops mid-vote and the vote settles; (3) an old phone in a night gets `OldPhoneChoices` answers; (4) real-disk night save (temp dir, host restart reads it back); (5) an over-grace drop removes the player and the night goes on; (6) optional: a phone joins late. Size: one batch, about $5-15 driver run. No app code change expected; a failing test becomes a bug row.

**S2 layout matrix as widget tests.** One shared helper that pumps a screen at a size and text scale and fails on any exception. Flutter throws a RenderFlex overflow error in tests, which catches most clipping with no image comparison. That alone is not enough: RenderFlex overflow misses overlap in a `Stack`/`Positioned` and misses text cut by an ellipsis or a max-lines limit. So the helper also asserts text geometry: walk every `RenderParagraph`, take its rectangle in screen coordinates, and fail if (a) any two text rectangles intersect, (b) any rectangle lies outside the screen, or (c) any paragraph `didExceedMaxLines` (ellipsised or cut). Allow-list entries (an ellipsis that is by design) are named per screen in the test, with a reason. Sizes from the section 4 table; text scales 1.0, 1.3, 2.0. Start with the screens that changed most: connect, home, choices/vote, night result, shop, shop demo, TV lobby and vote. Extend the `expectManualRowFits` pattern in `connect_narrow_test.dart`. It runs inside normal `flutter test`, so no extra CI cost. Also cover 4v4 (4 joined per side) at 640x360; the seatfit regression already covers 1, 2 and 3 of 4 joined per side at 640x360, 800x360 and 960x540. Check partly-filled and in-between states, not only the full/settled state. Limit: text clipped by design (ellipsis) passes; that is what L1 images are for.

**S3 manual device checklist file.** `docs/test/device-checklist.md`: one row per manual-only item in section 2, with device, steps, pass line, and a column for the build tested. Replaces ad hoc lists per milestone. Rows are run by the agent where a device or emulator allows it; a row needs owner hands only in the narrow cases in section 6. The list shrinks as automation grows but never goes away (real Android TV and iPhone hardware, real TV restart, one old-phone check before a public release).

## 4. Long-term improvements

### L1 Screenshot comparison sweep
- Tool: default is plain `matchesGoldenFile` with fonts bundled and loaded in the test (`FontLoader`), baselines generated AND compared on one platform only. Fonts differ across Windows, Ubuntu and Mac, so mixing platforms makes goldens flaky. Decision: the platform is CI ubuntu, at the pinned Flutter 3.47.8 (`.github/workflows/ci.yml:30`, `.github/workflows/release.yml:40`). Pin the golden job's runner image to `ubuntu-24.04`, not `ubuntu-latest`, so a runner image change cannot shift the rendering. Golden tests carry a test tag (for example `@Tags(['golden'])`, with the tag declared in `dart_test.yaml`), and `tools/check.sh` on Windows excludes that tag (`--exclude-tags golden`), so the Windows check never compares against ubuntu images. A manual "update goldens" workflow (`workflow_dispatch`) regenerates the baselines on that runner and uploads the new images, plus failure diff images, as an artifact; the agent triages them (drops noise, groups real changes) and the owner approves only the real, batched changes. A package (alchemist, golden_toolkit) adds a device-matrix helper but also a dependency; check pub.dev maintenance and compatibility with Flutter 3.47.8 and the pub workspace before choosing (not checked yet). Our own helper from S2 may be enough.
- Where images live: `controller_app/test/goldens/` and `packages/party_host/test/goldens/`, in git, PNG. Keep the list to about 15 key screens. Full grid is 15 x 9 sizes x 3 scales = 405 images, too many; use the cheaper default below (about 15 x (9 + 3 x 2) = 225, still large, so start with 8 screens).
- Review flow: the "update goldens" workflow runs `flutter test --update-goldens --tags golden` on the pinned runner and uploads images; failing comparisons in the normal golden job upload diff PNGs from `failures/`. The agent first triages the diffs and sends the owner only real changes, batched; the owner approves, then the agent commits. Nothing updates itself.
- Where it runs: a separate CI job on the pinned ubuntu image (not on every push; on PRs that touch screen code, tags and manual dispatch). Not on this PC.
- Split: L1a is the harness plus 5-8 stable screens (before M17b); L1b is the City Rush map goldens, added at the end of M17b once those screens settle.

Device size matrix (logical px, landscape; confirm the numbers against real device specs when building the helper, these are from memory):

| Name | Logical size (w x h) | Stands for |
|---|---|---|
| small-android | 640 x 360 | small or old Android phone |
| pixel | 851 x 393 | Pixel 7/8 class |
| galaxy | 780 x 360 | Galaxy S class |
| large-phone | 932 x 430 | Pro Max / large Android |
| iphone-se | 667 x 375 | iPhone SE |
| iphone-std | 844 x 390 | iPhone standard |
| tablet-8 | 1024 x 600 | 8" Android tablet |
| tablet-11 | 1194 x 834 | iPad 11" / 11" Android |
| pixel-tablet | 1280 x 800 (unverified: from memory, 2560x1600 px at density 320; confirm at setup with `adb shell wm size` and `adb shell wm density`) | the owner's Pixel Tablet |
| tv-1080p | 960 x 540 (1920x1080 at 2x) | TV app |

Text scales: 1.0, 1.3, 2.0. Cheaper default: all sizes at 1.0, plus small-android, iphone-se and tablet-8 at 1.3 and 2.0. pixel-tablet joins the 1.0 set.

### L2 Android emulator runs
- Local on this PC: needs hardware virtualization (Hyper-V / WHPX enabled), the Android SDK and an AVD (`tools/emulator.sh` defaults to `m7_android12`). Known problem: the flutter tool crashes silently from Claude's shell (`docs/dev-tools.md:403`), so the agent runs emulator work from a terminal tab (the owner agreed, no owner hands) or a scheduled task, unless the crash is fixed. First task: a 30-minute probe that records whether `flutter test integration_test` works here. `integration_test` is already a dev dependency in `tv_test_app/pubspec.yaml:38`; patrol is not needed at first.
- GitHub Actions: `reactivecircus/android-emulator-runner` on ubuntu with KVM. It uses free-tier minutes (an emulator job is typically 15-25 min, estimate not measured), so run it on tags or manual dispatch only, not every push.
- Android TV emulator: possible with a TV system image; slow; optional.

### L3 Pixel Tablet (periodic) and L3b real-Wi-Fi night
- L3: the owner's Pixel Tablet (latest generation; Android version recorded at setup) on adb, USB or Wi-Fi debugging. Assumed to stay connected to this PC; one setup check confirms it. Periodic run by the agent: install the tagged phone APK, run an `integration_test` smoke that pairs with the Windows dev TV on this PC, take screenshots (`tools/emulator.sh shot`, or integration_test screenshots), and store them for a triaged look. Needs the tablet awake, charging, USB debugging allowed. Tablet pixels will not match the CI-rendered goldens; its images are for a human look, not a pixel diff.
- L3b (unverified idea): with the Pixel Tablet on the same Wi-Fi as the Windows dev TV app on this PC, the agent may automate real mDNS discovery ("Search again", pairing without typing an address) and a real-network night with no owner hands, driving the tablet by adb or `integration_test` and the TV by `tools/tv-dev.sh` or the sim phones. Open risks: Windows firewall and network profile blocking mDNS, router client isolation, the tool crash in Claude's shell (use a terminal tab). The probe in roadmap 2 and a second small probe on the tablet decide whether this works. If it does, real mDNS and a real-network night leave the hardware-only list.

### L4 iOS later
Codemagic Mac simulator (iPhone and iPad) can run `flutter test integration_test`. Cost: Mac build minutes on top of the current Test step (about 5m50). Not before the first public release. iOS images are never compared to the ubuntu goldens (fonts), so iOS stays at "no overflow exceptions" plus a human look.

### L5 Hardware-only list (deferred, not run per build)
These cannot be checked without hardware or a person and no automated substitute exists today. They are not run per tester build (this includes real iPhone hardware checks). They are asked of the owner only in the cases in section 6: real Android TV remote and focus, a real TV process restart on Android TV, an old (m16.3) phone against the new TV and the reverse (the agent may do the Android part itself with the kept APK; iOS may be impossible), iOS device behaviour. Real mDNS on Wi-Fi leaves this list if L3b works.

## 5. Roadmap

| # | Item | Size | Rough cost | Depends on | Slot | Done |
|---|---|---|---|---|---|---|
| 1 | S3 device checklist file | small, docs only | under $1 | none | now | [x] |
| 2 | L2 probe: does `integration_test` run on this PC from an agent terminal tab (virtualization, AVD, flutter tool crash); also can an emulator reach a TV on the LAN | 30 min | under $2 | PC virtualization (found by the probe) | now, next to S3 | [x] |
| 3 | S1 systest gap batch (plus `.fvmrc` or a Flutter version check in `tools/check.sh`) | 1 batch | $5-15 | the owner's go | before B9 | [x] |
| 4 | iPad landscape lock, EXPERIMENT (not decided). Today: the iPad key in `controller_app/ios/Runner/Info.plist:76-82` lists all four orientations (comment :72-75: added to pass ITMS-90474), no `UIRequiresFullScreen`; Xcode 27.2 (`codemagic.yaml:28`), deployment target 26.0 (`controller_app/ios/Runner.xcodeproj/project.pbxproj:363`). Apple deprecated `UIRequiresFullScreen` in iOS 26 (from memory, unverified), so with the 27 SDK the key may be ignored or the upload may fail ITMS-90474. Trial: edit on a branch and start `ios-testflight` manually on that branch (it also runs on any tag, so never trial it by tagging). The code side already asks only for landscape: `orientationFor` (`controller_app/lib/src/gyro.dart:83-86`, used at :249) returns only landscapeLeft/landscapeRight, and `controller_app/lib/main.dart:21` sets the same. Fallback if the key is ignored: keep all four orientations and make the layout cope, then add an iPad portrait row to the size matrix | small code item plus one iOS build | $2-5 plus Mac minutes | an iOS build (owner's word) | with BP3 | [ ] |
| 5 | S2 layout matrix helper (with text-geometry assertion) plus 6-8 key screens | 1 batch | $5-15 | size table | with BP3 | [ ] |
| 6 | L1a goldens: harness, tag, pinned CI job, "update goldens" workflow, 5-8 stable screens | 1-2 batches | $10-25 | #5 | before M17b | [ ] |
| 7 | L3 Pixel Tablet periodic run: setup check (Android version, adb, stays connected), then the agent's smoke and screenshots | 1 batch | $5-15 | #2 | M17b | [ ] |
| 8 | L3b Pixel Tablet + Windows dev TV real-Wi-Fi mDNS and night (unverified) | 1 probe, then 1 batch if it works | $2 then $5-15 | #2, #7, firewall and router allow mDNS | M17b | [ ] |
| 9 | L1b City Rush map goldens | 1 batch | $5-10 | #6, map screens settled | end of M17b | [ ] |
| 3b | Old Android builds: `release.yml` step that attaches APKs to the GitHub release on tags; and the one-off rebuild of m16.3 phone + m16.6 TV APKs, attached to those releases and copied to the local archive, which is done Nov 27 (Old-build APKs row); release.yml APK step not built | small | CI minutes | owner's word (the step) | step with the next tag | [ ] |
| 10 | L2 emulator smoke in GitHub Actions (tags only, 15-25 min, owner OK) | 1 batch | $5-10 plus CI minutes | #2 | before first public release | [ ] |
| 11 | First full system suite run (section 6), recorded in the run log | agent run plus one batched owner ask | owner minutes, asked once | #1-#6, #10 | before first public release | [ ] |
| 12 | L4 iOS simulator runs | 1 batch | Mac minutes | #10 | after public release, optional | [ ] |

Costs are rough estimates, not measured.

## 6. Cadence

"Full system suite" means: (a) `tools/check.sh` uncached; (b) the S1 systest tests; (c) the S2 layout matrix; (d) the L1 golden CI job; (e) the emulator integration run (L2) and the Pixel Tablet run (L3, with L3b if it works) once they exist; (f) the device checklist (S3), run by the agent wherever a device or emulator allows; (g) a run-log row listing which of these components existed at that run. Items that need hardware or a person (section 4, L5) are a separate batched owner ask, made only in the narrow cases below.

The per-build list below is the target. Today (2026-12-02) only the uncached check (`tools/check.sh`) and the S1 systest tests run per build.

Before each batch: its spec names its new system cases, and its first job adds them to this plan and to test/systest, tests-first. A tools- or docs-only batch says "no gameplay change; regression only".

After each batch: the full check's play-test count (test/systest) is quoted by verify. The emulator night (`tools/emu-night.sh`, from a terminal tab) is part of every build's gate; its PASS or FAIL line is quoted with the check.

Default: zero owner-hands time per tester build. Every per-build step is automated (CI, headless systest, screen tests, goldens, and the tablet or emulator run where it exists) or deferred.

| Trigger | What runs | Duration (est.) | Who runs it | Rough cost |
|---|---|---|---|---|
| Every change | `tools/check.sh` (analyze, tests incl. S1 and S2), CI | 14 min uncached (826 s at m17.1); CI similar | agent / CI | CI minutes only |
| Every batch | Above, plus batch review | as above | batch driver agent | inside the batch run |
| Every batch (verify) | Play-test count (test/systest) from the full check, quoted by verify | inside the full check | verify | none |
| Every batch (emulator) | Emulator gameplay run: blocked until emu1 (gate records "emulator run blocked: smoke tool crash") | not yet measured | agent, after emu1 | none yet |
| Batch that touches screens | Above plus the golden CI job; golden diffs triaged by the agent, real changes sent to the owner batched | +5-10 min (guess) | CI, agent | CI minutes |
| Every tester build (m17.x tag) | Uncached check, S1, S2, golden CI job, emulator job (once it exists), Pixel Tablet pair-plus-one-round smoke (once it exists). No owner hands | 30-60 min unattended (guess) | CI plus agent | CI minutes plus a small agent run |
| After a major UX change (new screen, layout rewrite, new picker mode) | Golden regeneration and agent triage, S2 matrix, tablet run, S3 rows for the affected screens | 1-2 h agent time (guess) | agent; owner only approves real golden diffs | $5-15 |
| After a protocol change | Full suite with the full-night systest, tablet full night, old-phone check with the m16.3 APK on the tablet or emulator, old-app vs new-app pairing | 2-3 h agent time (guess) | agent | $10-25 |
| Before each public release (first and later) | Full suite in full; check the Try-the-shop gate; one batched owner ask for anything hardware-only (real Android TV, iPhone) | agent half a day (guess); owner ask about 30-60 min if hardware checks are needed (guess) | agent, then owner once | $10-25 plus owner minutes |
| Periodic | Monthly, or every 4th tester build if sooner: golden sweep, tablet run, full night plus old-phone check, all by the agent. Also after every Flutter version bump | 1-2 h agent time (guess) | agent | $5-15 |

When the agent may ask for owner time (narrow list): (1) before the first public release, for the hardware-only list; (2) a change that only real hardware can check and that has no automated substitute (for example a new Android TV remote or focus behaviour); (3) a golden diff that is a real change to approve (batched, no hardware); (4) a one-time setup that needs hands (plugging in the tablet, accepting the adb prompt once with "always allow this computer"; this is not a recurring owner moment). Rules for every ask: ask once, batch everything, say why and roughly how long it takes, and do not ask per build.

Release policy notes (not part of the suite): how and when TV, Android and iOS releases ship is set in `docs/release.md` and the owner's rules; iOS review timing is Apple's and outside this plan. Whether a protocol change needs a same-day release is a release question, not a test one.

## 7. Assumptions and dependencies

OWNER marks items that need an owner answer. VERIFY marks dependencies still to check.

| # | Assumption or dependency | Status |
|---|---|---|
| 1 | Pixel Tablet (latest generation); Android version recorded in the run log at setup. Assumed to stay connected to this PC over USB or adb over Wi-Fi (one setup check). The adb authorisation prompt is accepted once with "always allow this computer" (the one-time setup in section 6, case 4); it only returns after a PC change; screen lock off; stay-awake while charging on; USB debugging on | decided; setup check pending |
| 2 | This PC supports virtualization (Hyper-V/WHPX) and has an AVD; emulator runs go from an agent terminal tab because Claude's sandboxed shell hits the flutter tool crash | owner agreed to the probe; result pending (roadmap #2) |
| 3 | GitHub Actions minutes and plan: a 15-25 min emulator job on tags only: owner OK. Remaining check: free minutes left on the plan | decided; minutes to check |
| 4 | Baseline images live in git; the owner approves diffs, after the agent triages and batches them | decided |
| 5 | Fonts: baselines are made on CI ubuntu at Flutter 3.47.8 (`ci.yml:30`, `release.yml:40`); the golden job must use `runs-on: ubuntu-24.04` (today `ci.yml:34` says `ubuntu-latest`, so the pin is a to-do); fonts are bundled and loaded in the test. Changing runner image or Flutter version means regenerating every baseline | decided in plan, confirm |
| 6 | A Flutter version bump changes rendering: regenerate and re-review baselines after each bump. There is no local Flutter pin (no `.fvmrc` in the repo), so a local run can drift from CI 3.47.8: add `.fvmrc` or a version check in `tools/check.sh` | to do (roadmap #3) |
| 7 | Phone app is landscape-only on Android and iPhone, so no portrait matrix there. iPad is different: `controller_app/ios/Runner/Info.plist:76-82` lists Portrait and PortraitUpsideDown for iPad (App Store rule, comment at :72-75), and there is no `UIRequiresFullScreen` key. The app asks for landscape at run time, but iPad in a split window may be portrait-shaped. The owner wants a landscape lock, but it is an experiment, not decided (roadmap #4): the keys were added to pass App Store check ITMS-90474 and `UIRequiresFullScreen` may be ignored on the iOS 27 SDK. Fallback: keep all four orientations, make the layout cope, add an iPad portrait row to the size matrix | experiment; to verify |
| 8 | No test accounts: the app has no sign-in. Firestore stats: VERIFY whether automated runs (emulator, tablet, integration_test) write stats, and if so add a test flag so they do not pollute stats | VERIFY |
| 9 | The owner's home Wi-Fi allows mDNS between phone and TV; guest or isolated networks are untested. L3b (Pixel Tablet + Windows dev TV) also needs the Windows firewall and network profile to allow mDNS | assumption, unverified |
| 10 | Old builds for old-version checks: VERIFY where the m16.3 phone APK and m16.6 TV build are stored durably. CI artifacts and TestFlight builds expire (about 90 days), so an old-iOS check may become impossible; checked: no APK was stored anywhere before Nov 27. The m16.3 and m16.6 releases carry only the Windows zip; `release.yml` builds AABs only into the `play-bundles` artifact (retention 30 days, `release.yml:125-129`), so m16.3's copy expires about Dec 24. Old Android builds were not kept before Nov 27. Done Nov 27: the one-off rebuild of phone and TV APKs from tags m16.3 and m16.6, attached to those releases and copied to a local archive (see the "Old-build APKs" row). Still open: add APK attachment to `release.yml` for future tags. The agent-run old-phone check is no longer blocked (the m16.3 APK exists). An old iOS build cannot be kept, so an old-iPhone check may be impossible | OPEN: `release.yml` APK step on future tags (roadmap 3b) |
| 11 | Codemagic cost if iOS simulators are added; the Xcode 27 move (Jan 2027) can change iOS timing | OWNER, later |
| 12 | Android TV emulator is optional; real Android TV hardware stays the reference | assumption |
| 13 | Protocol version is 1 everywhere, so the mismatch message is not device-testable until a bump; cover it with a unit or widget test | checked in code |
| 14 | iOS goes to internal TestFlight only; nothing here promotes builds | rule |
| 15 | PNG baselines add to repo size; cap the screen list and image size | assumption |
| 16 | Screens added in M17b (City Rush maps) come with S2 matrix entries from day one, or the sweep goes stale | process |
| 17 | Not in any matrix: accessibility (screen reader, OS display-size setting beyond text scale), dark mode, locale or right-to-left. Owner: dark mode and accessibility are out of scope for now | decided |
| 18 | Golden diffs: the agent triages first; owner time is only for real changes, batched (guess: a few minutes per batch). No per-build owner time is assumed anywhere in this plan | decided |
| 19 | Emulator to real TV on the LAN: VERIFY whether an Android emulator (NAT) can reach a TV on the home network. It may need emulator-to-emulator, the Windows dev TV on the same PC (10.0.2.2, as `tools/emulator.sh connect` uses), or port forwarding | VERIFY (part of the probe) |
| 20 | Fonts: toy_look bundles fonts (`packages/toy_look/pubspec.yaml:31`); VERIFY the other packages and both apps use only bundled or system default fonts and nothing fetched at runtime (no google_fonts found in a pubspec grep) | VERIFY |
| 21 | The uncached check takes about 14 minutes (826 s at m17.1); the full suite adds to that | measured earlier, see `the scoping folder/RESUME.md` |

## 8. Questions and answers (owner, 2026-11-27)

| # | Question | Answer |
|---|---|---|
| 1 | Which tablet, and can it stay connected to this PC? | Pixel Tablet, latest generation. Android version recorded at setup. Stays connected: assumed yes (USB or adb over Wi-Fi), one setup check |
| 2 | May the agent probe emulator support on this PC? | Yes, from an agent terminal tab, no owner hands |
| 3 | Golden tool | Plain `matchesGoldenFile` on pinned CI ubuntu |
| 4 | Who approves golden diffs? | Owner, after the agent triages and sends only real changes, batched |
| 5 | 15-25 min emulator job in GitHub Actions on tags only | OK |
| 6 | Dark mode and accessibility | Out of scope for now |
| 7 | Keep m16.3 phone and m16.6 TV builds durably | Yes in principle; the one-off rebuild of the m16.3 and m16.6 APKs is done Nov 27 (see the "Old-build APKs" row); only the `release.yml` step for future tags stays open |
| 8 | iPad portrait | Owner wants a landscape lock; it is an experiment, not decided (roadmap #4) |
| 9 | Owner-hands time per tester build | Zero by default; owner time only when absolutely needed (section 6) |

Still open, not blocking S3, the probe or S1: the `release.yml` step that attaches APKs on future tags (the one-off old-build rebuild is done Nov 27, see the "Old-build APKs" row); the iPad lock experiment; Pixel Tablet Android version (recorded at setup); whether the PC supports emulators (probe); whether L3b works (probe).

## Run log

One row per run. List which suite components existed at that run, so later runs compare like with like.

| Date | Trigger | Components that existed | Result | Notes |
|---|---|---|---|---|
| 2026-11-27 | plan written | check.sh, CI, Codemagic tests, headless tests, smoke (partly), manual lists | no suite run | No S1, S2, goldens, emulator or tablet runs existed. No tests added yet |
| 2026-11-27 | owner answers recorded | same as above | no suite run | Decisions are in the section 0 header box; cadence reworked to zero owner time per build |
| 2026-12-02 | docs update | not applicable | no suite run | Status box and state table brought up to date from the reports above |
