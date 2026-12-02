# d4 report: system-test-plan.md old-build APK text matches the facts

## Summary

Docs-only job (tests-first: exempt, docs only). Changed only `docs/test/system-test-plan.md`.

Edited lines (matched by quoted text; no quote was missing):

- Q7 bullet near line 21: "no APK is stored anywhere today" now reads "no APK was stored anywhere before Nov 27". The "NOT kept today" and "Action, dated ... owner's word first" sentences now say the one-off rebuild is done Nov 27 (see the "Old-build APKs" row). Only the `release.yml` step for future tags stays open.
- Section 7 row near line 101: "Blocked today: no m16.3 APK is kept" now reads "Not blocked: the one-off rebuild of the m16.3 APK is done Nov 27". The "(section 7 item 10)" reference is kept.
- Item 10 near line 226: "checked: no APK is stored anywhere" and "Old Android builds are not kept today. Action by Dec 20 ..." now say done Nov 27, with only the `release.yml` APK step open. The status cell "OPEN: owner's word needed by Dec 20" now reads "OPEN: `release.yml` APK step on future tags (roadmap 3b)".
- Roadmap row 3b near line 181: last cell `[x]` changed to `[ ]`. Added "one-off rebuild done Nov 27 (Old-build APKs row); release.yml APK step not built" to the description cell.
- Q7 row near line 249: "no APK exists today ... with the owner's word" now says the one-off rebuild is done Nov 27, and only the `release.yml` step for future tags stays open.
- Open-items paragraph near line 253: "the owner's word for the Dec 20 old-build rebuild and upload" now names the `release.yml` APK step on future tags as the open item.

Checks:

- `tools/mine.sh`: RESULT ok, 0 files formatted, 0 packages analyzed, 0 packages tested (markdown only, so nothing to format or analyze). Run once after the last edit.

Notes: the roadmap row 3b description still says "(a build plus an upload: owner's word needed)" and its "Owner" and "When" cells are unchanged, because the brief only named the last cell and the added text. Those cells may now be stale and are left for the owner to decide.

## Self-check (review-rules part A)

1. Host setups: docs only; no code path changed.
2. Kept state: not applicable.
3. Combinations with other states: not applicable.
4. Stayed inside `allow:` (the plan file and this report).
5. Nothing overstepped; no other file touched.
6. Looks: not applicable.

## Hand-over

The one-off rebuild status is taken from the "Old-build APKs" row (done Nov 27). I did not verify the Nov 27 date or the release assets against GitHub or the archive folder.

## Commit message — a draft

docs: old-build APK text matches the Nov 27 rebuild

Update system-test-plan.md where it still said no m16.3 or m16.6 APK was kept
and the one-off rebuild needed the owner's word. The rebuild is done (Nov 27,
see the Old-build APKs row), so those sentences now say so. Only the
release.yml step that attaches APKs on future tags stays open. Roadmap row 3b
is unticked to match.

## Status row

Done: the stale old-build APK sentences in system-test-plan.md (Q7, section 7 item 10, the Q7 row, the open-items line) and roadmap row 3b now match the Nov 27 one-off rebuild. Open: the release.yml step that attaches APKs on future tags (not built).

## Delete

- none
