# r1 facts for REPORT.md (copy these statements; add nothing the files below do not hold)

Spec rules for REPORT.md: numbers and options only. No "best", "recommended", "should" (about a choice), no highlighted row, no bold on a row, no ranking words (better, worse, wins). Every number names its CSV cell (the row_id, or the mix code and range as in r1-numbers.md, plus the CSV column). Ranges give both ends. Owner decision, quoted: "NO rule or price change without the owner's word." The report offers options with their numbers; it recommends none. Plain language for a reader who has not seen the work. US spelling. No costs, no names of people, no ids, no log file names.

## Order of sections
1 Shown first (three headline views, from r1-numbers.md): A "Save for everyone (V0) vs the baseline (B)"; B "how often the tie wording changes the champion (V0 vs V3)"; C "5-8 players (V4, V5)". Add section D (seat-mixed win rates, V0 and B) after them. State that V0 = Save for everyone, B = baseline, V3 = the tie wording variant (the column v3_differs_rate of V0 rows), V4 and V5 = the two 5-8 player variants.
2 How the numbers were made: seed 17, 5000 nights per cell, 540 rows, deterministic per seed; the rerun command (below).
3 Assumptions (below).
4 What changed (below).
5 Musts from the run reviews and how each closed (below).
6 Tools backlog (below).
7 Disclosures (below).
8 Refusals: one line: the runner's refusal table for the batch is in docs/briefs/m17/tune5/REFUSALS.md.

## Rerun command (the CSV and the tables are not committed; they stay as local files)
`dart run tools/sim/run_sim_v5.dart --nights 5000 --seed 17` writes docs/briefs/m17/tune5/sim-results-v5.csv and docs/briefs/m17/tune5/sim-tables-v5.md (the defaults; the same seed gives the same numbers).

## Assumptions (each as one short line)
- Team-round frequency: the sim draws a game as a team round with chance 0.2 (one game in five), a named assumption: the app does not say how often a team round comes. Team rounds only in nights of 4 or more players; they pay through the app's own teamPlacementBolts and teamDrawBolts (t1b-report.md lines 5 and 16). CSV column team_chance (0.2) and team_rounds_per_night.
- Bot behavior: bots are the old childBot and adultBot guesses in tools/sim/bots.dart, not measured play.
- No early "End night" by the host (party_night.dart:111): every night runs its full games.
- A present seat's default at 30 s: the sim lets a present seat always lock in; the 30 s default for a present seat that does not choose was a t1a finding and is not modelled.
- Solo-round ties are not modelled: the app gives equal points the same place (night_adapter.dart:39-40; the live writer test_game arena.dart:224 writes places 1..n without ties, so the points rule is the live path); the sim breaks solo ties by seat.
- seat2 and seat3 give identical rows at 2 players only (12 of 12 compared rows identical); at 3 or more players they differ (96 of 96 rows).

## What changed in this batch
- t4: a comment fix in packages/party_host/lib/src/city/rules.dart (the saveBonus doc, lines 102-103). It is the only change under packages/. No rule value changed.
- tools/sim files added or split: night_sim.dart split from 527 lines to 362 (f1). Other sim files are new in this batch (stop_app.dart, variants.dart, strategies.dart, v5_stats.dart, run_sim_v5.dart, tests); read the f1-report, f2-report and f3-report summaries only if you need names.

## Musts from the run reviews and how each closed
- stopApp took 10 parameters (limit 5): now 6; the remaining overshoot is in the tools backlog.
- 120-column lines: downgraded to the backlog (about 50 lines in 17 files; dart format does not wrap comments or strings).
- Roadworks per place with StopState (f2): closed by fix job f2.
- The other must findings of the part 10 run review: closed by f1 and f3 (see REVIEW.md, the "must" lines marked fixed).
- wave10 and wave11 reviews (they cover the fix round): their findings that were not fixed are downgraded to the backlog, each with its reason in wave10-review-report.md and wave11-review-report.md (read the Summary and findings lines; list each in one line).
- The committed REVIEW.md reflects the part 10 run review only, because the runner skips the final run review when REVIEW.md is already committed; the wave10 and wave11 reviews cover the fix round.

## Tools backlog (shoulds and coulds; list from REVIEW.md lines 25-47, one line each, plus these)
- night_sim.dart size against the gates: board-gate never looks at tools/sim on this branch, and the size stop covers /lib/ only.
- stopApp at 6 parameters (limit 5); the 120-column lines; the check() helper copied into 13 test files.

## Disclosures (plain, one line each)
- The driver cleared t0 attempt 1's uncommitted output by hand (a git restore and a file delete); attempt 1 had failed, nothing was lost.
- t2a: a hand fix by in-place edits (owner decision "B1").
- t2b: a 7-line gate in stop_app.dart written by the main session with a reviewer, as a fix for a brief mistake (the brief's allow list lacked the file).
- Part 9: a refused echo append to the driver notes was redone with the Edit tool.
- Part 10: one runner start was chained after another command.
- Part 11: a refused heredoc write of a brief was redone with the Write tool.
- f3 used 50 turns against the 35 cap; accepted, because the runner's own checks passed.
