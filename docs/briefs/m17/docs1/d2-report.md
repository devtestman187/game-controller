# d2 report: device-checklist.md, rows D12-D32

## Summary

- Changed: `docs/test/device-checklist.md` only. Added rows D12-D32 after D11 (same 7 columns, Runs and Build tested left empty). Added one "When rows run" trigger row, "Open device checks from m17.1-m17.5 (whenever device checks are done; nothing needed now)" with rows D12-D32. Rows D1-D11 and the other trigger rows are unchanged.
- Steps and Pass cells for D12-D18 and D20, D24 quote the wording of STATUS.md:164-167 ("Fixed, unverified (device check)" lines). Quotes are the relevant phrase, not the whole line.
- D19, D21-D23 read "not specified (source: gap-audit item N)" as the brief's format requires. I did not read the gap-audit file, so their details come only from the brief's Check text.
- D25-D32 read the brief's exact text, "not specified (source: gap-audit section C, not run anywhere)". That text names a section, not an item number, so it does not match the item-number format. See question 1.
- Device column: a value only where the source line names a device (TV, host phone, TV and phone); otherwise "not specified".
- Checks: `tools/mine.sh` ran once, after the last edit: "RESULT: ok: 0 file(s) formatted, 0 package(s) analyzed, 0 package(s) tested". This is a docs-only change, so there was nothing to format, analyze or test.
- Tests-first: exempt (docs only).

## Self-check (review-rules part A)

1. Host setups: not applicable (docs-only edit; no code path changed).
2. Kept state: not applicable.
3. Combinations with pause, away, dropped link, etc.: not applicable.
4. Stayed inside allow: `docs/test/device-checklist.md` and this report only.
5. Stops: none needed.
6. Looks: not applicable (no UI change).

## Decisions

- Runs column left empty for D12-D32, as the brief says ("Runs and Build tested empty"). D1-D11 fill Runs with a trigger; the new trigger row covers D12-D32 instead.
- Steps and Pass for D12-D18 and D20 use the same quoted phrase. The source gives no separate pass criterion, so I did not invent one.
- D17's Check keeps the brief's "Roadworks card on a landscape phone"; the source line only says "landscape cards", so the Device column says "Host phone" and not a landscape phone.
- D24 Steps/Pass quote omits the middle clauses ("the map plays only its own music; a phone joined to a screen stays awake"), which are covered by D19 and D20.

## Questions

1. D25-D32 use "not specified (source: gap-audit section C, not run anywhere)" (the brief's exact text) rather than the item-number format. Should they cite gap-audit item numbers instead?
2. "Runs and Build tested empty like D1-D11": D1-D11 fill Runs. Confirm Runs should be empty for D12-D32.
3. The gap-audit file was not read (no tool budget spent on it). The gap-audit item text for D19, D21-D23 would confirm their Check wording.

## Suggestions

- Once the gap-audit items are read, replace the "not specified" cells for D19, D21-D23 with the item's wording if it gives steps or a device.

## Commit message — a draft

docs(test): add device checks D12-D32 from m17.1-m17.5 status

Add rows D12-D32 to the owner device checklist for the fixed-but-unverified
items in STATUS.md (m17.1-m17.5). Each Steps and Pass cell quotes its status
line or reads "not specified" with its gap-audit source. Add a trigger row so
the new rows are run when device checks are next done. Docs only; no code
changes.

## Status row

device-checklist.md: D12-D32 added with a trigger row (done); the gap-audit steps for D19, D21-D23 and D25-D32 are open, and the device checks themselves are not run.

## Delete

- none

## Hand-over

- Files changed: `docs/test/device-checklist.md` (new rows D12-D32 and one trigger row); `docs/briefs/m17/docs1/d2-report.md` (this report).
- Open: questions 1-3 above.
