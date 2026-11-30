## Summary

Verdict: **needs Claude**. Counts: 3 must, 9 should, 8 could.

- Three must: the 60 s wire window in the phone test (guidelines §2 "longer timeouts to make a race go away"), a 125-column line in the phone test, and no part-A self-check in the s4next report.
- Top three: `phone_host_night_test.dart:23` (60 s window, reported as a workaround), `s4next-report.md:1` (no self-check), `next_start_vote_test.dart:43` (the "WebSocket votes count 0" BUG is not separated from the test closing the vote before the votes arrive).
- All three new files are formatted (`dart format --output=none`: 0 changed). Every new test is skipped except one (`next_start_vote_test.dart:114`), so no test in the wave shows a failure without its fix.
- Skips labelled BUG rest on causes the reports call unproven (harness or app).

## Findings

- **must** packages/party_host/test/systest/phone_host_night_test.dart:23 `_wireLimit` is 60 s, used at lines 37, 39, 51, 54, 56, a longer timeout than the rig's 10 s to get past a late pick (guidelines §2 "Timing fixes" is a rejected diff) → use the rig's default wait, keep the skip, and report the race; do not widen the window.
- **must** packages/party_host/test/systest/phone_host_night_test.dart:59 the comment is 125 columns (limit 120; dart format does not wrap comments) → wrap it to 120.
- **must** docs/briefs/m17/cityS1/s4next-report.md:1 no `## Self-check (review-rules part A)` section; review-rules A requires one line per item with its test, and none is given → add the six lines.
- **should** packages/party_host/test/systest/next_start_vote_test.dart:43 `_vote` sends the votes, elapses a fixed 2 s, and `_expectCounted` (line 52) closes the vote at once through `takeResult` (night_vote.dart:173-178), so the 0-vote BUG may be the test closing the vote early → wait until the host holds two votes (as phone_host_night_test.dart:39 does) before `startNow`, then decide the BUG label.
- **should** packages/party_host/test/systest/tv_host_night_test.dart:94 the skip reads `BUG:` but s2tv-report.md:25 and :34 say the cause is not established and may be the harness → owner decides whether the label stays; if not, name it as a suspected harness limit.
- **should** packages/party_host/test/systest/tv_host_night_test.dart:65 the expect passes when the gate and the rival's token are both null → add `isNotNull` on `night.board.gate` before comparing roadIds.
- **should** packages/party_host/test/systest/phone_host_night_test.dart:21 the comment says a pick "took over 5 s of clock", the skip at :60 says "over 50 s", and s1phone-report.md:29 gives 11.7 s and 50.8 s real time → make the comment and skip text state one unit and the same figures.
- **should** packages/party_host/test/systest/phone_host_night_test.dart:70 `_nightTest` is about 70 lines (guidelines: functions about 40) → split by round (a helper per stop).
- **should** packages/party_host/test/systest/phone_host_night_test.dart:27 `_lockPhones` and :44 `_gatePickByWire` copy `CityRig.finishStop` (city_rig.dart:157-181) and `gatePick` (city_rig.dart:197-213) → ask Claude for a wait-limit parameter on CityRig in a later brief; until then keep the copies identical to the rig.
- **should** docs/briefs/m17/cityS1/s1phone-report.md:10 the group-level skip, the 60 s window (:20, :66) and the choice to skip both looks together are decisions with no "Decisions" section → add that section.
- **should** docs/briefs/m17/cityS1/s2tv-report.md:7 "The checks written (they ran up to the point the picks got lost)" but the committed tests are skipped (tv_host_night_test.dart:100) and the run is not in the diff; s2tv-report.md:9 also says the test was not run twice, which brief step 2 requires → say the checks ran only in a scratch run, or drop the claim.
- **should** packages/party_host/test/systest/next_start_vote_test.dart:114 this is the only live test in the wave and it does not touch the vote; run.log:45-47 records all three new files as "passes on the old code, exempt", but the three skipped files prove nothing, so the wave has no live check of the vote over the wire → state this in the report and ask Claude whether a live check is wanted.
- **could** packages/party_host/test/systest/tv_host_night_test.dart:33 `_wholeNight` is about 58 lines (guideline about 40) → move the per-stop checks (lines 51-78) into a helper.
- **could** packages/party_host/test/systest/tv_host_night_test.dart:62 `phones - 1 < ChoicesMessage.maxCards ? … : …` → `min(phones - 1, ChoicesMessage.maxCards)` from dart:math.
- **could** packages/party_host/test/systest/phone_host_night_test.dart:111 game numbers 4 and 5 are bare (`placeBolts(1, 4)`, `finishStop(4, …)`, `placeBolts(3, 5)` at :115) while `_nightRounds` is used at :115 for the others → use named constants.
- **could** packages/party_host/test/systest/phone_host_night_test.dart:90 `game: 'puzzle'` is a literal game id in a test → use the rig's or the game's constant if one exists.
- **could** packages/party_host/test/systest/phone_host_night_test.dart:32 the build rule (`bolts >= cost && tilesLeft > 0`) repeats city_rig.dart:161 → take it from the rig when the wait-limit change (above) is made.
- **could** packages/party_host/test/systest/next_start_vote_test.dart:36 `_runVote` returns a one-field record only to wrap a Future → return `Future<void>`.
- **could** packages/party_host/test/systest/next_start_vote_test.dart:59 `main` is about 76 lines (guideline about 40) → move the four bodies into named helpers.
- **could** docs/briefs/m17/cityS1/s4next-report.md:1 no Summary block (run.log:53 and run-findings.md:2 already flag it) → add one.

## Decisions to confirm

- The 60 s wire window (phone test :23): a longer timeout to get past a race; it is the rule's named example of a rejected fix. Owner to decide: keep the skip with the 10 s rig default, or report the race and stop.
- The `BUG` label on three skips (tv :94, phone :63, next_start :18/:31): the reports say the cause may be the harness (fake clock against a real socket). Owner 4A says a skip is for a real app bug; confirm the label or rename it.
- Two different symptoms with one likely cause: s2tv-report.md:30-33 says picks never arrive and waiting makes it worse; s1phone-report.md:29-33 says picks arrive after 12 to 51 s real time. One common check (the harness's 40 ms real per 50 ms clock step, systest_support.dart:122-136) would settle both.
- The vote tests (next_start :31-133) are the only coverage of Start now with the vote over the wire, and they are all skipped; confirm this is accepted for the wave.

## Could not check

- Nothing was run beyond `dart format --output=none`; the three new files are skipped, so their checks (and the one-mutation claims in s2tv-report.md:19 and s1phone-report.md:40-43) cannot be shown to fail.
- Whether the timing instrumentation in s1phone ("with timers in the test") and the scratch test in s4next ("since removed") left anything behind is not visible in the committed diff; I did not check the working tree.
- Whether each BUG cause is in the app or in the harness: needs the connection logs (`HostConnection._handle`) that the reports say were not taken.
- `dart analyze` on the three files was not run (read-only review).
- No doc was touched by the wave beyond the reports, so the docs check (§5) has nothing to compare.
