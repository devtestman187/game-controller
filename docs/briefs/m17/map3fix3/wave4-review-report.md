# Wave 4 review (f1, anchors1)

## Summary
small fixes
Counts: must 1 · should 4 · could 3
1. Neither report answers the review-rules part A self-check (anchors1-report.md:1, f1-report.md:1).
2. The generator test "GATE_ANCHORS_WRITE=1 regenerates…" passes with no assertion on every normal run (gate_anchor_search_test.dart:312).
3. The 6-unit drop check checks the test's own formula, not the art (city_gate_test.dart:408).

## Findings
- **must** docs/briefs/m17/map3fix3/anchors1-report.md:1 The report has no review-rules part A self-check (six one-line answers, each with its test), which guidelines §11 requires → add the section, answering each item with its test or "not affected".
- **must** docs/briefs/m17/map3fix3/f1-report.md:1 The report has no review-rules part A self-check either → add the same six lines with their tests.
- **should** packages/party_host/test/city/art/gate_anchor_search_test.dart:312 The test named "GATE_ANCHORS_WRITE=1 regenerates the anchor table and its listing" returns at once unless the env is set, so it passes in every normal run without asserting anything → make the generator a separate entry point, or drop the no-op test.
- **should** packages/party_host/test/city/art/city_gate_test.dart:408 The check "the free end drops at least 6 units" tests `drop`, which is computed from the test's own mirror constants (lines 62–77, 401), not from city_gate_art.dart, so it cannot fail for the drop bug → read the drop from the art (or probe at the 6-unit minimum below the free end's far edge) so a width-based drop fails.
- **should** packages/party_host/test/city/art/gate_anchor_search_test.dart:314 With GATE_ANCHORS_WRITE set, the generator overwrites docs/briefs/m17/map3fix3/anchors1-report.md (path set at line 65), erasing the job's own report; the report admits this (its Questions 2) → write the listing to a separate file or to stdout.
- **should** packages/party_host/test/city/art/gate_anchor_search_test.dart:239 The split branch (phone-only anchor, standard column searched on TV and tablet only) is never reached by the committed table (no entry over 260 has a nearer phone-only anchor, per the report), and no test covers it → add a test for the split rule, or state it as an untested decision in the report.
- **could** packages/party_host/test/city/art/gate_anchor_search_test.dart:173 `_Obstacles` declares its fields after the constructor that fills them → move the three fields above the constructor.
- **could** packages/party_host/test/city/art/gate_anchor_search_test.dart:47 `_gateArtBox` and `_hudRooms` are hand-copied art and spec numbers with no source line; if the art moves, the table goes stale with no failing test → derive the pole box from `cityGateSignPoints` and cite the spec line for the rooms.
- **could** packages/party_host/test/city/art/city_gate_test.dart:39 The comment says "fill colour" although the f1 report claims US spelling is done in the gate test → change to "color" (`colourGap` is a shared helper and may stay).

## Decisions to confirm
- anchors1, search test :152–153: the gate tile's own head is kept clear too. This departs from brief item (a) and changed cog-hill 1; the report's Deviation section lists it, so confirm it.
- anchors1, search test :82: pixel ratios are 0.6665 and 0.3335, not the brief's 0.667 and 0.333. Listed in the report; harmless, confirm.
- anchors1, search test :239: the standard column for a split entry uses TV and tablet frames only. This is not in the report's decisions, and no entry reaches it.
- anchors1: pill widths come from the test environment's text measurement (report: Ahem). No test compares them with the game's font, so legality may differ on device; the report's "safe side" claim is not shown.
- f1, city_gate_test.dart: a probe below the free end was dropped because it hit water (f1-report.md Notes). The removed check is in no test now; confirm that was intended.

## Could not check
- The checks the reports claim (`tools/mine.sh`: "12 tests", analyze, format) were not run here. run.log:15:35:00 says the combined check was run, but shows no pass or fail for party_host.
- Whether the committed table equals a fresh regeneration; the search was not re-run.
- The cog-hill 1 anchor before the wave, (-280, -70) in the report; it is not in the git history of this range.
- The spec rooms at E:/AI/m17-scoping/city-map-spec.md:16-20 and docs/briefs/templates/COMMON.md were not read (outside the review's read list, or not needed for the findings above).
- Review-rules A6 (every look): the gate tests draw only the TV look (`ToyLook.build(tv: true)`); whether the gate pill appears on the menu look was not checked.

## Commit message
none — review job, no commit.

## Status row
wave4 review: f1 and anchors1 reviewed; open: two self-checks missing, the no-op generator test, the drop check that does not read the art, and the report overwrite.

## Delete
- none
