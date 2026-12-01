# Verdicts per wave
## Wave 1 (j1)
The runner paused with its review brief committed and no review report. The driver read the diff of night_start_screen.dart, route_handoff.dart and the j1 report instead.
- j1-report has no "## Summary" block (runner finding) - trivial - ignored, the report is complete.
- (h) "Change teams at round 0" is not reachable in a night (results offer Next alone), covered by the followRoute chain test - minor - noted in REPORT.
- The phone-host look (Play on this phone) is not driven through the real socket path - minor - noted in REPORT, the TV and menu looks are.
- Size gate: puzzle_screen.dart hit 381 lines; _replaceWith moved to puzzle_pick.dart (HAND-FIX in run.log) - closed.
## Wave 1 review report (wave1-review-report.md, 10 findings)
- must: 7 of 11 new systests pass on the old code - invalid as a must: they are the B-032 regression guards the spec asks for ("must still drop", "pop at round > 0 kept"); a guard passes on the base by design. Only (a) is the fix test, shown failing on the base. Named as guards in REPORT.md. Closed (answered).
- should: false "no frame arrow at join" comment and report line - must fix the comment and add an arrow case at the join screen - fix job f1 (the report line is corrected here: the join draws the back arrow, PuzzleScreen does not).
- should: report lacks A1-A6 self-check - minor - the batch REPORT carries the checks; code-health not needed.
- should: RouteHandoff exported from party_host.dart without an outside user - fix job f1 (remove export, test imports src/).
- should: pause Quit paired with a round before a record (drops) and after a record (keeps) - fix job f1.
- should: test line over 120 columns - fix job f1 (dart format).
- could: tests-first line number cites 139 vs 138 - ignored. could: repeated 500 ms pump pair - f1 if cheap. could: constructor dartdoc - f1.
- Decisions to confirm: drop rule is "null only"; Escape, frame arrow and pause Quit all give null - confirmed by the driver from the diff. Completer not used (direct assignment, equivalent): accepted. _replaceWith moved by the size hand-fix: logged. (h) substituted by a chain test: accepted, Change teams is not reachable in a night.
## Wave 2 review (j2, j4; wave2-review-report.md, 3 findings)
- must (j4-report says guard case 10 changed, it was not; the guard fails against the patched codemagic.yaml): invalid as a defect, planned - the guard edit moved out of j4 into j4b (wave 4) because the runner applies the ci-patch after its check; j4b closes it. Closed by j4b (to verify at the wave 4 review). The j4-report wording is corrected here: the guard was not changed in j4.
- should (codemagic.yaml header "manual start only (owner, Nov 26)"): invalid - the date and wording are copied from the existing comment at the ios-check-main workflow ("Manual start only (owner, Nov 26)"), not invented.
- could (stale-pick systest title "a silent phone"): trivial - fixed by hand in wave 4 if a job touches the file, else code-health.
- Decision stopGrace = stopDuration: the away timer is idle in practice, an away phone holds to the deadline: as specified (Q4, "away-phone behavior of a stop: it holds to its deadline"). The gate pick (10 s) with an away winner gets no gate: same as the existing null default. Both named in REPORT.
## Wave 3 review (j3, j5a, j4b; wave3-review-report.md, 3 must / 7 should / 2 could)
- must (six unit tests pass without the hold): answered - they are the cancel/hold-to-deadline guards (a seat unlocks, an away phone, a late change, disposal); the driver's mutation (hold removed) fails 13 tests, see MUTATIONS.md. Closed (answered).
- must (wire unlock test passes without the hold): real as a weakness of that one test - fix job f2 (control arm: same setup without the tap closes after the hold). Closed by f2 (answered once f2 merges; the mutation also fails the unit tests).
- must (j3-report has no part-A self-check): minor - the batch REPORT carries the checks; code-health noted. Closed (answered).
- should cancel assertion on hasScheduledFrame, clock-arithmetic expect, >120-column titles, pause+unlock case, unused _Rig.server: f2.
- should stop_controller.dart 363 lines, hold is a separate responsibility: code-health (hold into its own file when the file is next touched; under the 380 gate).
- should j3-report tests-first wording and Summary block: ignored (runner proved tests-first ok in run.log for both new files).
- could (report wording on deadline): ignored. 
- Decisions: re-pick of another card while locked restarts the 2 s (same effect as cancel+relock: accepted). The wire test taps unlock after a rejoin, since a reconnect alone changes no lock: accepted. A locked seat that drops keeps its lock and the hold: as specified. City_night_restore uses a top-level function: accepted.
## Wave 4 review (j5, j6; wave4-review-report.md, 1 must / 5 should / 6 could)
- must (j5-report has no part-A self-check): minor - the batch REPORT carries the checks. Closed (answered).
- should (j5 tests in three existing files, no fails-on-old proof): accepted - the brief named those files (G9 conflict, the allow list decided); the tests use the new API (decide, ChampionResult, finalChampionReason), so they cannot compile on the old code. Closed (answered).
- should (three shared winners overflow the 640x360 phone host by 24 px): pre-existing layout (3 x 68 px + 32 px padding = 236 px in a 212 px body; row heights did not move); not changed by j5. Filed in docs/code-health.md as an open item and named in REPORT as an owner question. Closed (code-health).
- should (j6 long-name sizes, local/absent target tests): f3.
- should (A3 pairs with away/host away at the reveal): minor - written as "not tested" in REPORT.
- could single championResult call: f3. could gate marker asserted as model state: ignored (the map marker is drawn from that state). could format of title: f3. could dartdoc on ShopText: ignored (existing style). could Summary block: ignored. could smoke-test name: f3.
- Decisions: the gate lines show on a TV (shared screen, remote winner) and are hidden only for a winner who sits at the host screen: accepted as the reading of Q6 "TV and phone host only". _plan ignores the gate lines (8 seats on a short stacked column can push the last rows below the fold, the list scrolls): accepted, named in REPORT. finalChampionReason is null until the night is over: accepted.
