# Code health

Every known code change that isn't a feature: review findings and tech debt, grouped by where the code lives, so the work happens when that code is next changed. Started Nov 7, 2026 from the build 4 review ([R1](briefs/m12/build4-review-r1-report.md), [R2](briefs/m12/build4-review-r2-report.md), [R3](briefs/m12/build4-review-r3-report.md)) and the M12 tech debt in STATUS. The owner: "group them accordingly so they can be tackled when that portion of code needs to be modified again … weigh in risks and benefits."

**How it's used**
- A brief that touches an area reads its section, and takes the items marked *when touched* that fit the job (the job template says so). Done items move to the log at the end with their commit.
- *Now* items block the next build. *Before <milestone>* items are done before that milestone starts, because they'd cost much more after it.
- Risk is what a change could break and how well tests guard it; benefit is what it saves. Recommendation: **do**, **when touched**, or **leave**.

## Now: before build 4 (owner's yes pending)

| # | Area | What | Risk of the change | Benefit | Rec. |
| --- | --- | --- | --- | --- | --- |
| N1 | party_host, away card | B on any phone while the away card is up quits the round (the card hands B to the menus, and B pops the round's route). Every drop makes it reachable; it lands one step short of the picker. (R2 must) | Low: the card's controls only; a test presses B | A stray press can't end everyone's round | **do** |
| N2 | controller_app, waiting card | A `host_away` whose `host_back` was missed is never cleared: after a host lock, a link drop and the round ending, the phone says "The host has left" for good over a working link. (R3 must) | Low: clear the host's wait when the link is back; one provider, tested | No stuck card after a host lock | **do** |
| N3 | puzzle_game, mirror | Their dot draws 0.8 mm across, under the mirror's own 2.2 mm floor; it's what the owner asked to see. (R3 must) | Low: drawing only; a size test | The mirror does its job | **do** |
| N4 | puzzle_game, mirror | The mirror's bottom corner sits under the left stick in stick mode, dimmed by it. (R3 must) | Medium-low: the mirror's place changes; camera tests at 3 phone sizes | Nothing under the thumbs | **do** |
| N5 | party_host + connection | The host phone's own player can be held as "away" when its in-process link drops (it does, on every return from a lock): "P1 is away" flashes, the round pauses, other phones get `player_away` for the host. (R2 should, raised: the host log shows this drop after each lock) | Low-medium: the own player never gets a slot; tests for both host kinds | No false pause after the host locks | **do** |
| N6 | game_kit + protocol doc | The "Get ready" frame (`n: -1`): not in protocol.md, has no player list (a joined Arena shows no counters for 3 s), and isn't sent when no viewer is attached yet (a phone joining during the beat sees nothing). (R1 must + 2 should) | Low: one frame's fields and a doc row; tests on both | The beat looks right on every phone; the wire is documented before testers have it | **do** |
| N7 | metrics | `ratings` still shared with the live list (the aliasing 1107e fixed for rounds). (R1 should) | Very low | Saved summaries don't drift | **do** |
| N8 | controller_app, gyro | Tilt mode keeps sending on the host phone outside a round (start-up and resume ignore the phase). (R3 should) | Low: one gate, tested | Sensors off on the menus; the rule the pad follows | **do** |
| N9 | the TV app, storage | Triaged ([report](briefs/m12/fix-n9-triage-report.md)): **no crash**. Nothing is saved at a disconnect, the session write already catches and logs, and "Lost connection to device" was smoke stopping the app after the step failed. The storage holes it found are below (party_host, "Host writes"). | — | — | **closed** |

## When touched, by area

### connection
| What | Risk | Benefit | Rec. |
| --- | --- | --- | --- |
| **Smoke's `disconnect` step on the owner's PC:** the TV log had `Session of Smoke controller ended after 11 s` **twice** and no `Smoke controller disconnected` line, which `onClosed` always writes (`host_connection.dart:118`). So the session ended by another path, or the log lost lines. The phones' own logs on Nov 7 show the line as usual. Triage before relying on that step. | None (a triage) | Know whether a host-side close path is wrong | when touched: `host_connection.dart`, or run smoke once from the owner's terminal |
| The away grace is a wall-clock timer: it runs while the round stands still (a menu, the app hidden). (R1 later) | Medium: two clocks to reconcile | Fair grace when the host pauses too | when touched: pause or away code |
| `_sendView` re-sends everything to a re-pairing viewer except `host_away`. (R1 later) | Low | A late viewer sees the right card | when touched |

### game_kit, metrics
| What | Risk | Benefit | Rec. |
| --- | --- | --- | --- |
| The phone's viewer stats count the beat's 3 s as a late draw and a press during it as a 3 s touch-to-frame. (R1 later) | Low | Clean phone numbers in the report | when touched; before the M13 report at the latest |
| `game_session.dart` 319, `session.dart` 309 lines (aim 300). | Low | — | when touched |

### party_host
| What | Risk | Benefit | Rec. |
| --- | --- | --- | --- |
| **Host writes:** only the session file catches and logs a failure. Uncaught: the sessions folder listing (`session_store.dart:46-47`, so a broken folder can throw into `_refreshCounts`), export's create/copy, the unawaited preferences saves (pairings, consent, puzzle settings; the host id write retries and reports, `host_id.dart`), and `uploadNow`'s try with no catch; two reads drop errors silently (`saved_pairings.dart:18`, `providers.dart:317`). One storage boundary with narrow catches, one log line, plain-words snackbars for the adult's buttons. ([N9 Q2, Q3](briefs/m12/fix-n9-triage-report.md)) | Medium: a wider catch could hide real bugs; keep it to IO; injects a `SessionStore` | A host on a full or locked disk keeps playing and says why | when touched: stats or storage; **before M13** (best times are saved) |
| The beat counts 16 ms ticks, not the host's clock (3008 ms; a stall stretches it). (R2 should) | Low | An exact beat; the same clock as the rest | when touched: `Pausable` |
| The away log lines remember numbers forever, so a reused number logs wrong. (R2 should) | Very low | Correct logs | when touched |
| Sizes: `server_game_host.dart` 399 (split before it grows: the away slots' wiring could go with `away_slots.dart`), `pause_menu.dart` 385, `host_fakes.dart` 382, `join_screen.dart` 363, `providers.dart` 389 (the next host provider wants its own file), `host_service.dart` 359; `games_screen.dart` holds two screens (picker, level list). (1107f Q5) | Low | Room for M13's round moments | when touched; `pause_menu` and `providers` before M13 |
| `GameField` takes 9 constructor parameters (`game`, `playing`, `debug`, `hosting`, `keyboard`, `roundTags`, `onEvent`, `onClock`, `onFinished`; `game_field.dart:18-29`), where a parameter object is due past 5. | Low: the round's wiring, a test at the call site | A new field joins one object | when touched: a parameter object |
| The local-pad filter is written in two places, in opposite senses: `arena_waiting_card.dart:142` reads only local pads, `controller_menus.dart:155` addresses only phones (the same split in `pause_menu.dart:313`, `pause_menu_widgets.dart:18`). | Low: which pad each screen reads | One rule for local against a phone's pad | when touched: one shared helper |

### puzzle_game
| What | Risk | Benefit | Rec. |
| --- | --- | --- | --- |
| Long functions: `_computeScreen` 120, `packTray` 104, `game.dart` `update()` 103 lines. (M12 debt) | Medium: layout and rules, but well tested | Easier chaos events and new modes | when touched |
| A carried full-size piece can be clipped at the world's top. (M12 debt) | Low | Looks right | when touched: the camera |
| `_puzzleLoad` reads the files a second time, with no seam. (M12 debt) | Low | Faster start, testable | when touched: the library |
| `match_painter.dart` 332 lines. | Low | — | when touched |

### controller_app
| What | Risk | Benefit | Rec. |
| --- | --- | --- | --- |
| `gyro.dart` 353 lines; `DiagnosticsScreen.build` long. (M12 debt) | Low | — | when touched |
| `PhoneHost.dispose()` doesn't wait for a `start()` in flight: stopping within ms of hosting leaves the service's 10 s timer behind (tests wait on `host.started` instead). Make `dispose` await the start, then drop `started`. ([1108a Q3](briefs/m12/bug-1108a-fix-report.md)) | Low: the host's lifecycle, well tested | No leaked timer on a fast stop | when touched: `phone_host.dart` (likely the 1108b freeze fix) |

### tools and housekeeping
| What | Risk | Benefit | Rec. |
| --- | --- | --- | --- |
| The advertising log line still tags `[tv]` on a phone host. | None | Clear logs | when touched |
| `tv_test_app/flutter_*.log` crash files pile up (git-ignored); a leftover job folder `E:\AI\game-controller-m12-jobs\flash-20261107-090106-3357`; one stray `E:\game-controller-m12-jobs`. | None | Tidy disk | leave until a cleanup |
| The PRD M12 acceptance tests aren't copied into the checklist. | None | One list for the owner | before M12 closes |

### M14 bugs1

The "could" findings of [bugs1's review](briefs/m14/bugs1/REVIEW.md) that the fix batch left, one line each; its must and should findings are fixed, and the `cat_paint_test` rename and `PuzzleView` drawing its frame's cat were done there.

| What | Risk | Benefit | Rec. |
| --- | --- | --- | --- |
| `cat_head.dart:49` draws the pupil at the full gaze, 0.2 units out of the eye. | None | A round pupil | when touched |
| `bugs1/c1-big-cat-report.md:16` says 7 files changed in `lib` where 11 did, and misses `cat_view.dart`. | None | A true record | when next read |
| `puzzle_twins_test.dart:245` changes only the right wing's colour, so it passes whether the mirror marks look-alike targets only or all. | Low: the look-alike hint | A test that could fail | when touched |
| `twins_library_test.dart:67` calls every pair in a twin group a direct twin, though groups are chains of turns. | Low | A test that matches decision 3 | when touched |
| `twins_library_test.dart:34`'s second reading borrows the rule's own thresholds, so a wrong one is not caught. | Low | A real second opinion | when touched |
| `twins_library_test.dart:76` asserts two facts that cannot fail (`rotation` null, `containsAll`). | None | Fewer hollow lines | when touched |
| `mirror_painter.dart:134` draws a look-alike's target at 0.5/0.18 alpha; check the two wings read apart in Night on a device. | Low | A verified decision 5 | when a device is free |
| `arena_waiting_card.dart:22`'s doc still promises "Press A when you're ready" and "a ✓ once they are ready". | None | A doc that matches the card | when touched |
| `arena_touch_ready_test.dart:82` taps Ready with one player joined and passes only because no time advances between taps. | Low | A test that cannot hang on a tick | when touched |
| `arena_waiting_widgets.dart:59`'s `maxLines: 1` and ellipsis were an unlisted display change. | None | A listed change | when touched |
| `arena_text.dart:27`'s `readyButton` and `readyLabel` are both "Ready", so they can drift. | None | One word | when touched |
| `bugs1/t1-look-midgame-report.md:54` lists `round_palette_hold.dart` under Delete, though the commit deletes it from the tree. | None | Correct steps | when next read |
| `look_midgame_test.dart:84` checks no clock or coins survive the look change in the Bumper Round. | Low | The brief's promise proven | when touched |
| `look_midgame_test.dart:35` checks the painter's palette, not a colour drawn. | Low | The look shown, not handed | when touched |
| `round_palette_test.dart:17` ends while the view still runs, so no palette check follows a joined game's end. | Low: the palette | A closed loop | when touched |
| `arena_hud_coins_test.dart:124` draws four players only in the one-line bar, never the tall bar's second line. | Low | The case the brief names | when touched |
| Sizes: `match_painter.dart` 377, `lobby_music.dart` 348, `arena_waiting_widgets.dart` 343, `view.dart` 330, `puzzle_painter.dart` 326, `arena_waiting_card.dart` 324. | Low | Room under the 380 stop | split `match_painter` at the HUD seam; others when touched |

### M14 bugs6 leftovers (run review of Nov 14, 2026)

- **puzzle_game (mirror)**: the redone Medium car (9 pieces) has no opponent mirror on an iPhone-sized phone with the D-pad, though it has one with no pad. Risk: low (rule 7 allows "absent"). Rec.: a device look at Medium car on a D-pad phone; if it matters, give the mirror a smaller scale for big boards.
- **controller_app vs puzzle_game tablet_board_test**: the small iPad boat is pinned at 8.930715 / left 238.081 in `controller_app` and 8.930159 / 238.103 in `puzzle_game` for the same board and box. Risk: low. Rec.: find why before either is re-pinned.
- **party_host (screens)**: `game_screen.dart` 373/380 (before bugs11's next change) and `puzzle_screen.dart` 380/380 lines; `_Results` takes nine parameters (guidelines allow five). Rec.: split each along its waiting/pick seam and fold the results card's menu options into one value object as the next change to either.
- **puzzle_game (carry)**: `_isPlacing` scans every piece per carrier per step; Fixed, unverified: needs device check of the frame budget. Rec.: reuse one buffer and skip filled pieces.
- **party_host (settings)**: `reset()` drops a device test's `CAT_PRESET` define; wrap the reset value too. Risk: debug-only.
- **party_host tests**: `controller_menus_test.dart:143` uses a bare 24 press count; name it or count the buttons.
- **puzzle_game (messages)**: Medium's big-piece message reads `Mark 1 or 2 pieces "big".`; restore "one or two" if the wording matters.
- **metrics**: the recorder's `player_result` path (moving/placing seconds) has no party_host test; add one before the next metrics change.
- **puzzle_game (tray packing)**: the tray-packing test's visible-share floor is 0.50 (raised from 0.45 in b012c) because the lowest piece is now the lighthouse's `tower top`, 0.518 in the narrowest made-up tray (seed 0, flat, width 19); every piece of the redone dragon, tower and tractor sits above it. Risk: a Hard piece partly hidden in a very narrow tray. Rec.: a device look at the three redone Hard pictures on the smallest phone — their tray is unmeasured on a device — or reshape a piece that reaches the floor; the Medium butterfly also loses its mirror on the 852 px phone (pinned in mirror_pad_test).
- **party_host (best times)**: the old Medium best times were cleared once by `bestTimesVersion` 1 (B-012; Fixed, unverified: needs device check on a real host). Debt: `redoneMediumPuzzleIds` is six puzzle ids as literals in `party_host` (guideline §2), pinned by a test against the library's Medium puzzles; a later redo extends the list and bumps the version. Rec.: read a `redrawn` field from the puzzle data. The Hard dragon, tower and tractor times were not cleared (the owner said Medium only): owner decision, tracker B-012. Also `packTray` stays 104 lines (above) and `split_layout.dart` is 389 lines (split with its next change).
- **puzzle_pick.dart (Back during load)**: `_picked` has no `mounted` check after `await puzzleLibraryProvider.future`, so pressing Back while the library loads can throw. Rec.: `if (!mounted) return;` after the await, with a test.

- **toy_look ListTile colour (B-017)**: `toy_theme.dart:41` gives every ListTile `colors.onBackground` (white at night), so a tile on paper is only ink where something puts it back: `ToyCard` and `controller_app/lib/src/ui/paper_tiles.dart` (two copies of the rule). Rec.: make `toyTheme` take `colors.ink` only for tiles on paper (the TV app too), then delete `paperTileTheme` and ToyCard's copy in the same job.
- **Contrast helper twice**: the WCAG ratio maths sits in `packages/toy_look/test/contrast_test.dart` and `controller_app/test/stick_text_contrast_test.dart`. Rec.: one helper in `toy_look`'s testing library.
- **Tests rewrite tracked pictures**: a full suite run rewrites `docs/design/maps/*.png` (map_render_test) and `site/shots/*.png` (site_shots.dart). Rec.: write them to a temp dir unless a flag is set. Also the PNG tests in `packages/puzzle_game/test/*_png_test.dart` (m13 sheets, puzzles) rewrite `docs/design/**`; the runner now drops that churn on a result-4 stop (Nov 15), but the source fix is the same flag.

- **B-019 review leftovers (bugs10, Nov 15)**: (1) `packages/party_host/lib/src/live_stats.dart` is 380 lines (the brief cap, over the ~300 aim); split the upload queue and the ping sampling out at the next stats job. (2) `StatsService.pause()`/`resume()` end and save a session, which the names do not say; rename (`endForBackground`/`resumeForForeground`) at the next stats job. (3) `live_stats_lifecycle_test.dart` (TV case) and `live_stats_test.dart` wait on real time (`sessionGap` is a real `Timer`); drive them with `fake_async` when the timers are injectable. (4) The runner's `run-base` for a multi-job run is the last job's own commit when a run is restarted after a hand-fix; the later reviews then see only the second job's diff. Rec.: write `run-base` once at the first start. (5) The runner skips tests-first proof and the worker review of a job hand-committed after a stop, and a review job's `site/shots` churn is not dropped (result 4, report not applied). Rec.: fix in `tools/run-jobs.sh`.

### M14 bugs11 leftovers (run review of Nov 15, 2026)

- **solo_arena_card_test (the map played)**: "opens on Surprise me" (`solo_arena_card_test.dart:52`) is proved only by the absent `chosenMap-pinball` key, not by the map the round played. Rec.: also assert `arenaSnapshot(tester).mapId` is not `pinball` after `roundStarted`.
- **solo_arena_card_test (the helper)**: `openNightBumperCard` (`solo_arena_card_test.dart:17`) serves test 2 only and repeats the setup of test 1. Rec.: parameterise it with the `setMap` case or inline it into test 2.
- **night_start_screen (the comment)**: `night_start_screen.dart:74` says "for two" where the Shape Race join screen shows for two or more. Rec.: say "for two or more".
- **next-map proposal (a report only, not built)**: for the follow-up brief of `b020-next-map-report.md`, carry the sizes 373 / 381 / 370 (not 379 / 387 / 376); the Right press at `menu_press_test.dart:61-64` moves off Change mode when the button goes second; a step for `docs/design/party-night.md:107` (the button line of the results); how the callbacks of `_ResultsBody` are carried (it has nine parameters, the proposal adds the tenth) and that the `Wrap` at `:68` belongs to `_ResultsBody`; and that the base of `game_screen.dart` in the run report was 379, not 380.
- **B-021 review leftovers (bugs11, Nov 15)**: (1) `_ResultsBody.build` in `arena_results.dart` is 67 lines (guideline ~60); extract the night's Next/End night row and the plain three-button wrap into two widgets at the next results change. (2) `debugKeys` in `game_debug_overlay.dart:12` is a public top-level set exported by `party_host.dart`; hang it on `GameDebugOverlay`. (3) `end_night_arena_test.dart:66` asserts `5 + points` where the played round's points were 0 (Robo took the coins), so it cannot fail on lost points; end the night on a card with known non-zero points. (4) `end_night_arena_test.dart:90` and `end_night_puzzle_test.dart:100` run the phone-host case at 960x540 where `shareView` changes no layout; use a phone surface (852x393). (5) No focus pins: Next keeps the first focus on the Arena card, and Right from Next reaches End night on Shape Race's card. (6) `_showAfterNight` is copied in `game_screen.dart:281` and `puzzle_screen_results.dart:20`; one helper beside `isGamePickerRoute` in `leave_round.dart`. (7) `arena_touch_solo_night_test.dart` now loads fonts from `../toy_look` so it fails when run from the repo root (as `arena_touch_ready_test.dart` already does); make `toy_fonts.dart` find the package root; its comment says "measured" though the test measures nothing. (8) `roundsLeft` now answers 0 for a night ended early (pinned by a test in bugs11 wrap-up); no `lib` code reads it. (9) The `site/shots/*.png` churn in the two b021 runs was generated by the check and dropped by the runner, not written by the workers. (10) The solo-card stability fix (`playedMap`) was a real flake (1 in 6): the unseeded `Random` in `game_screen.dart:88` picks the Surprise me map.

### M14 stats1 (metrics report)

| What | Risk | Benefit | Rec. |
| --- | --- | --- | --- |
| `ModeRow._row` (`report.dart:217`) is 57 lines, against the guideline ~40, and each stats column added since lengthens it (a1 review, fix1). | Low: the row builder, covered by the report and CSV tests | A new report column does not grow one function | when touched: the next report column |
| `session.dart` was 340 lines when measured, 364 after stats2 (aim 330 in the b5-1 brief, ~300 in the guidelines, 400 limit): the split left 324 and b5-2's round offset took it back over (run review). | Low: a pure move, covered by the metrics tests | Room for the next metrics addition | when touched: move the round-map block into `roundEnded`'s helper first, as the value object takes the collection with it |
| `SessionCollector.roundEnded` (`session.dart:244`) takes 9 parameters (a2 added `robotWin`; the guidelines allow 5) and its body (`:238-278`) is 41 lines, against ~40. Rec.: a `RoundEnd` value object and the round-map block (`:246-263`) as a private helper (a2 and b5-2 reviews). | Low: the session's record, covered by the stats tests | A new round field does not touch the arguments of every call | when touched: the next round field, as one job before it |
| `session_clean.dart`'s name fits half its contents: it holds `HostType` and `cleanDevice` beside the string cleaning b5-1 moved there. | Low: a rename, no behaviour, `metrics.dart` keeps its exports | A reader knows what the file holds | when touched: rename it `session_format.dart` |
| `cleanDevice` (`session_clean.dart:40-44`) keeps bare `16`, `40` and `2000` for its text and device-size bounds, against the magic-number rule; the move re-added them unchanged. | Low: it only changes what a bad device reports | One place to change a bound | when touched: name them (`maxModelChars`, `maxDeviceMm`) with the reason in the doc |

### M14 bugs12 leftovers (B-023 review of Nov 15, 2026)

- **Host Stats row hint logic**: `_HostStatsStatus` (`settings_sections.dart`) tests `state.consent == null` for the "Tap to choose" hint; the text layer could return a nullable hint (`SettingsText.hostShareHint(StatsState)`). Low risk, when the row is touched next.
- **Host Stats row on error**: `SettingsText.hostShareLine` shows "last try failed" and drops the uploaded/waiting counts, while `HostText.statusLine` keeps them. Kept short on purpose; revisit if the owner wants the counts.
- **Consent test key**: tests spell the prefs key `'statsConsent'` (private in `live_stats.dart`); a `party_test` accessor would keep it in one place. Pre-existing in `host_stats_test`.
- **Host disposed under the prompt (f1 review, 4)**: `HostScreen`'s "host disposed" pop pops the top route, which would be the dialog; pop the host route itself. Needs the host to die while the prompt is up (Stop is behind the dialog), so very unlikely.
- **`joinPhone` helper copied** in `first_host_consent_link_test.dart` and `host_focus_pad_test.dart`: `test/support/host_app.dart` has the one `first_host_consent_input_test.dart` uses; move the other two to it when those files are next edited. The link test also repeats `first_host_consent_test.dart`'s assertions, and joins over a real socket like the focus-pad test (guidelines section 9 allows that only for connection tests): write the exception down there.

### M14 bugs13 leftovers (arena-waiting review of Nov 15, 2026)

- **Arena card split**: `_cardBody` is 56 lines and `_tick` 43 (guidelines: about 40); `arena_waiting_card.dart` (365) and `arena_waiting_widgets.dart` (354) grew for B-013, B-024 and B-025. Split the ready row, roster and maps into their own widgets in the next card job (*before a milestone* that touches the card).
- **Doubled pins**: `arena_row_touch_test.dart` re-pins three paths (Ready button, a joined phone's A, remote OK/Enter on the focused row) that `arena_touch_ready_test.dart`, `arena_phone_card_test.dart` and `arena_waiting_test.dart` already pin; move them back when those files are next edited. The run is not broken by it (the file as a whole fails on the old code).
- **Narrow touch card**: an own player's Ready line beside Back below 852 px wide (the 600 px window) is untested.

### M14 stats2 (build columns)

| What | Risk | Benefit | Rec. |
| --- | --- | --- | --- |
| The "+build" rule lives in three places: `controller_app/lib/src/app_info.dart:19` writes it, `packages/party_host/lib/src/host_identity.dart:69` builds it from a display label, and `packages/metrics/lib/src/session_clean.dart:42` splits it again (run review). | Low: all three cap the build at 9 digits today, so nothing is sent and then silently dropped | One rule for the two writers and the reader | when touched: move one `appWithBuild` into `metrics` and call it from both apps |
| `HostIdentity.appWithBuild` (`host_identity.dart:70`) takes the build from a regex match on `versionLabel`, a display string, so a rewording of the label ("1.2.3 build 45", a TestFlight label) drops the build from the session and no test notices (run review). | Low: today's labels carry "(123)" | The display string can change without losing data | when touched: a `build` field the shell passes; the phone's host identity (`controller_app/lib/src/host/phone_host_setup.dart:31`) is the wiring that comes with it, pending bugs12 |
| `host_service.dart` is 359 lines, back under `m12-report.md` §2's 360 budget after the host id handling moved to `host_id.dart` (sentry1 host-id). | Low: covered by the host tests | Room for the next host change | when touched: split the service before adding to it |

### M14 bugs14 leftovers (B-027 watchdog, B-028 band; reviews of Nov 15, 2026)

- **Watchdog**: a `play()` that throws restarts the whole engine (one bad effect key restarts every 5 s; restrict to "loop voice also gone"); "frozen" is exact equality of the loop's place (carry the loop length in `SoundPulse`); fixed 5 s cooldown never widens for an engine that cannot come back; `SoundPulse` sits in `sound_watchdog.dart` though `sound_loop.dart` imports it (move beside `SoundLoop`); a paused loop whose engine failed waits for the resume; `isLoopWanted` is public only for the test; no player-level test of `_loadTried` (needs a fake engine seam); `sound.dart` is ~350 lines (split the watchdog/lifecycle wiring when next touched); `_load` is 45 lines.
- **Band**: `TakenNoticeNotifier.build()` returns null and only listens (seed from the snapshot, up to 1 s late); no test for the `_announced` reset in `build()` and the `asked == null` branch; its tests wait a literal 5 s instead of `takenNoticeDuration`; the notifier could move to `providers/view.dart`; `askedCharacter` dartdoc should say it is also null after a drop. The phone host's own band (Play on this phone) ends on the 5 s only; an accessory that was taken shows no band; the band can sit over the host-away card up to 5 s (all left on purpose).

### Coverage and Arena music leftovers (bugs15, Nov 16)

- party_host, `arena_music_test.dart`: no test that Back from the Arena card leaves the lobby loop playing (`HostMusic._waiting` is cleared on `roundScreenClosed`). *when touched*
- party_host: `game_screen.dart` (378 lines) and `lobby_music.dart` (364) sit past the about-300 aim; split the stage reporting out of `GameScreen` and the round/lobby choice out of `HostMusic` at the next change. After Play again one frame of the `arena_final` loop can sound before the phase is `playing`: guard clock reports until then. *when touched*
- tools: `coverage_imports.dart` and `coverage_summary.dart` each hold the generated-suffix list (keep one); the generated `coverage_all_test.dart` has an empty body, so a lib file added without rerunning the generator stays uncounted until `tools/coverage.sh` runs (it regenerates); `assets` has one lib file and no test setup, so it is not counted (419 of 420 files). *leave*
- The generated coverage tests are excluded from the analyzer in each `analysis_options.yaml` because their imports are unused on purpose (`review.sh` forbids ignore comments). A broken import still fails the test run.

### M14 sentry1 (phone consent, Nov 16)

- controller_app, `settings_screen.dart` (371 lines): the crash reports row's words live in the app because `SettingsText` and `ConsentText` have no switch text; move them next to `ConsentText.crashBody` when the TV's Stats screen gains its "Crash reports: on/off" row, so both apps say the same thing. *when touched*
- controller_app: the connect screen asks the two questions only in a launch (`launchConsentAskProvider`, turned on in `main()`), so a widget test that mounts `ControllerApp` starts past them. A test that wants the prompt overrides it; keep the pair of providers together if a third launcher (a screenshot tool, the Windows shell) ever needs the same. *leave*
- party_host crash: four `on Object` catches hold only a comment (`crash_reporter.dart:72`, `sentry_reporter.dart:80`, `:90`, `crash_start.dart:58`): log one line with no error text through the package's `LogSink`, so a reporter that always fails is visible. `installCrashHandlers` chains a new handler pair on every call: make it install once. `scrub.dart` replaces names as case-insensitive substrings ("Sam" turns "same" into "[name]e"): match on word boundaries or say the over-replacement is intended. *when touched*
- party_host: `LiveStats.setConsent` and `ConsentNotifier.setStats` both write `statsConsent` (the design says the notifier is the only writer): let `setConsent` change only its state on that path. `crashNamesProvider` has no `ref.onDispose` clearing `CrashReports.playerNames`. `settings_text.dart:72` still says stats are sent "only if an adult allows it on the device that hosts", while the switch is the phone's own answer. The ~490-character crash prompt body sits in a plain `Text` in a fixed 560 px box (wrap it in a scroll view if a small panel clips it).
- Tests: `launch_consent_test.dart:68`, `settings_consent_test.dart:24` and `consent_migration_test.dart:15` assert less than their names say (the first two also hold on the old code); `stats_retry_once_test.dart` "reading flag clears when a read fails" repeats `stats_screen_failure_test.dart`; `fake_crash_off_test.dart` "kept once on" repeats `crash_reports_test.dart`; party_host's own tests import `src/testing/fake_crash.dart` where the apps use `package:party_host/testing.dart`. `controller_app/test/coverage_all_test.dart` got two imports by hand: rerun `tools/coverage.sh`.
- `tv_test_app/lib/src/app_info.dart` holds a second copy of `appWithBuild` (identical to the phone's): share one helper when a file both apps may import exists.
- Sizes past the ~300 aim after sentry1: `host_text.dart` 374, `settings_screen.dart` 371, `live_stats.dart` 369, `connect_screen.dart` 353: split at the next touch.
- Not verified by any test or review: `sentry_flutter` 10.4.0 internals (whether its integrations install their own error handlers, whether `Sentry.close()` then `enable()` restarts it); the in-app prompts' look on a phone and a TV; the legacy `shareStats` migration on a real phone. Device check in the owner list.

### Fire-and-forget futures the strict lints surfaced (bugs15, Nov 16)

Each is now `unawaited(...)` with no behaviour change; the failure would be lost silently. *when touched*

- party_host: `night_scoreboard_screen.dart:83` and `pause_menu.dart:342` discard dialog futures (no ordering risk).
- controller_app: the four `SharedPreferences` writers (storage, profile), `discovery.restart` (no internal catch), `host.disposed.then` without `onError`, and the two shader/consent loads; see lint-3-apps-report.md.
- connection: the swallowed close errors at `host_connection.dart:120` and `client_connection.dart:139`, `host_server` close, `frame_view` cancels (lint-2-core-report.md); `in_process_link.dart` now closes `toHost` before `toController` whichever end closes (not observable today).
- `FakeHaptics`/`FakeStats` `failWith` wrap a non-Error, non-Exception value in `Exception`: no test sets one. `pause_menu.dart` is exactly 400 lines: split it at the next edit.

## Carried into M16 (M14 closed, Nov 17, 2026)

M14 closed at `m14.9` with no code left in flight. These cross the milestone boundary:

- **Ten device checks the owner has not run yet:** B-017, B-018, B-019, B-020, B-021, B-023, B-027, B-028, B-029, B-030. Each fix is in and unit-tested; what is missing is one real-device look, and what to check is in [briefs/m14/STATUS.md](briefs/m14/STATUS.md). This is not code debt: no change is needed unless a check fails.
- **One open owner question:** should dropped sessions (not uploaded, no share marks) show on the Stats screen? It is decided in M16, not before.
- **The deferred items below**, still taken when their area is next touched. The M14 leftovers most likely to meet M16's work: the stale-lift pattern the sticks no longer have on the D-pad, small button and face buttons (`pad_widgets.dart`, `face_buttons.dart`); the uncaught `pad.stick` in `_AnalogStickViewState.dispose`; the `live_stats.dart` 380-line split; and Sentry name scrubbing over-blanking one-letter nicknames.

M15 streaming is parked: its own open items stay in [briefs/m15/STATUS.md](briefs/m15/STATUS.md) and are not M16's.

## Before a milestone

| Before | What | Risk | Benefit of doing it first | Rec. |
| --- | --- | --- | --- | --- |
| **M14 stats / the next report table** | The new round columns have no reader: per-round frames and fps (`frames_drawn`, `frames_late`, `fps`, a3) and the round's start offset (`start_s`, b5-2) are in the summary and the CSV only (run review). | Low: the CSV is tested; a table is one new reader | The table shows the columns mean what they say, before anything charted depends on them | **do** before the milestone whose report ends with a new table |
| **M13** (countdown, celebration, last-15-s warning) | A round's moments and log lines live in the puzzle's screen; the Arena logs no start or end. Move them to the shared round flow (`GameSession`/`Pausable`). (R2 later) | Medium: both games' screens | M13's moments are written once for every game | **do** before M13 |
| **M13** | "Seconds left" is computed three times from three clocks (the slot, the host card, the phone card). One countdown rule. (R1 later) | Low-medium | The last-15-s warning has one source | **do** before M13 |
| **Look-and-sound** | Colours and card text as literals: the mirror's orange copies `playerColors[1]`; the cards' opacities; "P2 is away" vs "Player 2 is away" already differ. One palette and one string table. (R3 + R2 later) | Low | A re-skin changes one place | **do** at its start |

## Done
- connection, before adding a message (sentry1 stats-optb): `host_connection.dart` 392 lines split into it and `host_connection_info.dart` (`toInfo`, `latencyLine` as library-private functions), and `client_messages.dart`'s `onData` (60 lines) split into it plus `_onControlMessage` and `_onViewEvent`. Now 364 and 44 lines, `onData` 35.

### M14 sentry2 (unmarked sessions dropped, Nov 16)
Review of `docs/briefs/m14/sentry2/REVIEW.md`, minor items left open: `live_stats.dart` is at the 380-line cap with the drop rule in three places, so split the upload queue into `session_upload_queue.dart` at the next stats job; `skippedSessions` is written once per dropped file and never pruned (batch the write, prune ids whose file is gone); a dropped file leaves no log line; `StatsState.waiting` doc should say unmarked sessions never count; add tests for all-`share: false` (still uploads totals) and consent off (no skip written); `live_stats_unmarked_test.dart` spells prefs keys as literals and uses real-time `waitFor` (B-019).

### M14 bugs16 (B-031 stick dispose, Nov 16)
Review of `docs/briefs/m14/bugs16/REVIEW.md`, minor items left open: the D-pad, small button and face buttons (`pad_widgets.dart:147`, `:283`, `face_buttons.dart:23`) keep the stale-lift pattern sticks now survive (`UnmountedRefException` only when the root scope goes; add the mounted guard and a dispose release in a later wave); the deferred release in `_AnalogStickViewState.dispose` has no catch around `pad.stick` (log through `LogSink`); the tests-first gate runs a new test file whole, so one failing test proves the file (run per test name or fail on a mixed result). Ruling: `stick_dispose_test.dart`'s normal down/move/up test is the named regression guard of brief item 1(c), an allowed exception to "fails on the old code".

### M16 phonehost1 (frame foundation, Nov 20)
Minor items from `docs/briefs/m16/phonehost1/REVIEW.md` and `wave3-review-report.md`, left open: give the other picture tests in `packages/` the `UPDATE_PNG` guard from one shared helper (every `tools/check.sh puzzle` still rewrites committed PNGs; `m13-tablet-board.png` is committed stale at 126,808 bytes); the `_updatePng` write branch is run by nothing; `host_frame_test.dart` focus test should also assert the moved button's rect is its frame rect times the scale, and `_ignore(_Seen seen)` has an unused parameter; `host_frame_screen_test.dart` restates 64/84/48 instead of the exported height consts and does not assert the title's left edge; the 960x540 frame and `s = min(W/960, H/540)` are written in four places (export the design frame or move the five-device table to `test/support/`); `s7-report.md` "smallest text" covers paragraph text only (painted badge numbers are not counted); `safe_area_test` keeps an unread `bodyFill` key and `host_frame_look_test.dart:139` comment claims a device-px assert it lacks; `f1-report.md:13` wording on `ToyLookScope.of`; `live_stats_share_test` failed once in a full host run (shared state with another test).

### M16 phonehost2 (screens in the frame, Nov 20-21)
Minor items from `docs/briefs/m16/phonehost2/REVIEW-run1.md` and the wave reviews, left open: bare place numbers 1/2/3 in `night_scoreboard_widgets.dart` `_medalOf`; `badgeNumberFloorPx` public but unread; `night_screens_test.dart:96` conditional right-press; `coverage_all_test.dart` import list lacks `award_tile`, `night_footer_buttons`, `score_row`, `score_row_parts`, `host_frame_screen`, `round_segment` (regenerate with `tools/coverage_imports.dart`); the `UPDATE_PNG` guard never compares the render with the committed picture; the five-device table and the night openers are copied in six test files (move to `test/support/`); `join_screen.dart` `_frameBodyFloorPx = 392` repeats the frame arithmetic and `join_side_panel.dart` has a second 0.45 away opacity and a bare 1.2; the join screen's `FittedBox` fallback shrinks type for an unframed caller (`puzzle_continue_test`); the matrix test requires only one of a screen's way-on keys and checks the name fit on the final scores, not the mid-night board.
Flaky: `live_stats_share_test` ("a phone that said no is left out of the upload, while the saved file keeps both") failed twice in full host runs (phonehost1 and 2026-11-21 02:29 wave check) with the two IDs in the other order (`Expected: [phone-yes, phone-no]  Actual: [phone-no, phone-yes]`, no seed: it passes alone and on the retry); the order of two uploads depends on shared state.

### M16 phonehost3 (pad clearance, clipped labels, Nov 21)
Minor items from `docs/briefs/m16/phonehost3/REVIEW.md` and `wave2-review-report.md`, left open: one shared content-width helper for a ToyButton label (night footer and results controls each restate it; the controls measure without the DefaultTextStyle/text scaler); `nightFooterButtonsWidthPx` is read only by tests; five-player night names (3 + 2) use half-stage slots under third slots; `labels` restates `buttons` in `puzzle_results_widgets.dart`; the night/controls test harness lays the frame in the whole device box, not the gate's room below the bar; copied helpers `frameScaleAt`/`drawnArmsInBoardBox` in two pad tests; `host_overrides.dart` uses the bar constant while `hostBarHeightProvider` is 0 in the frame (say why in the doc); night_start_screen.dart doc says 286 px at six names.

## M16 bugs1 leftovers (Nov 21)
- night_start_back_out_test.dart:39 is named "the frame's back arrow" but taps the Shape Race pick's arrow; the start card's own frame arrow is never tapped (reword or pump the card above a home route).
- award_tile.dart:41 awardExplanationFixedPx is exported but read only in its file; make it private or fold it into awardExplanationHeightPx.
- f1-report.md:43 self-check 3 cites night_start_frame_test.dart:240-257 as proof for pairings it does not test.

## M16 process1 leftovers (Nov 21)
- `packages/party_host/test/support/all_looks.dart` `pumpHostLook` takes 10 named parameters (guideline limit 5); fold into one mount-options value object when `pumpHost` next changes.
- The award tests `award_explanation_{size,tv,looks}_test.dart` each copy `_Case`, `_cases`, `_tileWidthPx`, `_TileUnderTest`, `_expectInside` and the two keys; move them to one support file in a brief that allows editing all three.
- `tools/run-jobs.sh` is about 485 lines (guideline 400, the brief set 520); split the reviewer/commit half into a second script before the next addition.
- `award_explanation_looks_test.dart` repeats the menu-look checks of `award_explanation_size_test.dart` to prove the helper's path; drop its menu half if it slows the suite.
- The one-wave review skip in `tools/run-jobs.sh` was proven by the f1/f2 run itself (run.log: "wave review skipped"); the brief lint by dry run and a real stop on a scratch batch (Nov 21).
## M16 process2 leftovers (Nov 21)
- `tools/run-jobs.sh` was split (326 lines, `run-steps.sh` 212, `run-review.sh` 120); the 330/300-line ceilings of the briefs are not met exactly (script-rules said 300 per file); accept, or move the stop/lock/time helpers into a fourth sourced file at the next runner change.
- `tools/selftest.sh`: a hung test's own `sleep` child survives the kill (run each script in its own process group and kill the group); the lock is created check-then-write (use `set -C`/mkdir); the stale-lock test uses pid 999999 (use a pid that has just exited).
- `tools/wait-run.sh`: OVERRUN repeats at once on every later call with no way to acknowledge it (add `--ack` or a longer next window); between the last job end and DONE (the combined check, 5-10 min) it says "running: preflight (no job started yet) for N min", needs a "checking" state; a `resume <job>` line is not tracked as a job start; the `WAIT:` banner line is printed every call.
- Header claims "bash on macOS/Linux" in selftest.sh, mine.sh and wait-run.sh, but they need GNU `timeout`/`date -d`; say "Git Bash on Windows and Linux" or fall back to `gtimeout`.
- Nine scripts print no RESULT line when `cd "$(dirname "$0")/.."` fails; `tools/run-stop.sh` repeats `outside_files` of `run-steps.sh` (kept so it stays standalone); `apply_safe` repeats four churn paths as exclude globs; the mine.sh `dart format`/`dart analyze` failure output has no test.
- Shell self-tests are not tests-first proved by the runner (it proves only `*_test.dart`); the digest says so.
## M16 identity1 wave 1b leftovers (Nov 22)
- `controller_app/test/identity_change_link_test.dart` and `identity_nickname_test.dart` run the TV look on a 1180x820 tablet screen, not the phone's 852x393; the phone never wears the TV look, but if it ever does the join-screen line is untested at that size.
- `PhoneText.takenTonight` keeps its old name after the wording became "was taken"; rename (to `wasTaken`) when phone_text.dart is next touched.
- Owner decision "empty nickname shows Player N" has no test yet: i1b only pins `phoneName` ("Phone AB12") and the codec test carries a `name: ''` row; i1d/i1e (wave 2) must show "Player N" for an empty name and test it.
- No test shows the host ignoring `SetCharacterMessage` or a phone ignoring a stray one (`host_connection.dart`, `client_messages.dart` new cases); wave 2 replaces both with real handling and tests them.
- `connect_panels.dart` is 372 lines (ceiling 380); the next addition splits `_YourCharacter` into its own file.
## M16 process3 leftovers (Nov 22, from docs/briefs/m16/process3/REVIEW.md)
- docs/dev-tools.md never names `RUN_CHECK_MAX_MIN`, `RUN_REVIEW_MAX_MIN`, `CHECK_FAIL_FAST`, `CHECK_DART`/`CHECK_FLUTTER`, `SELFTEST_TIMEOUTS` (done, toolsbatch: the selftest section names it), three new tests, nor wait-run's overrun record, checking text and resume rule; a docs job adds them.
- `review_over`/`REVIEW TIMEOUT` (run-review.sh) have no test; the 20 default of `RUN_CHECK_MAX_MIN` is pinned by no case.
- The no-estimate default is 20 in run-limits.sh and 15 in wait-run.sh; the median logic exists twice: make wait-run.sh source run-limits.sh.
- run-base-test case 4 measures only wall time, not the tree kill; run-base-test takes 29 s (brief said 20); wait-run3-test case 3 takes 4 s.
- p3d-report Decision 2 and p3c/p3d hand-over numbers are stale (computed backstop floors to RUN_EXPECT_DEFAULT_MIN, 20).
- `run_number` silently takes the default for a malformed value; `RUN_LIMIT_UNIT_S` unvalidated when run-base.sh is sourced alone; `run-base.sh` source has no `|| exit 2`; base-check header line is 136 columns; runner is 376 of 380 lines (split before the next addition).
- `--drop` and `--dry-run` print no RESULT line; `fake-flash.sh` defaults FLASH_USAGE_LOG to the real log; `seen_add` in wait-run.sh is not quiet on a read-only state dir; selftest SELFTEST_TIMEOUTS entries with a space after a comma match nothing.
## M16 identity1 wave 2 leftovers (Nov 22, from docs/briefs/m16/identity1/REVIEW.md)
- Owner calls: blank nickname "Player N" (hello name or display; `phoneName` sends "Phone AB12" so the real path never shows it); a dropped player's pick and the reserve minute; the results band now uses the winner's character colour (arena_view_widgets.dart:158, no brief asked); local/away players in `players`; mid-round reconnect hello gating.
- The phone's own host mode (`controller_app/lib/src/storage.dart:55`) lists no `Capability.identity`; add it with `joined_view_test.dart:38` (f1-report Q1).
- `connect_panels.dart:82` and `settings_profile_section.dart:246` draw the colour slot as the player number before pairing ("Player 4" on a teal phone).
- Stale taken-notice docs: `providers/profile.dart:59`, `toy_character.dart:90`, `docs/design/party-night.md:203`; `i1f-report.md:26-27` and `i1b-report.md:30,85-86` name wrong files/claims; no `i1e-report.md` (hand-applied, tests-first never proved for identity_client_test and identity_phone_test).
- `ArenaPainter` and the marble painter take six parameters (roster + characters: one value object); `server_game_frames.dart:160` frame shortcut ignores entry disagreement; the identity-only gate is written three times (`host_players_broadcast.dart`, `host_server.dart:225`); `PlayerCharacter.colourIds` and `ToyCharacter.colourNames` are two unpinned lists; `host_connection.dart` is exactly 380 lines (split before the next addition).
- Weak tests: `host_chip_test.dart:74` (profile and host answer are the same value), `identity_host_test.dart:158` (`viewOnly` lists identity), `identity_nickname_test.dart:68,78,81`.
- Runner: one stop kills the parallel jobs of its wave (i1d/i1f lost work twice); the computed backstop floors at 20 min for a single 15 min job (f1 timed out); a `turns:` line lowers the cap too.
- Process4 review leftovers (tools): brief-check.sh's done.txt/dropped.txt skip and its missing-waves.txt path have no test case; apply-job.sh has no folder-allow or rename case, refuses a no-op apply with exit 1 and runs the dirty-target check in --dry; run-wave.sh parks a result-4 job whose outside files are all churn (apply_safe could take it); run-stop.sh classifies the park stop by matching "jobs that failed" with no test; process3-fix1-test.sh:157 bound equals its own timeout; run-wave-test.sh header says 45 s, brief says 20 s.
- i1g wave 3 leftovers (identity1): i1g1-report.md self-check lines 1-5 and the wrong toyTvProvider claim; crown test in arena_phone_identity_test.dart:125 compares renders only; MatchView shares play_view.dart with PuzzlePlayView (move to match_view.dart); no split-board MatchPainter character test; score_bar_identity_test second test is a default guard; puzzle_screen_test.dart:177 Robo comment; mirror dots use player 2's colour.

## process5 leftovers (Nov 22)
- tools/job-metrics.sh: the last `worker:` line in run.log relabels every row (scope by timestamp); `--help` slices fixed header lines; no case for the terminal_reason branch or the `nousage` append line.
- tools/fake-claude-worker.sh: `--max-turns` fallback duplicates flash.sh's 35; `-h` slices fixed header lines; no cases for the denial answer or the exit-2 input checks.
- p5a/p5b reports: the check PASS and the FAIL-before evidence are suite-level only.

## M16 identity1-fix leftovers (Nov 23, from MILESTONE-VERDICTS.md and docs/briefs/m16/identity1-fix/REVIEW.md)
- Accepted exception (owner, Nov 23): `ToyBadgeFace` stays in `packages/toy_look/lib/src/toy_badge.dart` beside `ToyBadge`: small, used only with `paintToyBadge`; an exception to one public type per file.
- Host (later): `character.dart:144` palette literals in protocol; `host_connection.dart:198` `_handle` 41 lines (file 303 lines); `host_server.dart` 380 lines (at the cap: split the adapter at the next change) and `server_game_host.dart` 357; `identity.dart` two public messages; `playerSource` public mutable callback; two row builders and two hand-copied FrameMessage builders; `_roundRunning` cleared only by endView; `frame_characters_test.dart:60` does not pin the shortcut.
- UI (later): `score_bar_identity_test` second test is a default guard; no mirror-dot colour test; `connect_panels.dart:83` passes a colour slot as `number`; no host-chip character test (and no test pins the `hostCode` key); side colours by player 1/2; `connect_panels`, `settings_screen`, `puzzle_screen` near the 380 aim; `i1g1-report.md:29` wrong toyTvProvider claim.
- Wave B review (should, deferred): `identity_hello_hold_test.dart:23-46` repeats helpers of `identity_fix_test.dart:5-46`: share them. `_Reference` in `arena_phone_identity_test.dart:169` copies the painter's drawing. Open (identity1-clean): `tilt_view.dart:42` still fills the tilt dot with `padPlayerColour` (player and character loose), not `PadFill`.
- Accepted (Nov 23): the re-pairing hold (fq6) is not gated on the `identity` capability; an older phone sends no hello character, so nothing is held for it.

## M16 speed1 leftovers (Nov 23, from docs/briefs/m16/speed1/REVIEW.md)
- tools/churn.sh `churn_revert` reverts every dirty churn-matching file, including edits made before the job (gone from the PNGs and 3 tv_test_app generated files; no real work lost): record the dirty paths at job start and revert only the job's own. Design change.
- Cases that pass without a cache (toolsbatch split check-cache-test.sh; the cases now live elsewhere): still open, none asserts `cached` = ALL before its edit or flag change (they start from `prime` or a plain `run`, whose result nothing asserts). 5a "a failing metrics suite prints FAIL and exits 1" and 6b "CHECK_CACHE=0 runs all ten suites and prints no CACHED line" are in tools/tests/check-cache-fail-test.sh; 7a "a changed pubspec.lock reruns all ten suites" and 7b "a changed tools/check.sh reruns all ten suites" in tools/tests/check-cache-keys-test.sh; 8a "a corrupt cache file is ignored and all ten suites run" in tools/tests/check-cache-par-test.sh.
- tools/tests/check-par-test.sh:146-155 (bad -j counts) and tools/tests/affected-test.sh:90, 91, 118 pass on the old code: assert the "job count must be a whole number" text, and the exit code of each `expect ""`.
- tools/check-par.sh: the status file is written only on the subshell's normal path (a killed subshell would make `reap_finished` poll forever): write it from an EXIT trap; `sleep 0.2` as a named POLL_S.
- tools/check-cache.sh: the temp file name is fixed (`mktemp` in the same folder); the key hashes no toolchain version (a pass from an older SDK is reused: add `flutter --version`, or accept the limit); one cache lookup costs about 1.5 s (`tools/affected.sh --deps` per suite): one call that prints every suite's folders would cut a fully cached run by about 15 s. Done (toolsbatch): `affected.sh --deps-all` is that one call.
- Default `-j 4` is spelled in run-steps.sh (`RUN_CHECK_JOBS`) and in check.sh: one named default.
- tools/brief-check.sh (298 lines), tools/check.sh (250), tools/run-steps.sh (249) are at their caps: split before the next change. brief-check-testonly.sh never WARNs for a folder in allow:, and is skipped silently when missing.
- tools/job-metrics-test.sh: no case shows a numeric `wall=` from `--append`; job-metrics.sh `read_log` is 49 lines.
- tools/affected.sh: only `path:` values starting with `.` count; the real-repo test copies the suite list.
- sp3-report.md and sp6-report.md lack the part A self-check; sp1-report.md serial stub times disagree (12 s / 8 s).
- Over 120 columns: tools/tests/check-par-test.sh:46,122; job-metrics-test.sh:126-128; affected-test.sh:134; check-cache-test.sh:24,32,43 (the other check-cache-*-test.sh files and check-cache-lib.sh: none); run-affected-test.sh:66,126,135; tools/run-scope.sh:18.
- The affected-only combined check (sp4) has run only in stubs; its first real wave is the next batch (watch the `combined check: skips ...` log line).

### M16 bugs2 leftovers (Nov 23)
- `controller_app` join row (`connect_panels.dart` `_YourCharacter`) overflows at 320 px width (74 px before B-035, 82 after) and `connect_screen.dart:348` by 39 px: needs an owner layout decision (let Change wrap below a width).
  - **Decided (owner, Nov 24): folded into M16 item 9.** The phone app is landscape-only on phones (`main.dart:21`, Info.plist, `sensorLandscape`), so 320x640 is reached only in a narrow iPad window (Slide Over, Stage Manager) or Android multi-window/large-screen overrides; a release build clips the row, hiding Connect. Item 9 scope: address row into its own file (`connect_screen.dart` is 378/380) with Connect wrapping under the field when narrow; the app-bar title ellipsises; connect-screen tests at 568x320 and 640x360 landscape, 320x640 and 375x667 portrait (named iPad windows) and 1.3x text at 568x320; check Flutter's Android targetSdk (API 36 large-screen orientation override). The phone app does not clamp system text scale and no test runs at large text.
- `connect_panels.dart` is 374 lines (cap 380): split `_YourCharacter` out at the next touch.
- `live_stats_unmarked_test.dart` `waitFor` timeout is 30 s now (bounds a failure only; guidelines prefer no longer timeouts: drop to 5 s if the order-based wait proves enough).
- New tests build their own TV-look pump; consider `all_looks.dart` if controller_app can import it.
- The affected-only check's first real run skipped protocol connection metrics kit look arena puzzle tools and ran phone + host: correct for these changes. Under `check.sh -j 4` arena (map_new_test did not complete) and tools (run-wire2-test STOP-file case) failed once under load and passed serially: more load flakes. fix1: see the "fix1 under-load follow-up" item at the end of this file.

## cost1 step d: drivers don't wait (option for later, owner Nov 23)
Not built. bugs2 wave A with the 1-hour cache showed no large Sonnet cache writes on resumes (3 resumes over 5 min wrote 0.00M; $1.34 Sonnet for the wave), so the trigger the owner set was not met. The option, if waits grow past an hour or driver contexts stay over 100K:
- A Sonnet driver writes briefs, starts the runner, writes DRIVER-NOTES.md with a complete "Next action" block (docs/driver-kit.md section 8), and hands back.
- The main session waits in the background (`run_in_background` on `tools/wait-run.sh` in a loop, or an until-loop on run.log); no Sonnet runs while the wave works. On DONE no Sonnet is needed until the wrap; on STOPPED a fresh, small Sonnet repair agent reads only DRIVER-NOTES, STOP.md and the evidence.
- To check first: whether a runner started by a subagent survives the subagent's exit (if not, the main session starts it); a main-session wait over an hour rewrites its context once, so compact at milestone boundaries; Haiku prompts stay under 100K (36 Haiku calls on Nov 23 passed it, 5x price).
- If built: revisit the 1-hour subagent cache (claude-only-model.md "Prompt cache lifetime"), since short-lived subagents would then pay 2x writes for nothing.

- (bugs3 wrap320, Nov 23) controller_app/lib/src/ui/connect_screen.dart:348 the manual address row overflows at 320x640: 39 px menu, 109 px TV; the app bar at :102 overflows 45 px in the TV look. Not the join line; needs its own layout decision (wrap the Connect button under the field).

- (bugs3 wave 2, Nov 23) packages/party_host/lib/src/ui/game_screen.dart is 379 lines (lib limit 400) and `_stageBody` is 42 lines; arena_results.dart 339 lines. Split before the next feature there. B-041's tablet fit is measured only with the boat puzzle; a puzzle with smaller pieces may lose the mirror earlier (the fallback shows the whole match, so nothing hides).

- (bugs4 B-040, Nov 24) packages/protocol/test/coverage_all_test.dart is generated ("do not edit") but nc1 added a skip line by hand: regenerate with `dart run tools/coverage_imports.dart`. packages/connection/lib/src/host_server.dart is at its 380-line limit: move the capability table to its own file at the next added row. No test that a phone sending `night_end` is closed with protocolError (host_connection.dart); the reveal's Back path is not tested for exactly one night_end; the award line at 568x320 with a long winners list is not tested. tools/mine.sh reverts files a job did not change (tv_test_app plugin files, PNGs): proposal, revert only what the job changed.

- (version1, Nov 24) tools/tests/*-test.sh (e.g. tag-to-version-test.sh) are not run by check.sh or mine.sh: wire them in. agent-cost-test checks print 2 decimals, so a cache-read multiplier change is barely visible: add a direct assertion. tools/churn.sh churn_revert reverts generated paths that were already dirty before the run (three tv_test_app/windows files): skip paths dirty at start.

- (wave1-789, Nov 24) controller_app/lib/src/ui/controller_top_bar.dart:89 the pad top bar Row overflows 12 px at 568x320 in the TV look (found by connect_narrow_test, which names that one case). Do not shrink the 48 dp buttons (a FittedBox fix hung the phone suite); give BarModes/BarConnection a narrow form in item 9b. Also: ArenaHud (7 params), ArenaBoard (8) and GameScreenShell (6) pass the 5-parameter limit: one value object for round/rounds, one for the shell's pop callbacks. arena_map_names.dart hard-codes the bundled map names (guarded by a drift test): read the name from the loaded map when a wire change allows. volume_semantics_test cannot fail on old code (default Slider formatter). n9d3-report says no view holds the ArenaMap, but arena_field.dart:64 does. Add a decisions.md entry for the Bumper clock hurry rule. game_screen.dart 363 lines.
- Home contract: HomeText constants carry only a class doc (wave2-789 review)
- (wave2-789, Nov 25) Home/marks: coach_marks.dart re-reads the anchor on layout, but a host that moves an anchor without rebuilding the overlay is not followed (no such case on Home); launch_home_test.dart:184 test name says "once" but checks only that Home is gone; controls.dart `only` / `layout` / `otherLayout` lack dartdoc; haptics_test.dart:87 test name still says "TV events"; n9b1 touch_targets_test: Settings is measured over Connect, the portrait pad asserts nothing, main() is about 51 lines; coach_marks_test `pumpMarks` has six parameters and coach_marks.dart is 352 lines; no PuzzlePlayView test for the round label's both-set rule (n9sr).
- (wave2-789 close-out, Nov 25) touch_targets_test.dart:101 `find.byType(Scrollable).first` may pick Connect's widgets (scope to the Settings route); the ask-once consent guard is in three copies (launch_consent.dart, controller_screen.dart, connect_screen.dart); phone_home_screen.dart:63 the search timer runs when a host is found (start it only while searching); round_label_test.dart `differs()` field `top` is never read; coach_marks.dart 357 and settings_screen.dart 373 lines (split when next touched); CoachStep constructor dartdoc says what not why; board_hud `_labelledName` and text_paint `_layout` duplicate a TextPainter; worker report wording (n8a:29, n9b1:25/:27, n8b2:13, n9sr:62/:77, n8c:16/:21) left as history.

### M16 close (Nov 25)
- Test matrix gaps (A6, from the milestone-end review; REVIEW-VERDICTS.md): Home fit at Night/iPad/large text at 568x320; failed connect from Get ready/results/leaving (Home push unspecified); bar ping rule at 280 dp; Connect title and StatusChip ellipsis at 320 with large text; Show tips row at 320 large text; Arena HUD round/map at large text and iPad; pause otherLayout and night-awards phone host in TV look and 320x640/568x320.
- phone_home_screen.dart: `_searchWaited` never reset (Search again gives no feedback); `askLaunchConsent(...)` unawaited without error handler; `ref.watch(clientStateProvider)` should `.select` status; `_anchorsReady` computed once. home_view.dart:66 duplicates coachMinTouchTargetDp.
- Constructor dartdoc missing: ManualEntry, ShowTipsRow, GameScreenShell. 'Round N of M' built in puzzle_game and test_game (one helper when a third needs it).
- park_keeps folder entries in `allow:` match exactly. arena_map_names table stays (no wire change; drift test guards it). phone_home_screen search timer: one timer, cancelled in dispose, no issue shown.
- Owner question open: pad top bar 12 px overflow at 568x320 TV look (c4-report.md options A/B/C); test exception stays.

## m165 (Nov 25), from the a2 review (B-043, pad hidden under the result card)
- controller_screen.dart: a press held on the pad when the result card arrives stays held under Offstage (rule B4); add a test (down, card, up) and release if it does not clear. 365 lines: move `_body`'s Stack children into a widget of their own file before the next change to this screen.
- result_card_pad_test.dart: compare the waiting text with `PhoneText.waitingForNext`; `finishRound` returns an unused value; the finished-round fixture is copied from result_card_fit_test.dart (move to test/support/). Combinations (pause menu, host away, dropped link, hosting) of the hidden pad are untested.
- controller_screen.dart: a joined phone's tilt (gyro.dart:141 _followPad, padOnScreenProvider always true off a host) keeps sending to the TV while the result card hides the pad (m165 wave review); result_card_pad_test.dart:133-142 loop passes with no standing rows (add findsOneWidget).
- party_host providers.dart is 378 of 380 lines (m165 c0b): move the HostPad typedef out before the next change. puzzle_game camera.dart hudPlace has 8 parameters (guideline 5): bundle placement inputs.
- m165 c3: iconOnlyChipBelowDp (170 dp) ignores the ping form ("Android TV · 9 ms", needs more); no test with the ping beside the chip at a room in that band. 568x320 TV chip/pad stay skipped (room 35.9 dp: needs a row or badge job). mirror_strip_proof_test: table test has no expect, raceText copies the HUD text, path literal.
- m16 tail: bar_start_test.dart lacks cases for "Show on this device", the hosting bar branch, Start over the pause menu, a dropped link and "Get ready"; mirror_corner_proof_test.dart prints its table with stdout (as mirror_strip_proof_test does); the right-hand geometry and the puzzles path are repeated in three proof tests (move to test/support); host_frame_wiring_test.dart pins the bar Start rect (644, 6, 740, 50) copied from a run: derive it; _StartButton relies on SmallButton's 96x44 default; controller_screen.dart is 367 of 380 lines: split before the next change.
- m17prep (from the run review, Nov 26): night_cards_fit_test.dart and night_result_fit_test.dart copy one measurer (already differing in rounding), results writer and overflow stub; `_measure` is 80 and 74 lines (6 parameters in the first), the second file is 331 lines; hard-coded results path `docs/briefs/m17/m17prep/p0a-fit.json`, bare 1000 and 100, unchecked `as Map` on the results file, empty paragraphs counted in the 20 px floor. Floor, free band and corner width are recorded, not asserted (p0a-report). Share the measurer in test/support (guideline 2 limits testing.dart to fakes), then assert the floor when the layout fix is scheduled.
- m17prep: load_eight_phones_test.dart uses real time (measuring exemption, say so in its doc), `runLoad` is 67 lines, `second.sent == first.sent` cannot fail, all 8 phones share Random(17). tools/load8.sh prints only the load line, not the "night frame" line. snapshot_eight_players_test.dart:80 is over 120 columns.
- m17prep home: discovery.dart `_update` first-host log can use the previous search's startedAt until start() sets the new one (line 129 after the await); no test feeds two resolved hosts to prove the log fires once. discovery_first_host_test.dart name is garbled and has no truncation case. home_view_test searching-chip test runs at the default size and menu look only (the 48 dp matrix covers every look and size for HomeFind.searching). The Home wait also restarts on the first discovery start and any hosting or Connect restart (builds on startedAt); decide at the device check whether that is right.
- m17prep ci: ci.yml:35 timeout-minutes 45 and the comment at the Coverage step could carry a dated-free reason; the Coverage step now also gates metrics, game_kit, toy_look and puzzle_game, which no CI step ran before; HANDOFF's manual 92.8% coverage check is not automated.

## night1b (Nov 26)
- night_save.dart: log a corrupt save and a failed write through LogSink; add a `version` field; split the reader (file is 187 lines); thin round-trip test (lastRoundPoints, isEndedEarly, maps, seen); one broken map per reader branch.
- night_harness.dart: delete unused `nightContainer()` (savingNightContainer in fake_prefs.dart does the job).
- join screen: `_JoinBody` has 9 parameters (group the roster fields); rename `full` to `isFull` and drop HostText.notJoined's unused default; join_screen_full_test.dart should use all_looks.dart and fix the phoneInfo labels; drop job ids from comments.
- night_state.dart: SavedNight typedef makes night_state.dart and night_save.dart import each other.
- Tests: night_round_cap_test merge lines 13/17; night_scoring_test add an awarded-player champion case.

## night1c (Nov 26)
- night_settings.dart:36: the const constructor accepts difficultyMin above difficultyMax (tryFromJson and copyWith guard it): make it unreachable (private ctor plus validating factory).
- night_settings.dart and night_save.dart: a broken saved value is dropped silently; log it through LogSink in both.
- night_flow_controller_test.dart:154: the how-to bounds test repeats the pacing constants; keep only the behavioural lines.
- night1c review: night_settings_test.dart:109,121,131 pumpEventQueue waits on queue timing, not the write (await prefs reload instead); new tests of f3 sit in puzzle_pick_test.dart:128 and night_controls_test.dart:263 (move to a new file); night_flow_controller.dart declares five public types and night_settings.dart three more (one public type per file; split with the roster handling, file is 326 lines); the three-line controller call in puzzle_pick.dart:227 repeats game_screen.dart:269 (one helper); puzzle_screen.dart (379) and game_screen.dart (366) sit near the 380 limit: split before the next change.
- night1c f4 review: `nightBumperRoundReady` is still `const true` and gates night_start_screen.dart:55,132 and night_scoreboard_screen.dart:147 (remove with the flag when touched); the no-controller branch at night_flow_provider.dart:24 is in-session only: night_save.dart:28-35 load() drops a finished night, so an ended night is never offered for resume (verify Nov 26, code reading; not an owner question); pause, host away, dropped link and leaving during the last round's ceremony window are untested pairs.
- night1c skip/reroll: replaceRound is an empty stub (night_scoreboard_screen.dart:97-98), so a skipped or rerolled game keeps running and records its points at its end. No UI calls skip()/reroll() today (tests only). Fix with the job that adds the host skip/reroll buttons (n1g's own screen per the dartdoc at :94-96, or B8 d2g): close the old game first, and test that the skipped game's points never reach the scoreboard and the round counter is unchanged.

## phone1b merge notes (Nov 26)
- M17b build stop acceptance: old-app phones and the host phone's own player (hosting.dart:92-97 strips Capability.choices) get no countdown on the phone: the fallback sets labels and status only (choice_fallback.dart:124-130, 164-172; endsInMs goes to capable phones only, choice_round.dart:276) and no lock indication at timer end (choice_fallback.dart:174-184). The TV map must show the countdown, or the fallback status must. Confirm the host's own player is in snapshot.controllers (choice_fallback.dart:197-200). M17b item: shop screen for the host phone's player.
- Before the public build: "Try the shop" shows for every player (games_screen_widgets.dart:101-103, games_screen.dart:68) and Games cards shrank 340/186 -> 294/140 (games_screen_widgets.dart:14,21) to fit it. Remove or gate the button and restore the card size (owner question pending).
- ChoiceRound pause is not wired to the night yet: NightFlowController.addPausable (night_flow_controller.dart:24 seam) must register the active ChoiceRound; until then the phone "Paused" state never shows in a real night.

## pausewire notes (Nov 26)
- choice_round_pausable_test.dart: the "closing removes the pausable" test passes without detach (a closed round ignores pause); use a recording NightPausable-style check. "Picks stay" is not asserted after pause/resume (only lockedIds). `_Setup` has 6 parameters and bare magic numbers (lines 37, 66-82).
- ChoiceRoundPausable is unexported and no night path creates a ChoiceRound yet: M17b build stop must construct it next to the round (and cover host away / "Get ready" cases).
- Night pause (NightFlowController.pause) does not stop puzzle rounds; the B10 present fuse keeps running. M17b must register the puzzle round as a NightPausable.

## night2a notes (Nov 27)
- Director not wired: nightNextVariantProvider is still null. B8 must (a) convert the map tier (String on ArenaMap) to Level where tierOfMap is built, (b) apply the pick's map and tier at game start (the n1i hook opens a game by NightVariant only, and cannot start an Arena race), (c) keep the played list for the director (not saved with the night, so a restart forgets it), (d) decide whether a close table at the top tier needs its own DirectorReason (today it says steady).
- Shares lopsidedShare 0.5 and closeShare 0.2 are constructor defaults (first guesses); move to settings with a range when the night bots tune them. isKind = easy tier is a stand-in (no co-op or catch-up variant yet); isKind and NightSettings.isKids sound alike.
- night_director.dart holds DirectorReason, DirectorPick and NightDirector (three public types); variant.dart hard-codes the plan 1.6 map ids; the no-repeat rule is written in both the director and ShufflePicker; test "eases one tier" (night_director_test.dart:77) asserts the kind pick.
- puzzle_screen.dart is at 380 lines (k1 trimmed a dartdoc): split before the next job touches it. isKids is equality with the preset, so an edited Kids night is no longer capped at A little. The Kids cat pace (NightSettings.cat = calm) has no reader either.
- Reports d2a/d2d/k1 lack the review-rules part A self-check lines and d2a a Summary; k1's new tests were not proved failing on the base by the runner (no tests-first line).
- Map ratings (d2b) are by hand from obstacle counts (no single cut-off gives them): owner confirms; Bumper pool of 4 maps excludes playroom although playroom.json has a bumper section (plan 1.6).

## night2b notes (Nov 27)
- variant_text.dart keeps a copy of the map names (test_game's arenaMapNames is not exported): export it with the next test_game job and add a drift test; choices_vote_test.dart `_pumpRound` is 41 lines.
- Vote is built (vote_round.dart, phone pin test) but not wired into a night: when it runs, Rotating chooser rules, Playlist order UI and Arena Race in a night are owner questions (night2b REPORT).
- JoinScreen's player card overflows by 9 px at 960x540 with two joined phones (toy_card.dart:129; d2x-report.md Questions 1; its tests run at 1920x1080): pin it and fix in a join-screen job. A night's Bumper pick overwrites the host's saved Arena map and mode (night_pick_open.dart:21-23). `nightNextVariantProvider` now holds a NightPick: rename when touched. A pick is recorded when the how-to card shows, so a start refused by a dialog still counts it as played. `withDifficulty` with both ends applies max first, then min.
- night2b review leftovers: `lastRound` of NightRoundHooks.startRound is never read; night_start_screen.dart is 313 lines (move the columns out when next touched); a pool of non-offered games from an old save is not cleaned on load; setup refused-toggle test passes when a tap misses; chip text uses the body size, not the button's, on a TV; a night restored mid-round re-picks that round (the current pick is not saved).
- night2b wave 4: night_setup_widgets.dart:28 fallback `?? roundChipHeightPx` is a wrong unit (branch never runs); night_setup_screen_test.dart copies the provider's playable pool and still has the `width / 960` scale literal at :101 and `?? 1` at :150; `_length = NightLength.three` in night_start_screen.dart is a placeholder until initState.

## night2c notes (Nov 27, wave 1 review)
- tools/agent_cost.py main() is about 113 lines; move the per-owner and driver accumulation into a helper; name the 60 (seconds per minute) and the three `sub` cases ("head", True, False).
- tools/tests/agent-cost-test.sh `agents-off-unchanged` should compare the whole no-flag output with a stored text.
- night_vote.dart holds five public types: move ServerVoteHandle to its own file; night_vote_test.dart `setup()` is about 60 lines (move to support/).
- docs/driver-kit.md section 12: say "longest wait (min)" to match the tool's output.
- night2c run review (Nov 27): shop_demo_screen.dart:83 `cardsFor` reads the live controller list per call (evaluate `_listsChoices` once at round setup); night_settings_test.dart:139-142 no-picker case cannot tell a dropped save from a kept one; test/support/all_looks.dart `pumpHostLook` does not forward `hostPicks` (director-default test runs on one look); no test for End-night with an open vote; old-phone rule (no Capability.choices) is written in night_start_screen.dart, shop_demo_screen.dart and choice_fallback.dart:199: one helper; mine.sh header lacks the `FAILED untracked folder` line; pickerVoteHelp hard-codes "5 seconds"; five job reports lack the part A self-check lines; night_start_screen.dart (323) and agent_cost.py (356) over 300 lines.
- c2 (no code): the host phone's own player gets no choice round at a build stop (shop_demo_screen.dart:76-79 keeps only players with !p.local && !p.simulated); the host device has no choices UI path.

## night2d notes
- choice_round grace test made race-free (both phones away -> both default); 74d79796.
- The old-phone rule (a phone that cannot show a card gets the button fallback) lives in `cardsFor`; `choice_fallback.dart` could share one helper with it later. Owner Nov 27: leave it where it is.

## board3a (Nov 27, board line)
- tools/mine.sh:161 lists an untracked folder as one entry, so new untracked dirs (city/) are skipped with a green "0 file(s)": use `git status --porcelain -uall` and fail on 0 files. Shared tool, NOT fixed on board-line; main to fix. City files were checked by explicit path.
- Roadworks block effect is not modelled: `RoadworksBlock` (board.dart:134) is a type only, `canDriveOnto` ignores it, and the plan does not say whether a block hits the placer's rivals' roads or any road (each player has their own road). Owner question for the roadworks job (k5a).
- rules_test.dart holds g3b-era tests added to an existing file (279 lines, under the 500 limit); new roadworks tests are in roadworks_offer_test.dart. Not moved (churn).
- Tests that restate lib values (`saveBonus`/`buildCap` greaterThan 0, `roadLength` fixture) are weak; replace when the build stop reads them (M17b).
- Fail-first for the g3b tests showed compile errors only (new functions), not behaviour.

## board3b (Nov 27, board line, tools/sim)
- sim_report.dart was split on Nov 27 (board3f): sim_report.dart 172 lines, sim_cell.dart, sim_stats.dart (211); the CSV header/row/format still live in sim_report.dart. night_sim.dart (379) could move NightConfig/NightResult out and shorten simulateNight (49 lines).
- Missing tests: kids cell must equal a kidsRules cell (sim_report_test.dart:181), run_sim.dart argument errors and nights < 1, a zero-tile night; sim_report_test main() is long.
- The night_games CSV column repeats games; kept because the brief names it. runSimCell takes a SimCell value object, not seven named parameters (accepted).
- Comment lines over 120 columns in sim_report.dart (77, 189, 218, 311) and sim_report_test.dart (1, 26); five public constants in sim_report.dart could be private; blockGap lacks a unit in its name (blockGapTiles).
- tools suite: run-stops, run-wave and run-wire2 selftests fail inside the runner's job tree and combined check (3 times, same cases) while run-wave-test passes alone: load or environment, not our change. Verify on the main line. fix1: see the "fix1 under-load follow-up" item at the end of this file (the `run_jobs` 30 s cap is one cause; it stays open).

## board3m (Nov 27)
- The 15-field CityRules(...) copy is written in rules.dart forPlayers, rules_test.dart, roadworks_offer_test.dart and tools/sim/sim_rules.dart; a copyWith (needs owner OK for a new method) or one test helper would cut it to one place.
- board3m: night_adapter.dart holds two public types as one adapter pair; (sim_report.dart split done, board3f); docs/dev-tools.md lacks a tools/board-gate.sh row; the stat key "place" is a bare string in night_adapter.dart.
- points chain in NightChampionDecider is a doc-only guard (board3m wave 4).

## board3f (Nov 27, board line, tools/sim)
- sim_final_test.dart: check (a) compares the final row to its matrix row but only adult 4 and 6 players assert road_length 6 and tile_cost; main() is 66 lines (one function per check); public check and csvFields lack dartdoc. Plain-script style is the sim convention (run with `dart run`, exit code 0/1); mine.sh does not run it, so its "No tests ran" is not a failure of the test.
- sim_report.dart: the kidsPreset is passed only on the matrix branch of runSimCell and the gate column reads targetedGate, not gateOn (latent: no kids rules cell exists); finalRulesCells repeats the cell constructor of simMatrixCells; games: nightGames and city.nightGames are two sources of 5. Doc lines over 120 columns at 1, 2, 72, 112, 152 (also sim_cell.dart:16).
- sim_stats.dart: CellTally's public fields and stats() have no dartdoc.
- race1a (Nov 27): `maxPerSideFor` Hard cap computes 5 but the setting stops at 4, nothing pins 5; `MatchFormat.of` labels equal splits above 4 (5v5) "uneven" (not reachable); host_text.dart sits at exactly 380 lines, split it at the next edit (join texts); join_screen.dart `build` repeats the `_cap` expression; two sources of the default 2 (const in join_screen.dart and settings default); docs/architecture.md:177 says "at most two a side"; some race1a worker reports lack the Summary block or the review-rules self-check.

## race1b notes (B10, Nov 27)
- present.dart: bare 0.5 lerp cutoffs, constructor and fromJson dartdoc, `as int` casts; present_painter.dart `_fuse` has 6 params, `_pxPerUnit` copy of text_paint's; present_rules_test.dart:4 line over 120; present_snapshot_test.dart imports nightFrame from another test file; present_snapshot_test.dart:98 size check has no lower bound.
- No pause or host-away test for the present (rule A3): the present counts on the round's own clock, and the night pause stops the round update, but no test pins it.
- puzzle_painter.dart is 373 lines and match.dart 328: near the size gate.
- present_wiring_test.dart:91 no-present case compares plain with plain (still proves a deterministic render).
- Stale file names (present_paint) in r3d-report.md.

## seatfit notes (Nov 27)
- _NotJoined (join_screen_widgets.dart:35-51) has no maxLines: with many phones waiting it wraps and the side cards scale to about 0.89 (seatfit test pins 0.84). Consider maxLines 2 with ellipsis.

## race1c notes (Nov 27)
- puzzle_screen.dart `_present.dispose()` has no test; golden_slot.dart:68 line over 120; `GoldenInputs` constructor dartdoc; golden_slot_test `game.player(id)!`; fuse_skill_test `_breaksSnapRule` doc; confetti piece fixed 14 px (check on device); code comments with job tags in golden_slot.dart and present_pop_widgets.dart; match.dart 339 and game.dart 325 lines (over the 300 guide).
- Open for owner: should the confetti freeze on the pause menu like the golden wait does (one pause rule); golden +2 points have no visual cue (no glow drawn yet).

## glow1 notes (Nov 28)
- present_pop_widgets.dart `paused` should read `isPaused` (coding-guidelines:50), also puzzle_screen.dart call and the test; a pause before the burst's first frame (value 0) loses the burst; the "not replayed" check (test :156-158) pumps 1500 ms before asserting; `addTearDown(paused.dispose)`; pausableStage repeats stage.
- slot_paint.dart golden glow constants share one block comment (one doc line each); snapshot.dart lerpTo dartdoc lacks `golden`; golden_glow_paint_test paints Sunny only (add a Night case); puzzle_screen.dart is at 380 lines and puzzle_painter.dart at 378: split before the next edit.
- Commit 901486e6 subject reads "Subject: `fix(glow1): ...`" (left, no history rewrite).
- glow1 f1 (wave 3 review): golden_match_painter_test shouldRepaint test cannot fail as written (rewrite to check what it names); pin the painter pixel checks to target 0's slot rectangle.

## city art (map2a, Nov 28)
Deferred from docs/briefs/m17/map2a/REVIEW.md and wave3/4 reviews: layout mm floor and px-per-mm (decide when the map is wired to a screen); shared tile drawing for both painters; shared test helpers (_boardFor, _CountingCanvas) in test/support; m2b-report review-rules lines and the CityTokenArt name (free functions kept); late-joiner scene test should also pin tile 1; painter-test helper boolean names; layout dead branch; cache at logical pixels (use devicePixelRatio before a phone host wires it); public surface trim; TextPainter reuse per badge. Open for the owner: built tiles now use the star colour (device look check).

- map2b: CityMapView._withoutChips copies CitySnapshot field by field; a CitySnapshot.copyWith (city_scene.dart, map2a) would stop a new field being dropped silently.

- map2b (Nov 28): test helper city_art_support.dart untilBuilt: no test for its timeout branch (pass the timeout in), print seconds not a Duration, assert players 2-8 in boardFor, 5 s real-time bound (guidelines section 9); city_painter_test/city_scene_test/city_overlay_painter_test still carry their own _untilBuilt and _boardFor copies; the hook rebuild test counts debugOnRebuildDirtyWidget callbacks (3 where 2 was expected on the old hook, unexplained); new tests sit in existing files (G9). Chip threshold const is 20 (brief said 14; tile at 360x640 with 8 players is 17.4); CityMapView and CityFrameHook are mounted nowhere (owner 6B).

- tune4a (Nov 28), tools/sim/run_sim_v3.dart and its test: parse options in a testable function (and share one parser with run_sim.dart), test the rule-change exit path and the table column count, widen the rules digest to night_sim.dart and sim_stats.dart or reword its doc, name the digest constants (64, 16), 5-tile check should assert the tile count, try/finally for the temp dir, rename wellFormed/rwOn/rwOff to question form, build "5-game night" and "(3 Bolts)" in the table text from constants. tools/mine.sh runs `dart test` on plain main() files: use bash tools/tests/sim-test.sh for tools/sim.

- tooling1 (Nov 28): systest_support.dart _waitForSocket waits real time (Future.delayed 40 ms, 10 ms slices with a Stopwatch when a condition is known) for webSocket systests; guideline allows real sockets only in connection tests. Owner: replace with a ready signal from `connection` before a milestone; "Fixed, unverified": the slowdown cause was never measured, suite reads 10 s at whole-second resolution.
- tooling1 (Nov 28): tools/verify-batch.sh musts negation: a curly apostrophe (don’t fixed) still closes a must; bare cant/dont/wasnt/arent/doesnt/hasnt have no test line; the new musts cases sit in the existing verify-batch-test.sh, not a new file; f1-report/f2-report lack the part A self-check.

- citynight1 (Nov 28): city_night_test.dart "absent player" test moves an unknown id (g3y adds the real absent test; rename); no test where the distance tie-break decides (p3 one tile further, fewer Bolts); the expected start order repeats city_night.dart _allStarts (expose it from rules.dart); night_setup_screen.dart _rows is 51 lines (move the picker row into _pickerRow).

- citynight1 (Nov 28): city_night.dart is 356 lines with the JSON codec (_tokenJson to _stringList) in it: move it to city_night_json.dart when stop3a next edits the file; city_night_test.dart holds g3y tests (148 lines): split by topic; CityNightSave swallows a FormatException without LogSink (same boundary as NightSave); a restored gate may stand on the Plaza tile (board.dart placeGate accepts it).

- citynight1 run review (Nov 28): tools: the runner proves tests-first for one new test file per job, not every changed test file (f1, g3x, k5b ran no base-commit check); night_setup_screen.dart _nightTypeRow is a widget-returning helper (extract NightTypeRow); city_night.dart finalRanking distanceTiles is tiles travelled but champions uses tiles left (rename or document); duplicated helpers _allStarts/assignStarts, _gateKindNamed/_enumNamed, CityNightSave._decode/NightSettingsStore._decode; decider default is the stub in load/tryFromJson (make required once wired); the earlier isKids-equality line is stale (City Rush is ignored while on).

- citynight1 (Nov 28): city_night_test.dart names for the startPlayers tests say "never prices below its owners" and "at most 8 players" but the guard checks startPlayers against the owners; fix report wording and add a part A self-check to the f-reports.

- cityhost1 (Nov 28): rename cityChipMinTileSize to cityChipMinTileDp (uses in city_map_view.dart, city_map_view_test.dart, city_map_view_scale_test.dart) when the map is next edited; give CityStaticCache a LogSink in CityMapView (design call: constructor parameter); city_static_cache_ratio_test.dart: call cache.request for the new-ratio case and read a pixel of the 2x image; after a refused toImage the failed size is retried on every paint (keep it until the size or ratio changes); the three copies of the image-wait helper and the snapshot helpers in the city art tests belong in city_art_support.dart; `_tablet` means 960x540 in one test file and 960x600 in another.
- stop3a wave 1 (minor): gateTargets/gateOffered have no caller in lib until gate3a wires them; the Plaza index is written three ways (board.dart, rules.dart, city_night.dart), add one named helper; city_night_restore_test uses `restored!` (use `?.`); stop_cards_test has two tautological tests and no tilesLeft 0 case; StopReveal belongs in its own file once the reveal is wired.
- stop3a wave 2 (minor): city_stop_view.dart:156 use tileBuildCost not tileCost*builds; unawaited saves in city_night_provider.dart have no LogSink error handling (same as NightSettingsNotifier); tryFromJson doc omits the built-count check; tests missing for the gamesPlayed guard and dropIfUnplayed; party_night.start saves the party night before CityNight.start can throw; stop_view_test `_buildCount` doc wording.
- stop3a wave 4 (minor): StopController.secondsLeft should derive the pause from round.isPaused, and cancel() before start() should be terminal; stop_controller_test: name 12000/1000, use pumpEventQueue, grace/close/all-absent tests were never shown to fail on old behaviour; stop_view_test: precondition should assert the last row's top is beyond the viewport bottom, rename the 12 dp case to say font size.
- stop3a end (minor): stopHook type still takes (round, lastRound) and the provider ignores lastRound: change the type to (int round) in night_flow_controller.dart when next edited; city_stop_mount_test: no test ends the night during the reveal hold, the save assertion cannot fail (count commits through a fake), the footer test runs at one look (use all_looks.dart); CityStopNotifier.run is 41 lines; _settle uses delayed(zero); OldPhoneChoices starts before round.start (check on an old phone).
- stop3b wave 1 (minor): puzzle_screen.dart comments reflowed to stay at the 380-line gate, split the file next time it is edited; choice_round_local_test uses real 600 ms delays (use fake time); t1a tests were added to existing test files so the runner tests-first proof did not cover them

## stop3b wave 2 minors (Nov 28)
- city_night.dart:152 doc: teamWinners ArgumentError does not apply under teamDraw; city_night.dart is 378 lines, split before the next City Rush change.
- stop_controller.dart:42 and stop_cards.dart stopRoadworksId docs say listsChoices decides offers in present tense; reword once rw1 wires it.
- local_shop_panel_test.dart _pump has 7 parameters; stop_controller_test.dart:352 noRound has unused parameters.

## stop3b wave 3-4 minors (Nov 28)
- Co-op (one board) results screens: arena_results.dart:253 crowns every player on a solved board, _winnerOf (:160) gives no headline, game_screen.dart:252 logs "draw"; needs an owner look.
- city_night.dart is 394 lines: move the build/crew/Roadworks tile methods to a part or extension file before the next addition.
- Tests to add: Thumby side column empty when extraW >= 120 (stop_view_test.dart:179), PuzzleScreen pop calls detach (puzzle_night_pause_test.dart:130), local shop grey with a pickedId, name the banner no-banner test a guard; match.dart:323 name `isWinner`.

- stop3bfix t1 (Nov 28): stop_view_thumby_test.dart has an unreachable strip arm, checks seat p0 only, and its inFrame ignores the frame origin; its helpers copy stop_view_test.dart's (share them). Owner question: reserve the side space in CityStopView even with no local panel?

- gate3a (Nov 29): city_stop_gate_pick_test.dart: `_Scheduler.schedule` ignores its duration, `_mount` is 56 lines, the 24 px tap rule is checked on the test's own helper (drive a real 24 px LocalShopPanel card), two cases mount the 800x360 device instead of 1200x540@0.667. city_night_frame_test.dart: the stop totals are taken from the reveal (compute from the picks), no champion text check, bare round numbers, test bodies of 48-51 lines. Three copies of the fake clock/scheduler in stop_gate_test, city_stop_gate_pick_test, city_night_frame_test (share one). gatePickDuration (gate_round.dart) duplicates CityRules.gatePickSeconds (rules.dart:76; unread by lib). gateOn ArgumentError and the refused pick of a capped rival have no test; gate_round_test.dart:107 name states the old slot-order rule. lastPlacesFromJson accepts a place above the player count. host_text.dart is at 380 lines, city_night.dart at 378: split before the next addition.

## map3fix3 deferred (Nov 29)
- paintCityGate passes only the cell to _paintBridge; _signSideOn rescans roads per paint: pass roadId (city_gate.dart:58, city_gate_art.dart:62).
- city_gate_test.dart is 483 lines (limit 500): split pill-size and sign/plank tests; add a menu-look case to the size tests (review-rules A6).
- Hanging plank ignores the sign side (city_gate_art.dart:142); gate_anchor_search replay shares helpers with the search; pill measured with default font; side test mirrors the production rule; _stickerDropUnits copied in 5 files; frame table repeated in 5 tests; no-op/generator test; split-column branch untested.

## flow4afix deferred (Nov 29)
- The banner dot color rule is copied from toy_badge.dart:61 (city_stop_panel.dart _pickerColor): one helper in toy_look both call.
- gate_banner_dot_test / city_stop_banner_render_test: `!` and `as` without a proof line, _mount returns a function type, _mountPick 47 lines, render dir literal and swallowed FileSystemException, the gate-pick rig and never-firing timer to move into test/support/.
- The roster-missing dot test was read against the old Color(0) expression, not run on it.
- Banner width: the full-width banner covers the top of the right-column card in all three frames (not the countdown); cap its width at the left column (needs a layout call, owner).
- Escape under the last-round beat (night_scoreboard_screen.dart:149) moves to flow4b.

## flow4b wave 1 (minor)
- city_stop_provider.dart `_holdReveal`: the reveal hold (now 3.9-20 s) is a plain schedule timer and ignores the night's pause; the old 3 s hold did the same.
- stop_reveal_steps.dart `revealHoldFor`: over the 20 s cap the hold is cut, SPEC says steps speed up (24 tiles at most stay under the cap); rename to `revealHoldMs`.
- s3-report had no Summary; test/systest/city_night_frame_test.dart recomputes the hold with the provider's own functions; local_road_strip_test checks "Up to here" only left of the Plaza.
- flow4b wave 2: s4-report and s5-report had no Summary and s4's Files list omitted city_stop_mount_test.dart; three stop_reveal_map tests run the menu look only.
- flow4b wave 3: stop_view_test no longer has a 5-to-8-seat full-text case (4 seats); StopSeat lives in city_stop_view.dart and stop_seat_column.dart imports it back (cycle; move to its own file); the seat plan is built twice per build; the 900 px compact switch in city_stop_panel.dart is effectively unreachable and its null branch untested.
- flow4b wave 4: no test reads the stopTimer Text maxLines (stop_seat_column.dart:89); city_stop_local_shop_test.dart:186 comment muddled and :195 lessThan(tileCost) should be equals(1); the banner one-row test is a pin, not failing-first.
- flow4b wave 5: stop_reveal_map plays all steps though the stop holds min(hold, 20 s) (24 s worst case 16 overtaking tiles); map uses plain Timers, ignores night pause; CityStopView has 10 constructor params (group reveal play into a value object); _stepsOf cache untested; s6-report no Summary; new tests in stop_view_thumby_test.dart (existing file).
- flow4b wave 8 and 9: flow4b_render_test.dart checks blank before writing overlap.txt, pumps the TV look only for shop and reveal, `_mountStop` about 55 lines, colorOf by list index, passer hard-coded p1, `_lines` top-level, `E:/` default render dir. Renders: the compact shop shows "You have 7 ..." with Bolts cut off at 640 and host frames, the gate-pick header "Gate a ri..." is truncated on TV and phone host, gate-pick cards read p2/p3 (rig names) and the tablet gate list cuts the 4th card at the scroll edge, the pill overlaps a district label on TV, the tablet poor Build card repeats "3 Bolts"; all cosmetic, check on a device.

## hud4c (Nov 30) minor review findings, not fixed
- CityHud and CityMapView copy the pixel-ratio sum and the phone test (city_hud.dart, city_map_view.dart:76-78, :110): one shared function.
- `_minOutlinePx`, `_stickerDropUnits` are copied in city_hud*.dart, city_marks.dart, city_gate.dart, city_tiles.dart: one constant each.
- CityStopView takes 13 parameters and has literal defaults (game 1, games 5, totalSeconds 30): group the HUD numbers in a value object; its dartdoc still says the timer reads "Time is up" (the HUD caption does).
- stop_view_test.dart checks only the dial's center in the map; the "revealed" mount runs use the static map (StopRevealMap is covered by the flow4b rig PNGs only).

## audio6a (Nov 30) minor review findings, not fixed
- SoLoudCityBackend never disposes its loaded sources (city_audio_soloud.dart): add `dispose()` calling `disposeSource` from CityAudio.dispose.
- A failing `startSynced` is retried on every stop state change: set a failed flag until the next `load()`.
- The lobby/round music loop (HostMusic) was not paused while the City stop panel played the theme: the owner heard both overlap (Nov 30). Fixed by a hold in remoteshop1a2 k4 (the panel holds the lobby loop silent while it is up); ear check pending.

- **city stop controller (remoteshop1a j3 review)**: the lock-in hold (fields, _syncHold, _startHold, _onHoldEnd, _stopHold) is a separate responsibility in stop_controller.dart (363 lines); move it to its own file when the controller is next touched. Also noted: j2 made an away phone hold to the stop deadline (stopGrace = stopDuration), so the away timer is idle in a stop. Rec.: when touched.

- **scoreboard, 3 shared winners at 640x360 (remoteshop1a j5)**: three crowned rows (3 x 68 px + 32 px card padding = 236 px) do not fit the 212 px body of the 640x360 phone host (overflow 24 px); it was there before the crown reason (row heights unchanged). Rec.: let the final card scroll when the rows do not fit, when the scoreboard is next touched (map-home rework).

- **remoteshop1a tests (review w5)**: stop_gate_reveal_test.dart `_mount` has six parameters (three named options): group them in a small value object when the file is next touched; night_start_replace_test.dart reuses the labels (c), (d), (f) for new cases; stop_lock_hold_test.dart:250 `changes.listen` is not cancelled in a tearDown; night_final.dart `finalChampionReason` computes an empty champion set on a Quick night. Rec.: when touched.

- **guards1 refusals parser (tools/refusals*.dart, brief-check-workers.sh), leftovers after f3/f4 (no more rounds, owner Dec 1)**: (1) OPEN must: nested `xargs xargs find . -delete` is COUNTED (refusals.dart `_checkXargs` does not recurse; a regression of f4), fix = self-call plus tests; (2) tests missing for nested xargs, `sed -nf`, `sed --file=`; the batched refusals-test.sh checks only the total rc, not a per-case rc; (3) names and comments: `body`/`valueNext` booleans, test names say the case not the rule, a >120-column comment at refusals-test.sh:139, the comment at refusals.dart:210; (4) f2: `${text:0:120}` can cut a UTF-8 character in the FAIL text, `grep -qF -- "$folder"` is a substring test, `local LC_ALL=C` unproven in a UTF-8 shell; `patch` is caught only with an option (`patch -p1`). Measured before f3 (Nov 29 to Dec 1 logs): 134 runs would stop, 43 of them only for harmless forms.

- **kit1 leftovers (Dec 3, deferred, no more rounds)**: (1) tools/mine.sh:206-207 `collect` does not skip tools/tests/fixtures, so a fixture-only change adds package "" and `dart analyze` runs on the root; skip it there too, with a test; name the fixtures pattern once (mine.sh:235, :241). (2) tools/brief-check-test.sh cases 13-15 are regression guards (pass on the old code). (3) Over-120-column lines: check.sh `plays=`, check-summary-test.sh `count_tail=`, brief-check-test.sh:157, brief-check-workers.sh:6; brief-check.sh is 318 lines (target about 300). (4) sync-agents.sh:64 failed skill cp is silent; `--skills-dest ""` falls back to the default. (5) brief-check-imports.sh: read: is file-only (a folder FAILs), only single-quoted imports are read, allow: folders holding tests are not checked; the dirty_check rule shares the file. (6) proc-mask.sh:8 does not mask backslash paths. (7) f4-report.md lacks part A lines; ke-report.md too. (8) run-jobs.sh:285 stale comment (`no log` column). (9) The worker-cmd rule FAILs older briefs (remoteshop1a f1-f3, r1, board3m, map3, night2a): reword them when re-run.

- **kit1 f5 leftovers (Dec 3, deferred, no more rounds)**: (1) run-jobs.sh falls back to unmasked logging when tools/log-mask.sh is absent; no test asserts a missing log-mask.sh warns; run-jobs.sh masking is tested only via log-mask-test.sh's eval of note()/result(). (2) run-jobs.sh --dry-run (:253-263) has no resume branch; it shows an applied-but-uncommitted job as 'run' though a real start resumes it (:311). (3) verify-batch-test.sh:219 six-cell stop case passes on the old code: use counted 0 with stop 2. (4) verify-batch.sh:145 rows with another cell count are skipped silently: print a FAIL refusals line. (5) log-mask.sh:11 drive rule `[A-Za-z]:` masks any one-letter token followed by a colon: require `[/\]`. (6) run-stop.sh:183 tests only the filter's exit status; run-jobs.sh:146 and log-mask-test.sh:61 over 120 columns; f5-report.md has no Summary block.

- **rec1 review leftovers (Dec 3, waves 1-2, no fix route in rec1)**: (1) tools/tests/commit-record-test.sh:78 "origin refs unchanged" passes with the script absent; (2) commit-record-test.sh:121 the `2>/dev/null` covers chmod, not cp, and the test chmods its copy (+x) where the spec asked for the committed mode (100644 here); (3) tools/tests/commit-record-paths-test.sh has no refusal case for a named file alone with no batch path (rule tools/commit-record.sh:64) and no accept case for STATUS.md or flash-lessons.md; (4) tools/commit-record.sh:2-7 header still names c1, says "no -f" (run.log is force-added at :75) and documents only batch paths.

- **run-stops-test.sh speed (owner, 2026-12-03, Q36)**: run-stops-test.sh had a committed 420 s per-test limit in tools/selftest.sh, far above the 120 s default; on the list for a later speed-up. Done (toolsbatch): split under 120 s, limit removed (the cases now live in `run-stops-test.sh` and four `run-stops-*-test.sh` files; `check-cache-test.sh` was split the same way).

- **rec1 f3/f4 review leftovers (Dec 3, Q45)**: (1) docs/briefs/m17/rec1/f3-report.md:69-70 commit-message draft says case 13 checks "the removal is the first record call" (not what f3's line checked); (2) f4-report.md:26 claims the no-stop start is covered, but no case asserts that a start with no committed STOP.md records no removal; (3) REVIEW.md:18 points at run-wire-test.sh:141, the assertion is now :143; (4) commit-record-paths-test.sh:134 cites a commit-record.sh line number that goes stale.

- **rec1 f5 review leftovers (Dec 3, Q46)**: (1) docs/briefs/m17/rec1/REVIEW.md:19's fix text still says "assert origin has no `batch records` commit"; case 2 now asserts origin's tip is the job commit (run-wire-record-test.sh:55); (2) f5-report.md:9 has no run time for its test run.

- **rec1 r1 review leftovers (Dec 3)**: (1) docs/briefs/m17/rec1/REPORT.md:43 says "check.sh: added by batch-close" before batch-close ran (now true after the close); (2) r1-report.md:26 says mine.sh ran but records no RESULT line.

- **fix1 under-load follow-up (Dec 5)**: load = party_host plus controller_app `flutter test` at once; each suspect ran 10 times alone and 10 times under load. (1) Done (fix1): `systest/tv_host_night_test.dart` failed 3 of 10 under load with a RangeError in the vote helper (the gate offer and the build offer of one stop carry the same round number, so `CityRig.pickCard` passed its wait on the stale gate offer); `pickCard` in `packages/party_host/test/systest/city_rig.dart` now waits until the latest offer holds the card, with the red-then-green test `vote_race_test.dart`; 10 of 10 pass under load after the fix. (2) Not reproduced (10 alone, 10 under load): `live_stats_answer_kept_test.dart`, host_mode_test "Start on the pad pauses the round", and `systest/phone_host_night_test.dart` (10 more under load after the helper fix, all pass). (3) Open, queued for main: `tools/tests/run-wave-refusals3-test.sh` passes 10 of 10 alone and 0 of 10 under load, because `run_jobs` in `tools/tests/run-wave-lib.sh` caps each runner call at 30 s (`timeout -k 5 30`) and the slowest call takes about 24 s alone; a deterministic reproduction with a shorter cap fails the same way. The same cap is in `run-base-test.sh`, `run-gate-test.sh` and `run-limits-wire-test.sh`. No change: the old runner and its test libs are frozen, and raising the cap would push the test past the 120 s limit under load. (4) Open, no cause named: `tools/emu-night.sh` passed 3 cold runs and failed 2 warm runs; warm 1 lost the device ("device offline") early in the crown test, warm 2 booted the emulator and hit the 420 s cap after installing the app, with no test line. (5) Done (fix1): the `tools/check-cache.sh` suite key hashes one "blob path" line per file, so a rename or move with the same content reruns its suite (`tools/tests/check-cache-rename-test.sh`, 4 cases); `docs/dev-tools.md` already says "path and content". (6) For the owner: the home path that sat in `docs/demo-video-runbook.md` and other docs and archives under `docs/` is masked in the tree but still exists in git history; removing it would need a force push of m17, which was not done and is the owner's choice. The pre-push privacy scan did not catch the original line, and `tools/githooks` is not part of fix1.

- **latejoin (Dec 5)**: Done (latejoin): a phone that joins a City Rush night after it starts now enters at the next how-to card or stop, through the new `packages/party_host/lib/src/night/late_join.dart` (31 lines, `admitLatePlayers` and the flow's `admitAtHowTo` listener); `CityNightNotifier.lateJoin` wraps `CityNight.lateJoin` and the joiner starts with the fewest Bolts any present player holds. The over-cap files did not grow: `city/city_night.dart` stays at 356 lines and `night/night_flow_controller.dart` at 361 (the hook uses the flow's existing `onEvent`). No microtask deferral was needed: changing the City night from the flow event and from the stop run works synchronously. No art change (the TV map showed the joiner's road once the hook ran). Tests: `test/systest/late_join_test.dart` and `late_join_more_test.dart` (LJ1-LJ13), `test/city/late_join_hook_test.dart`, `test/city/late_join_bolts_test.dart`.
