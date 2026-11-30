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
