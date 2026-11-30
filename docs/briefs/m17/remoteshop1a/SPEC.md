# remoteshop1a spec (no protocol change)

Base origin/m17 cb62b5aa + local 319db4fb (push together). Worktree E:/AI/game-controller-m17, batch folder docs/briefs/m17/remoteshop1a. Max 6 jobs, Haiku workers, tests first, American spelling. Pure logic and text changes: no layout redesign, no protocol field or message, no change to "Start now", the opening of the night, or the scoreboard flow (D2/D3 open; map-home will rework those screens). A need for any of these = stop and report.

Owner words: "D1 B" (the lost-night fix folds in), "D4. A" (everyone locked in -> reveal after about 2 s, last player can still cancel), "1A, 2A, 3B", and the DECIDED Nov 30 items Q4, Q5, Q6 in M17b-batches.md.

## j1 Lost night (D1 B). Tests first, through the real path.
Cause (lostnight-repro/RESULTS.md): night_start_screen.dart:120-136 awaits the first route; with 2+ players JoinScreen._start (join_screen.dart:305-311) does pushReplacement, which completes that await at round 0, so dropIfUnplayed clears the night.
Rule: the night is dropped only when someone really backs out (pop / Escape / back arrow / hostTitleBarBack) before a round is recorded.
Design: keep dropIfUnplayed and keep pushReplacement. When a screen in this chain replaces itself, hand over the NEW route's future, so the awaiting caller keeps waiting. One small helper (a handoff object passed as the replaced route's result, with a future the awaiting code follows in a loop). Use it for JoinScreen._start AND puzzle_pick.dart:241 _changeTeams -> _replaceWith(JoinScreen) if reachable from the same path (check; if unreachable, say so in the report). Check the result type of the replaced route before passing a result. The Join -> back out, and Join -> Start -> back out in round 1 before recording, must still drop (B-032 regressions). Playing on after a recorded round never drops.
Tests (new file beside packages/party_host/test/night_start_back_out_test.dart): (a) real setup -> start card -> JoinScreen -> joinStart with a REAL remote phone (systest addPhone style or controller_app joinPhone, not addLocalPlayer): night alive and city alive at the joinStart frame and after round 1; (b) same with City Rush off; (c) B-032: back at JoinScreen drops; (d) B-032: back in round 1 before a record drops; (e) I-pick path and solo unchanged. (a) must be shown failing on the base, for the stated reason, with output recorded.
Not in scope: the two other suspected causes (host seat missing at "Start the night"; >30 s background). Never write that this fixes the owner's first report.

## j2 Q4 default Save is final; grace 30 s
- A pick the host applied by default (byDefault) cannot be replaced or unlocked by that player; `_storePick` (choice_round.dart:157-168) ignores the message and resends that player's state so the phone shows the locked Save again. No wire change. The host seat's round.pick follows the same rule.
- stopGrace = 30 s (stop_controller.dart:22) for build stop and gate pick; stop tests that use the old 8 s are updated, and the reason for each changed number is in the report. Away-phone behavior of a stop: it holds to its deadline.
- Gate pick: the default removal (null default) is not changed.

## j3 D4 all locked in -> reveal after 2 s
Build stops only (the gate pick has one picker; unchanged). When every present seat of the round is locked (a seat with its default applied counts), start a 2 s hold on the round clock, then close the round and reveal. A seat that unlocks or changes its pick cancels the hold. A locked seat whose phone drops stays locked and does not cancel; an unlocked seat that returns means "not all locked". pause() freezes the hold, resume() gives its time back. No new text. Dial and endsInMs unchanged (phones get choices_end at the close). Where: StopController._onRoundChange (stop_controller.dart:248) or the round; keep timers with the existing ones so dispose cancels it.
Tests: closes at about 2 s, not at 30 s; unlock at 1 s cancels, relock restarts; a pause inside the window; a reconnect inside the window; a late change with one unlocked seat; one unlocked or away-and-not-locked seat holds to 30 s; disposal leaves no timer.

## j4 s3 stale-round test + Codemagic
- s3: re-run the mutation at choice_round.dart:246 (drop `|| message.round != setup.round`) first and record the real output. Add the test that kills it (remote phone sends a pick naming another round: the host ignores it and the offered round's pick is unchanged and unlocked) in systest/remote_stop_pick_test.dart or choice_round_test.dart, whichever kills it. The existing stale-round test says it passes under the mutation; if it fails on its own, say so and add only what is missing.
- codemagic.yaml: header lines 4-7 match the workflows as they are (ios-check-main is manual start only; only ios-check-pr has the changeset filter; ios-testflight any tag and manual start). Drop UNPROVEN and `ignore_failure: true` from the iOS Sentry step (:176-194) so a failed upload fails the build; keep the rest. Via the runner's ci-patch route; workers cannot touch codemagic.yaml.

## j5 Q5 crown reason
On the final City Rush scoreboard the crowned row(s) show "Closest to the Plaza" under the name. If Bolts decided a tie on distance: "Closest to the Plaza, most Bolts". A shared crown: "Closest to the Plaza, shared". Nothing on Quick nights, and none on other crowns (arena, awards). Use the champion chain's own result (champion.dart:76), never a second calculation. Text stays on one line or ellipsizes; the row height and every other row do not move by more than the existing tests allow (say if they must). TV, tablet and phone host (640x360 too).

## j6 Q6 gate banner cleared at the reveal; non-winners told
- The banner is kept during the pick and the build; it is gone at the reveal (city_stop_panel.dart:153-173 plus a getter on the controller; the gate marker on the map stays). The gate text does not shrink the reveal map.
- During the pick, everyone except the winner sees who is choosing and what ("{Name} picks who gets the gate"), as today. At the reveal, non-winners see what happened in the seat list as one line: the target and the rival who paid, e.g. "{Name} put a gate on {Name2}'s road", and "{Name2} opened the gate" when it was opened. No gate picked: "No gate this time". TV and phone host only; remote phones unchanged (Q2 A).
- Names via ShopText; a local-player or absent target is handled; a long name ellipsizes. Use existing data (gateTarget, StopReveal.openedGate, a getter for the picker); no state added.

## Acceptance
- Renders to E:/AI/m17-scoping/remoteshop1a-renders/: crown reason and gate reveal at TV 960x540, tablet 960x600, phone host 640x360 and 1200x540, 4 and 8 seats, before and after side by side. The remote phone controller is rendered too, showing it unchanged.
- Panel 3 acceptance (restyle) belongs to 1b; these PNGs show no regression of the shop and map.
- Mutation proof for j1 (revert the handoff -> (a) fails), j2 (allow replace -> fails), j3 (2 s hold removed -> fails), j4 (above), with real output in the report.
- Release notes draft (RELEASE-NOTES.md, <=500 chars, iPad line kept, no process words).

## Amendments (Fable, Nov 30; override the text above)
- j1: the chain is followed only by the known replacements. Drop only on a genuine pop of the last route at round 0 (a pop with a null result). A handoff object without a usable future means do NOT drop. grep every pushReplacement on the start path (join_screen.dart:307, puzzle_screen.dart:246) and list each in the report as converted, or why not reachable. Add tests: pop at round > 0 (kept), start card disposed while waiting (no throw, no drop unless a real back-out), and (a) with the host on both host types if the harness allows. The report says the owner's first report stays open. If j1 needs two jobs, j4's Codemagic half slips to 1b.
- j2: the phone has no field for "the host chose this", so a returning player sees their Undo button do nothing; accepted and named in the report (a flag in the shop block may fix it in 1b). Add a test that the resend corrects the phone's optimistic state. One resend per ignored pick, no dedupe needed (the phone sends only from tap handlers).
- j3: the set is every seat of the round not yet defaulted. An away, unlocked phone inside its grace is NOT locked and stops the hold (the 30 s tell holds). Extra cases: a seat reconnects unlocked during the hold; the host seat unlocks; the hold meets the stop deadline (close once); a returning player taps in the hold window (real-path, wire, via a real remote phone). "No new text" applies to j3 only.
- j4: the fail-loud Sentry step cannot be proven without a Codemagic run: do not call it verified; add a line to the release checklist (docs/release.md or the plan STATUS).
- j5, j6: name the long-name truncation on the 640x360 phone host in the tests. Keep the j6 text builder reusable.
- Everything in 1a is host-side: m17.4 phones are affected too (they see the changed timing and rules); say so in the release notes.
