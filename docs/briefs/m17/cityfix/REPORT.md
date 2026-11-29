# cityfix report (inline batch, no runner)

Code tip bdc39db9; range 33273d41..bdc39db9 (base HEAD 33273d41 is a STATUS.md-only commit, checked). No protocol, wire or snapshot change; MatchSnapshot.version stays 2. Commits: ce268a24 + c0bd3fdc (fixed p1), bdc39db9 (fixed d1).

## p1 host-phone stop panel
Owner words: "Empty cream area under the map on a phone host, and no Build/Save choices for you."
- Failing test first: packages/party_host/test/city/city_stop_phone_host_test.dart (real default stop rounds, host 1200x540@0.667 = 800x360 device, TV 960x540@2.0; 1 player and 2 players). Phone-host cases failed, TV cases passed; all pass now.
- (a) The phone host's own player is built in connection/lib/src/server_game_host.dart:174-185 as `ownPlayer: c.isLocal` with `local: false` (only keyboard players get `local: true`, :187). city_stop_provider.dart:47-50 and city_stop_panel.dart:80 asked for `local`, so localIds was empty and no panel was built.
- (b) cardsFor is not empty (TV case gets cards from the same call, stop_controller.dart:226); it was never called because _localPanel returned null at city_stop_panel.dart:81.
- (c) With no panel the layout is only map (Expanded) + 360 px seat column (city_stop_view.dart:101-110); measured rects at 800x360: view ends at y=304 of 360, so the empty band is the hidden footer area below CityStopView plus the map's own letterbox. No widget draws a cream area; not confirmed on device.
- Fix: city_stop_provider.dart localIds = `(p.local || p.ownPlayer) && !p.simulated`; city_stop_panel.dart `_isOnHostScreen`. Local players are not sent a choice message (choice_round.dart:183), which is right because the host phone's screen shows the TV view. Layout and the stop3bfix Thumby rule untouched (stop_view_thumby_test passes).
- Side effect, fixed: test/systest/city_night_frame_test.dart phones sit on the in-process link, so the host sees them as own players; pickCard now picks on the panel for them (no phone vote path is tested there; city_stop_mount_test and night_vote_phones_test still cover phone choices).

## d1 night scoreboard footer
- night_scoreboard_screen.dart `_nextFooter`: picker director, shuffle, playlist or vote hides nightShapeRace/nightBumper and shows `NightNextText` ("Next: <game>, <reason>") plus `NightStartNowButton` (night_next_footer.dart, keys nightNextText, nightStartNow). The reason is the director's (`directorReasonPhrase`, public wrapper in night_captions.dart); shuffle and playlist have none, so only "Next: <game>".
- Start now: `startNow()`, then `pickFor(next)` and `openNightPick` (same path as the auto-start).
- Host picker keeps the two buttons. The City Rush stop still hides the footer.
- Reuse: `_StartPickedButton` (night_start_screen.dart:265) is private and its label is "Start the night" (NightSetupText.startTheNight); it does not fit mid-night, so a small `NightStartNowButton` with the owner's label "Start now" is new (NightText.startNow, NightText.nextGame).
- Tests: test/night_next_footer_test.dart (director at 960x540 and 800x360 both looks, shuffle, vote, host, text helper). No existing test needed a change (they use the host picker).
- Judgement calls (not owner-asked): picker `rotating` (host picks each round, pickFor returns null) keeps the two buttons, unlike the start screen's `!= host`; for the vote the game is only named once the vote has settled (the pick is not forced early, since pickFor would settle a random game and drop the vote), so before that only "Start now" shows.

## Results
- tools/check.sh --no-cache: All checks passed (871s, 0 cached), tools suite PASS (436s); log from this run only.
- Jobs: inline, no runner; 0 waves; no hand-fix events; no Sonnet workers. Findings: none open. Fixed, unverified: p1 and d1 need a device check (phone host, one player, landscape).
- Release notes: docs/briefs/m17/cityfix/RELEASE-NOTES.md (474 chars).
- Lessons proposed: 0. job-metrics/agent-cost: not applicable (no runner).
- Calls: driver about 45 own; helpers: thumb-haiku context pack 12 calls, check waiter 10 calls.
- proc-sweep: one ORPHAN flutter_tester pid 59740 (105757 s old, not mine; left alone). no background command of mine is still running.
