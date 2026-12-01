# remoteshop1a2 wave 1 review: k3

## Summary

Verdict: small fixes
Counts: must 1 · should 4 · could 5
1. night_director_level_test.dart:127 is over 120 columns, so dart format fails; k3-report.md:9 says format was applied.
2. Brief item 3(h) is not done: no check that the scoreboard's "Next:" caption shows the new text (night_director_level_test.dart:52).
3. night_director_test.dart:47 and :135 still say "steady" in their names but now assert levelChanged.

## Findings

- **must** packages/party_host/test/night_director_level_test.dart:127 The `_pickOrFail(...)` call is 121+ columns, so dart format at 120 columns fails on the committed file, while k3-report.md:9 says format was applied. → Wrap the call the way dart format does and re-run `tools/mine.sh`.
- **should** packages/party_host/test/night_director_level_test.dart:52 Brief item 3(h) is not done: the check is a pure string test of `NightText.nextGame(...)`, but the screen builds the caption from `directorReasonPhrase` (packages/party_host/lib/src/ui/night_scoreboard_screen.dart:250-253), so nothing proves the screen shows the new text. → Add a `testWidgets` in the new file that reuses the director-picks harness of packages/party_host/test/night_next_footer_test.dart:60 and expects "Next: ..., a different level this time" for a levelChanged pick; "footer test not in allow" does not excuse it, because the brief says to add the check to the new file.
- **should** packages/party_host/test/night_director_test.dart:47 The test name says "a steady table picks ..." but line 53 asserts `DirectorReason.levelChanged`. → Rename it so it does not say steady (for example, "...picks the easier variant, a different level").
- **should** packages/party_host/test/night_director_test.dart:135 The name "a table of one player is steady, not close" but line 141 asserts `DirectorReason.levelChanged`. → Rename it so it says a solo table moves to another level on the tie.
- **should** docs/briefs/m17/remoteshop1a2/k3-report.md:30 The tests-first evidence is a compile error ("Member not found: 'levelChanged'"), not failing assertions, so the report does not show that tests 7-10 fail on the unchanged lib, which the brief asked for ("the level-change tests must FAIL; paste the real output"). → Run the new file on the unchanged lib with a temporary enum value so each level test fails on its own assertion, and paste that output.
- **could** docs/briefs/m17/remoteshop1a2/k3-report.md:42 "The file's 17 tests:" but the list has 14 items, and line 11 says 14. → Change 17 to 14.
- **could** packages/party_host/lib/src/night/night_director.dart:11 The steady doc ends "...or it is close but the tier cannot rise (...), and the pick is at the last round's tier": the tier condition can be read as applying to the last alternative only. → Reword so the tier condition covers all three cases, for example "...; the pick is at the last round's tier (any other tier is levelChanged)".
- **could** packages/party_host/test/night_director_level_test.dart:47 The scenario (same pool, totals [10, 6], expects steady) repeats packages/party_host/test/night_director_test.dart:43-46, and the facts test at line 99 repeats the steady facts in packages/party_host/test/night_how_to_reason_test.dart:43. → Drop the repeats, keeping the caption checks.
- **could** docs/briefs/m17/map3/city-map-spec.md:21 The district list still says "Candy Harbour" after the label rename. → Claude decides whether the spec follows the new label; the brief did not ask for docs.
- **could** docs/code-health.md:366 says "Director not wired: nightNextVariantProvider is still null", but packages/party_host/lib/src/night/night_variant.dart:8 now wires it to nightPickProvider, which calls the director (night_pick_provider.dart:77). → Claude updates the entry when the B8 item is next touched; the job did not touch this doc.

## Decisions to confirm

- The facts value of a steady-at-another-tier round changes from `steady` to `levelChanged` (k3-report.md:71). Production builds NightFlowController without onEvent (packages/party_host/lib/src/night/night_flow_provider.dart:37), so nothing reads it today; but packages/party_host/lib/src/night/night_director.dart:6 says the saved night will carry these codes, so the change becomes stored data later. Confirm before the save format exists.
- The brief's stop rule says no stat, event or export value may change; the facts change is covered only by the driver's decision in brief item 1. Confirm the owner agrees.
- Two existing expectations moved from steady to levelChanged (night_director_test.dart:53 and :141). The variants are unchanged. The brief's rule implies the edit, but does not name it as a permitted test change.
- A solo table whose tie goes to another tier now reports levelChanged (night_director_test.dart:141; level test line 88). This follows from "same rule, tier compared"; confirm.

## Could not check

- The test and analyze results (147 OK, analyze clean) were not run; this job is read-only. The eight-pick literals in night_director_level_test.dart:140-164 were not recomputed.
- docs/briefs/m17/remoteshop1a2/run-findings.md does not exist, so there are no "passes on the old code" entries to check.
- Footer look: NightNextText was not read. The `height` search found nothing in night_scoreboard_screen.dart only.
- Two lines over 120 columns that predate the job, night_director.dart:135 and night_director_test.dart:127, are outside the job's diff and are not counted.

## Commit message — a draft: a subject line under 72 characters, a blank line, then at most 8 lines on what changed and why.

```
docs: wave 1 review of remoteshop1a2 k3 (findings only)

Review of k3 against the coding guidelines, the review rules and its brief.
Findings: one must (a line over 120 columns in the new level test), four
should (the scoreboard Next: caption is not tested in a widget test; two
director test names still say steady for a level change; the tests-first
evidence is a compile error, not failing assertions) and five could.
Only this report changed; the fixes are for Claude or a later job.
```

## Status row — one line for the milestone's STATUS.md: what is now done, and what is open.

k3 reviewed (wave 1): done as a review, verdict small fixes. Open: the over-120-column line in night_director_level_test.dart:127, the Next: caption widget check (brief 3h), two director test names that say steady, and per-test failing output for the tests-first step.

## Delete

- none
