# citynight1 wave5 review (f5)

## Summary

Verdict: small fixes
Counts: must 0 · should 2 · could 2
1. The guard's stated reason, "never prices below its owners", is not what it enforces; a late-join night is priced below its owners by design, and the report, commit draft and test name repeat the claim.
2. f5-report.md has no part A self-check (every host setup, kept state, combinations, folder, stop, looks), which review-rules.md A requires.
3. The new guard is safe for every night the code writes: owners only grow (`lateJoin`), so `startPlayers <= owners.length` always holds for a real save; the 1..8 range holds because the owners check caps owners at 8.

## Findings

- **should** packages/party_host/lib/src/city/city_night_test.dart:380 The test name says a start count above the owners "so the night never prices below its owners", but 8 > 2 prices above, not below, and the guard does not prevent pricing below owners (`startPlayers` 1 with 5 owners is accepted, by design) → rename the test to say why the save is damaged (a start count above the owners cannot come from the code), and drop the pricing claim.
- **should** docs/briefs/m17/citynight1/f5-report.md:5 The Summary says the guard means a damaged save "can no longer price below its owners", which the code does not do (see the test name above; the commit draft at lines 45-46 repeats it) → restate the reason as "a start count above the owners cannot come from the code" in the report and the commit draft.
- **should** docs/briefs/m17/citynight1/f5-report.md:27 The report has no part A self-check: no line for host setups (TV, PC, Play on this phone, Show on this device, joined phone, one build older), kept state, combination with pause/host away/Get ready/drop/results/leave, folder, stop, or looks → answer each in one line with its test, or "not affected" with the reason (the guard is pure save parsing; no host, screen or timer is involved).
- **could** packages/party_host/test/city/city_night_test.dart:374 The 9-player test is named "as a night holds at most 8 players", but it is rejected by the owners bound (9 > 2), not by the 8-player cap → rename to say it is above the owners, so the test name gives the real reason.
- **could** packages/party_host/lib/src/city/city_night.dart:40 Line 40 is 121 columns and sits in a file this job touched (not in its diff; pre-existing) → wrap it when the file is next edited, or leave it to the formatter if the formatter accepts it (see Could not check).

## Decisions to confirm

- New tests went into the existing `city_night_test.dart` because f5.md names it. The worker rules say new tests go in a new file. The worker flagged the conflict and followed the brief; Claude to confirm which rule wins for this job.
- The guard is `startPlayers <= owners.length`, not `<= 8` written out. The 8 bound is implied by the owners check (`corners.length * 2`); f5.md asked for "at most 8". Acceptable, but say if you want the line spelled out.
- f5.md line 9 gives "never prices below its owners" as the reason for the guard. That reason does not hold (see Findings); the guard's real effect is rejecting a start count the code never writes.

## Could not check

- Tests were not re-run and `dart analyze` was not run here; the test results (57 pass, format, analyze) are the worker's claim.
- "Passes on the old code": the 0 and 9 cases are checked by reading (`forNight` → `forPlayers` throws `ArgumentError` below 1 or above 8). The 8-with-2-owners case, which the report says restores on the old code, was not confirmed by running or by reading `tokensFromJson`.
- "Tests written first": the job is one commit, so the order cannot be seen.
- Whether `dart format` accepts city_night.dart:40 at 120 columns (it is 121 by grep).
- run-findings.md has one line, about f2, with nothing about f5.
- Save-side claims (`CityNightSave.load` clears a corrupt or finished save) were read in city_night_save.dart:22-32, not run.

## Commit message — a draft: a subject line under 72 characters, a blank line, then at most 8 lines on what changed and why.

docs: wave5 review of citynight1 f5

Review only: no code changed. Findings: the startPlayers guard's stated
reason ("never prices below its owners") is not what the code enforces;
the f5 report has no part A self-check; two test names give the wrong reason.
Open for Claude: the f5 fixes and the test-file choice.

## Status row — one line for the milestone's STATUS.md: what is now done, and what is open.

citynight1 wave5 review (f5): done — 0 must, 2 should, 2 could; open: fix the guard's rationale in report and test names, add the part A self-check to f5-report.md, decide the test file (new file or city_night_test.dart).

## Delete

- none
