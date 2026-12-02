# Review of the tune5 run (read-only)

## Summary

Verdict: needs Claude's design. Read-only: no test, analyze or format was run; every PASS in the reports is unverified here.
Counts: must 8 · should 16 · could 7.
1. `tools/sim/night_sim.dart` is 527 lines (hard limit 400). Splitting it needs an `allow:` change; the split is the first step.
2. Roadworks under `StopModel.app` still goes to the last player in score order only: `stopApp` takes no places and `lastPlaces` is written and never read (night_sim.dart:357, 403).
3. The t2a and t2b reports still say `stop_app.dart` was blocked; the wiring was committed by hand (run.log:185-186, 226-227).
4. `tools/sim/run_sim_v5_test.dart:9` imports `sim_report.dart` and uses nothing from it; `v5_stats.dart:249` hard-codes five tile columns.
5. The brokeStops test (`arrival_test.dart:245-252`) passes if every player is counted broke; no zero case.
Owner questions: see Open questions (saveBonus comment timing; night_sim split; study under app only; defaultNights 5000 vs 250000; ties for last).
Batches (no controller_app file, so no `phone` tags): A `run_sim_v5_test.dart` import + `run_sim_v5.dart` wraps; B `v5_stats.dart` header + tile names; C `arrival_test.dart` brokeStops + lone-leader; D t2a/t2b report rewrite (docs only); E after the split: Roadworks per place with `stop_app.dart` and `night_sim.dart`.

## Findings

- **must** tools/sim/run_sim_v5_test.dart:9 `import 'sim_report.dart';` is unused (no symbol of it appears in the file) → delete the line (from: wave9, t3b). VERDICT: fixed by f4 (8929dddf).
- **must** tools/sim/night_sim.dart:527 the file is 527 lines, over the 400 hard limit (438 before wave7, 354 before this run) → move `rankPlazaFirst` and `PlazaStanding` (night_sim.dart:241-286, `rankPlazaFirst` at :253) and the team-round pay (`_payTeamRound` :389-405, `_sideSum` :408) to new files; needs `allow:` extended by the owner (from: wave4, wave7; across jobs). VERDICT: fixed by f1 (7d13e859, the split).
- **must** tools/sim/night_sim.dart:447-458 and tools/sim/stop_app.dart:29-42 Roadworks is offered only to `order.last` with `place: playerCount`; `lastPlaces` (night_sim.dart:303, 357, 403; declared non-final at :321) is never read → after the split, pass `lastPlaces` into `stopApp`, offer Roadworks per place, drop the field if unused, and add test (f) (from: wave4, t1b). VERDICT: fixed by f2 (21fe2e38).
- **must** tools/sim/v5_stats.dart:249 the CSV header hard-codes `tiles_stop1..tiles_stop5`, while each row writes one column per entry of `stats.tilesPerStop` (:289) → build the names from `CityRules.standard.nightGames` (used at :224) so the header and rows cannot drift (from: wave8). VERDICT: fixed by f3 (c0146d19).
- **must** tools/sim/arrival_test.dart:245-252 the brokeStops checks accept any count from 0 to the games and any total above 0, so a count of "broke" at every stop passes → add a case where every count must equal the games played (a price no one can meet); `tileCost` 0 divides by zero at packages/party_host/lib/src/city/rules.dart:205, so the price needs the owner (from: wave7). VERDICT: fixed by f3 (c0146d19, helper case) and f4 (8929dddf, simulator night at tile price 100; tileCost 0 not used).
- **must** tools/sim/stop_app.dart:13-24 `stopApp` takes 10 named parameters (rule: at most 5), and tools/sim/strategies.dart:53 `chooseStopStrategy` takes 7 → group them in a value object, or record the brief's signatures as an exception with the owner (from: wave3, wave5). VERDICT: closed, downgraded (REPORT.md Downgraded): stopApp now takes 6 parameters against the limit of 5; the value-object question stays with the owner, tools backlog.
- **must** docs/briefs/m17/tune5/t2a-report.md:7-8, :61-64, :93 and docs/briefs/m17/tune5/t2b-report.md:5, :24-28, :79, :101 say `stop_app.dart` is outside `allow:` and the save/strategy wiring is blocked; commits 1f4376c7 and 363d32e7 changed it (run.log:185-186, 226-227) → rewrite those lines to say the wiring landed by hand and was not re-run by the worker (from: wave5, wave6). VERDICT: closed, downgraded (REPORT.md Downgraded): both reports keep their Blocked text, each with an "Update (f3)" note added by f3 (c0146d19); the history is kept.
- **must** docs/briefs/m17/tune5/t0b-report.md:9 the red run on the old `check-scope-test.sh` was not run, so the new case has no proof that it fails without the `env -u SELFTEST_ONLY` fix at tools/tests/check-scope-test.sh:225 → run it by hand on the old file and record the lines (from: wave1-t0b). VERDICT: closed, downgraded (REPORT.md Downgraded, tools backlog): the red run needs a variable-prefix command that the rules refuse; t0b-report.md:7 records the plain run after the edit.
- **should** tools/sim/stop_app.dart:13-84 `stopApp` body is 72 lines (rule about 40); the save switch at :72-78 is the newest part → move it into a helper such as `_savesBonus(...)` (from: wave6, wave3).
- **should** tools/sim/stop_app_test.dart:114 `main()` runs about 150 lines and tools/sim/v5_stats_test.dart:117 about 190 → split into named check functions by group (from: wave3, wave8).
- **should** tools/sim/night_sim.dart:159 `simulateNight` is 81 lines → extract the per-game arrival bookkeeping (:176-196) and the V3 build (:203-215) (from: wave7).
- **should** tools/sim/night_sim.dart:41 `NightConfig` accepts `strategies` of any length (field :61), and stop_app.dart:55-56 indexes it by seat, so a short list throws mid-night → `assert(strategies == null || strategies.length == profiles.length)` in the constructor (from: wave5).
- **should** tools/sim/night_sim.dart:443-444 the doc of `_Night.stop` says "Only the last place chooses", which is false under `StopModel.app` → add one line naming `stop_app.dart` (from: wave3).
- **should** tools/sim/run_sim_v5_test.dart:181-193 the bad-argument path is tested only through `parseV5Args`; the usage line and exit 2 (run_sim_v5.dart:96-99 per wave9) have no test → test a function that returns the exit code (from: wave9).
- **should** tools/sim/run_sim_v5_test.dart:270 `rulesDigest(v5RuleFiles).length == 16` passes for any 16-character output → assert that two different file sets give different digests, as run_sim_v3_test.dart:73 does (from: wave9).
- **should** tools/sim/run_sim_v5.dart:15-17 `defaultNights = 5000` rests on one 24 ms GRID5 sample (not in run.log), and the doc claims 20 minutes → re-time with a warm-up and a second sample, or let the owner pick the cap (from: wave9).
- **should** tools/sim/arrival_test.dart:216-219 the lone-leader equality passes on 0 nights (INFO: 0 of 300) → assert the count is above 0, or add a hand-built ranking with one leader (from: wave7).
- **should** tools/sim/team_round_test.dart:85 check (a) compares the default with an explicit 0, and both run the new code; check (b) at :111 uses 2 games, not the brief's 1-game stop → name the limit in the test or add the 1-game check (from: wave4).
- **should** tools/sim/variants.dart:77 the `_cityCopy` doc says any field added later is a compile error; that holds only for required fields (rules.dart:49 `kidsPreset` is optional) → reword (from: wave6).
- **should** tools/sim/v5_stats.dart:109 `V5Tally` is public, a second public type in a file that also holds the cell and stats types, and only the test uses it → make it private and feed nights through `runV5Cell`, or move it (from: wave8).
- **should** docs/briefs/m17/tune5/t3a-report.md:40 and docs/briefs/m17/tune5/t3b-report.md:41 and docs/briefs/m17/tune5/t1b-report.md:59 give red runs as paraphrase, or compile errors only, not the assertion lines the brief asks for → quote the runner's failing lines (from: wave4, wave8, wave9).
- **should** tools/mine.sh:13-17 the header describes the test run without the `dart run` path for tools/sim → add one sentence (from: wave2, t0-report Q1).
- **should** tools/run-steps.sh:87 a one-line `case` of about 200 columns inside `if ! ( ... )` → split it over lines or move the choice into a helper (from: wave2).
- **should** tools/sim/*.dart: 46 lines of the sim files are over 120 columns: stop_app.dart:9, :72, :86; stop_app_test.dart:1; sim_rules.dart:7; arrival_test.dart:1-2; night_sim.dart:18, :33, :251, :443; run_sim_v5_test.dart:2, :23, :136, :193, :197; run_sim_v5.dart:3, :15, :43, :67, :112, :148, :166, :187, :201, :203, :227, :284; strategies.dart:22, :50; strategies_test.dart:2, :124, :128; team_round_test.dart:59; v5_stats.dart:1, :2, :13, :49, :80, :90, :107, :211; v5_stats_test.dart:1, :2, :83; variants_test.dart:1 → rewrap by hand, since dart format does not wrap comments or strings (from: wave5, wave6, wave8, wave9; across jobs).
- **could** tools/mine.sh:315 the RESULT line says "package(s) tested", but sim files are counted there too (mine.sh:261) → say "test file(s)" in the label and in tools/tests/sim-steps-test.sh:79-80 (from: wave2).
- **could** tools/run-steps.sh:86 `grep -q 'sdk: flutter' "$pkg/pubspec.yaml"` runs for a sim path where `$pkg` is the whole path, so it reads nothing → move it into the non-sim branch (from: wave2).
- **could** packages/party_host/lib/src/city/rules.dart:102-103 the `saveBonus` doc says what is paid and when, not why → add a short reason clause, or accept as written (from: wave1).
- **could** night_sim.dart:461-464 and stop_app.dart:29-42 the v3 stop and `stopApp` each compute Roadworks offers and the Build/Save/Roadworks choice → share one helper when the split lands (from: across jobs).
- **could** the helper `check(String name, bool ok)` is copied into 13 test files (arrival_test.dart:23, bots_test.dart:8, night_sim_test.dart:13, run_sim_v3_test.dart:15, run_sim_v5_test.dart:46, sim_final_test.dart:25, sim_report_test.dart:11, sim_rules_test.dart:8, stop_app_test.dart:16, strategies_test.dart:26, team_round_test.dart:17, variants_test.dart:25, v5_stats_test.dart:74) → one shared test helper (from: across jobs).
- **could** docs/briefs/m17/tune5/t1a-report.md:45 says "only the seven allowed paths changed" (five changed), and :41-42 claims a zero-tile case that no test covers (from: wave3, across jobs).
- **could** docs/briefs/m17/tune5/t4-report.md:5 says the comment range is "lines 102-103, now 102-103"; the old range was line 102 (from: wave1).

## Open questions

1. Was the saveBonus comment (rules.dart:102-103, commit a21f9e16) meant to wait for the study's batch? Suggested answer: keep it; the text matches `saveBolts` and changes no code.
2. Split `night_sim.dart` now, with `allow:` extended to a new file? Suggested: yes, as the first job of the next wave.
3. Ties for last under `StopModel.app`: Roadworks to every tied last place (the real rule) or the current single last place? Suggested: model the real rule, as a follow-up after the split.
4. `stopApp` (10 parameters) and `chooseStopStrategy` (7): value object or the brief's signature? Suggested: value object.
5. `saveFirst` threshold `buildCap × tileCost` even when fewer tiles are left (strategies.dart:68; t2a Q3)? Suggested: keep the brief's wording until the owner decides.
6. Should the study run only under `StopModel.app`, since under v3 V1, V2 and B equal V0 (t2b Q2)? Suggested: yes.
7. "Save +1" for V1 read as saveBonus − 1 (t2b Q3)? Suggested: confirm the reading.
8. `defaultNights` 5000 (cap) or 250000 (the brief's formula, about 20 minutes) (t3b Q1)? Suggested: keep 5000 until a second timing sample exists.
9. Count `brokeStops` for players who have a finished road (t2c decision)? Suggested: count only players who still need a tile.
10. `tileCost` 0 in rules.dart:205 divides by zero: a guard in rules is a separate job (t2c Q3). Suggested: separate job.
11. Why 0 of 300 nights had one player alone on the longest road (t2c Q2)? Suggested: measure before using V3 numbers.
12. The team-round default chance of one game in five in run_sim_v5.dart:22-23, while NightConfig defaults to 0: is that the owner's assumption? Suggested: confirm it, and record it in the study's assumptions.

## Numbers against targets

- Nights per cell: `defaultNights` 5000 (run_sim_v5.dart:17); the brief's formula gives 250000 for about 20 minutes; the estimate is about 24 s. Miss, by the cap (t3b Q1).
- GRID5 timing: 24 ms for 2,700 nights (about 9 µs a night); not in run.log, so unverified (run_sim_v5_test.dart:20 comment).
- File length: night_sim.dart 527 lines against 400 (miss); run_sim_v5.dart 371 against the 300 target (miss, under 400); v5_stats_test.dart 308 and run_sim_v5_test.dart 288 against the 500 test limit (ok).
- Function length: stopApp body 72 against about 40 (miss); simulateNight 81 (miss); v5_stats_test main about 190 (miss); stop_app_test main about 150 (miss).
- Parameters: stopApp 10 against 5 (miss); chooseStopStrategy 7 (miss).
- Lone-leader nights 0 of 300 (check passes on nothing); V3 differs from V0 on 142 of 300 (t2c Q4).
- Broke stops: 1344 over the t2c run (report figure, not recomputed).
- Test counts from the reports, not run here: sim-steps-test 5/5, mine-test 17, run-jobs-split-test 13 (t0); "465 tests pass" (t4); strategies_test 25 checks (t2a).

## Could not check

- No test, analyze, format or mine.sh run: this review is read-only, so every PASS in the reports is unverified here.
- Full diff not read (5261 lines; only `git diff --stat` run). I read the current files named above.
- Not read in full: docs/coding-guidelines.md and docs/review-rules.md (used the worker extract and grep only); packages/party_host/lib/src/city/city_night.dart; night_sim.dart lines 1-340 and 460-527; run_sim_v5.dart body; variants.dart body; team_round_test.dart body; sim-steps-test.sh and check-scope-test.sh bodies; mine.sh body except its header.
- docs/briefs/m17/tune5/STATUS.md and REVIEW-VERDICTS.md do not exist; run-findings.md has two lines (wave1-t0b, t1a).
- t4-report.md:5 (wave1) and the stop_app_test gate-plus-Roadworks test (wave3, around stop_app_test.dart:198-230) were not re-checked.
- The cause of 0 lone-leader nights and of the 142-of-300 V3 difference is not measured.
- Fixed, unverified (no device here; these need a sim re-run, not a device): the t0b `env -u SELFTEST_ONLY` fix (no red run); the t2a strategy wiring (hand edit, worker not re-run, check (g) result not reported after the change); the t2b save-rule switch in stop_app.dart:72-78 (hand edit, V2 and B checks not re-run).
- HAND-FIX lines: run.log:185-186 (t2a: stop_app.dart and night_sim.dart by hand; tests-first proof run.log:247-249, t2a-report.md exists, wave5 review exists); run.log:226-227 (t2b: stop_app.dart saveRule; tests-first proof run.log:291-293, t2b-report.md exists, wave6 review exists). Both were over the 30-line cap under the owner's one-time exception.

## Commit message — a draft

review: tune5 run, findings only

Read-only review of the tune5 run commits against the coding guidelines and review rules. No code or
document changed except this report. Findings: unused import in run_sim_v5_test.dart; hard-coded CSV
tile columns; night_sim.dart at 527 lines; Roadworks per place not wired; brokeStops has no zero case;
t2a and t2b reports still say the app stop was blocked. Owner questions listed.

## Status row

tune5 run review: done, verdict needs Claude's design; open: 8 must (night_sim split and Roadworks per place, parameter counts, CSV header, brokeStops zero case, unused import, t2 report corrections, t0b red run), 16 should, 7 could, 12 owner questions.

## Verdicts: REPORT jobs r1-r4 (docs only; wave12-wave15 reviews)

- wave12 must 1 (options 1-2 misstate B vs the app's rule) - must, fixed by r2 (Legend and options restated; V0 is the app, B is last place only).
- wave12 must 2 (stopApp listed closed at 6 parameters) - must, fixed by r2 (now marked open, 6 parameters, limit 5; tools backlog).
- wave12 should (lastPlaces never read, false) - fixed by r2; (End night, options 4-5, job ids and file names, closure status) - fixed by r3; (REPORT.md:186 closure wording, :9 citation, :163 REVIEW claim) - fixed by r4.
- wave12 could (mine.sh result in r1-report; section D header reading) - minor, not changed; the section D meaning is the CSV column name only.
- wave13/wave14 shoulds (backlog line ranges, r2-report self-check) - fixed by r4 or minor.
- wave15 must (r4-report has no A1-A6 lines) - fixed by hand (docs-only edit of r4-report.md, 9 lines: a heading plus six A-lines; part 13 corrected "six lines" to 9).
- wave15 should: stopApp body "72 lines" vs range 15-88 (74 lines) - minor; open: the report keeps "72 lines" (from the part 10 review); left for the owner's call because r4 may not change numbers.
- wave15 should: the 120-column recount. OPEN, unresolved: the review and r4 count 56 lines in 18 files with its grep; the driver's recount (`grep -E '.{121,}'` and awk length over the 30 files of tools/sim) gives 34 lines in 14 files. REPORT.md:161 and :185 carry 56/18. Max fix rounds reached; main decides which figure stands (a fix job r5 would change those two lines).
- wave10/wave11 downgrades stay as REPORT.md lists them.
- r5 settled the two figures in REPORT.md (34 lines in 14 files; stopApp function 74 lines, lines 15-88). wave16 musts 1-3 (claims 56 lines in 18 files at HEAD) - invalid: driver re-ran at the tip, three ways: `grep -c -E '.{121,}'` per file over tools/sim/*.dart (34 lines, 14 files); `awk length>120` over the 30 files (34 in 14); `git grep -cE '.{121,}' HEAD -- 'tools/sim/*.dart'` (34 in 14). The review's 56/18 does not reproduce (the only other count found is 39 in 15 when tools/sim/tables.sh is included, which is not a .dart file). Wave16 must 3 (a "drop of 22" question in r5-report.md) is a question in a job report only, minor; the stopApp 74 is confirmed by the review itself.
- Part 13, wave17 (f4): musts 0. should arrival_test.dart:305 over 120 columns - minor, REPORT.md tools backlog (joins the 120-column list). should f4-report lacks sim-test.sh and FAIL lines - minor: the full check at the end runs sim-test.sh; REPORT.md backlog notes it. should f4-report lacks Summary and A-lines - fixed by hand (Summary block added, docs only; the exemption line is in it). could (main() length; two assertions joined by &&) - minor, backlog. The "tests-first: exempt" confirmation: confirmed, the check pins already-correct simulator behaviour; the owner of the brief is the driver.
- Part 13, wave18 (r6): must "no t0b backlog bullet" - invalid: the bullet exists at REPORT.md:209 (`t0b-report.md:9`), inside the Tools backlog (heading at :180; the review read only :180-193). should "no r4 hand-fix line in run.log" - fixed: a HAND-FIX-EVENT r4 line, marked "appended late (part 13)", is now in run.log. should "Update (f3) is line 3" - fixed in r6-report.md. should "ids and run.log named against the stop line" - invalid: the lines are the ones the main session asked for; the job's stop line was too broad. could (exact quote of the t2b message) - fixed: REPORT.md now quotes "is not yet allowed to read the save rule". stopApp downgrade (6 parameters) - confirmed by main + Fable, REPORT.md Downgraded; REVIEW.md :22 carries the same verdict.

owner: wave1-t0b - the STOP row's refused command was a `SELFTEST_ONLY=x-test.sh ...` prefix copied from the t0b brief, step 2 (f959cb2d, line 9 of t0b.md: "first run `SELFTEST_ONLY=x-test.sh bash tools/tests/check-scope-test.sh` on the old file ..."); brief fixed in f40f9969. Standing owner rule Dec 2: "For issues caused by an incorrect driver brief, you may correct and continue without my intervention. Only stop and ask if you cannot come to an agreement with fable or if you both deem the risk to be high", applied by main + Fable, owner told after.
owner: t1a STOP row (07:23, a redirect/chain command): Dec 2 "Yes" to tune5-q1-msg.md (t1a rerun from the start, parked patch discarded; spec Addendum "owner: start over"), plus the standing rule from that stop: "Going forward, for writes to a temp file, you can work with fable to determine if the risk is low. If so, you can handle it with you and fable's best judgement. If you cannot device a safe path, come to me"

## Delete

- none
