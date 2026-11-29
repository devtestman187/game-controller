# Wave 3 review: f8 (lamp geometry and Plaza check)

## Summary
Verdict: needs Claude.
Counts: 1 must, 1 should, 2 could.
- The Plaza-tile test (step 1) is still open and the existing assertion cannot fail: its probe sits inside the phone name pill (f8's own pill numbers), so 6 built and 5 built read the same pixel either way.
- f8-report.md does not answer any of the six part-A self-check lines.
- The clearance test checks only the TV and tablet pill frames, never the phone's pill (not verified by geometry).

## Findings
- **must** packages/party_host/test/city/art/city_overlay_painter_test.dart:278-282 The probe is the cog-hill tile centre plus 8 px, which is (480, 238) by f8's numbers, and that point lies inside the phone pill (x 359.4-600.6, y 210.7-241.3), so both renders read the pill's paper and the assertion passes even with the Plaza drawn as built → Probe a point outside every phone pill rect (or count tile fills on a recording canvas as f8 suggests) and check it fails on a 6-built variant before passing on 5-built.
- **should** docs/briefs/m17/map3fix/f8-report.md:1-35 The report has no answer to part-A rules A1 to A6 (host setups, kept state, combinations, folder, stop, looks), and rule A says "not affected" must be written → Add one line per A rule to the report, e.g. "A1: not affected, the painter is shared by every host; test: city_props_test.dart keeps the lamp clear".
- **could** packages/party_host/test/city/art/city_props_test.dart:139-141 The clearance test takes `phone: false` pills only, so the lamp is never checked against the phone's single Plaza pill (`cityNamePillRects(stage, phone: true, …)`); geometry not verified → Loop over `phone: true` as well, or say in the report why the phone pill cannot meet a lamp.
- **could** docs/briefs/m17/map3fix/f8-report.md:8 "unchanged (net)" is unclear; git shows the painter test has no diff from the base commit → Write "unchanged" only.

## Decisions to confirm
- The brief asks the Plaza probe to "differ" between 6 and 5 built, but lib draws the Plaza as 5 built, so the assertion must be equal; f8 proposed equal, which is correct, but the brief text is wrong (Claude to confirm).
- f8 committed a partial job: step 1 is open and the commit says so; the owner should decide whether to ship that or hold it until step 1 is done.
- `cityLampSpec` is a public record literal (not a class), so its field names are the only API; a record keeps one value and needs no new type (accepted, for the owner to confirm the style).

## Could not check
- The "fails at 0.9" proof (2 failures on TV and tablet) was not re-run; no test run was made in this review.
- Whether the probe pixel values f8 quotes (0x211a58, 0xfff6e3) are right; they come from a run I did not repeat.
- Whether a probe outside the pill exists on the TV frame: f8 measured only the menu/TV look at 960x540.
- run-findings.md:2 says f8's report has no Summary block in its first 40 lines; I did not judge whether that block is required for worker reports.

## Commit message — a draft
review: wave 3 (f8) findings only

Review of f8 against its brief and the review rules: the Plaza-tile test
(step 1) is still open, and its existing assertion passes on any build
state. No code or test changed in this review; findings are in
wave3-review-report.md.

## Status row
f8 reviewed: lamp geometry shared (cityLampSpec) and proved at 0.9; open: the Plaza-tile test still cannot fail (must), part-A lines missing from the report.

## Delete
- none
