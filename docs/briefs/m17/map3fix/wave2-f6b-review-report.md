# map3fix wave2-f6b review: district lamps clear of the name pills

## Summary

Verdict: small fixes
Counts: must 1, should 1, could 0
1. The clearance test checks a copy of the lamp geometry, not the painted lamp, so it still passes with the production pole at 0.9 (the worker's "fails on 0.9" needed the test copy edited too).
2. The colour test's roof sample was moved for all four districts to make it pass after the lamp change; the brief did not ask for that.
3. Cog Hill's pill now sits 160 units right of the lamp it was centred on (x 960 → 1120); this is what the brief asked for, but its position relative to the district is not measured.

## Findings

- **must** packages/party_host/test/city/art/city_props_test.dart:29 The clearance test uses its own `_lampHeightTiles = 0.5`, `_lampPoleUnits` and `_lampDiscUnits` (lines 29-31, used at 136 and 154) instead of the values the painter uses (city_props.dart:46-48, drawn at 163-171), so with the production pole back at 0.9 the test still passes; the report's "fails on 0.9" was only shown by editing both copies → expose the lamp's top and pole/disc sizes from city_props.dart as one public value used by both the painter and the test, then run it with production at 0.9 and record that it fails.
- **should** packages/party_host/test/city/art/city_props_test.dart:118 The existing colour test's roof sample moved from (gx+1.6, gy+1.5) to (gx+1.3, gy+1.8) for all four districts, not just the one the lamp covers, and the report lists it under Changes, not Decisions → keep the change only if the old point lies under the lamp disc for that district, and name it as a decision in the brief's record; the expected colour and tolerance must stay as they are.

## Decisions to confirm

- Cog Hill pill centre x 1120 (city_marks.dart:58): the brief asked for a sideways move, and the worker chose 1120 from Ahem metrics (about 244 units wide). The label now sits well right of the lamp; whether it still reads as Cog Hill's over its block (city_grid.dart:85, gx 0, gy 0) was not checked.
- Lamp pole 0.5 tile for all four districts (city_props.dart:46): from the brief; Pepper Park was already clear.
- Roof sample moved for all four districts (city_props_test.dart:118): not in the brief; see the should finding.
- The phone test (city_props_test.dart:172) asserts only the count of pills (one, the Plaza), not their positions.

## Could not check

- Tests were not run (read-only job): the worker's "104 tests pass" and the 0.9 failure are unverified here.
- Pill widths: the 244-unit Ahem estimate and the 7 px disc-vs-sample figure (6.7 px from the centre) come from the worker's own arithmetic; not measured.
- No entry for f6b in docs/briefs/m17/map3fix/run-findings.md (grep for f6b, city_props, city_marks found none).
- No doc in docs/ (outside briefs) mentions the lamp height or the Cog Hill pill position, so no doc is out of date.

## Commit message — a draft

No commit: this review changes only its report.

## Status row

map3fix wave2-f6b review: small fixes. Open: lamp-geometry test copies production values (must); roof sample move for all four districts to confirm (should); Cog Hill pill position not measured; tests not run here.

## Delete

- none
