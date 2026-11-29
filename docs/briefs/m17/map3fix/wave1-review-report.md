# map3fix wave 1 review: f4 (commit 0a7f8a90)

## Summary

Verdict: needs Claude (one must: an edit outside the job's allow list).
Counts: must 1 · should 3 · could 1.
1. Undeclared edit: `city_map_view_scale_test.dart:98` is outside f4's allow list and the f4 report does not list it.
2. The f4 report's "Files changed" and self-check 4 are wrong: `city_overlay_painter_test.dart` was also changed.
3. The badge test runs only in the menu look, and the brief's "head without the badge differs" check is missing.

## Findings

- **must** packages/party_host/test/city/art/city_map_view_scale_test.dart:98 the job changed `_names` (subtracts the token count) in a file that is not in f4's allow list, and the f4 report omits it → revert it, or send it back as a brief change; the f4 report must list it.
- **should** packages/party_host/test/city/art/city_character_test.dart:126-135 the new badge test renders only with `testLook` (`tv: false`, menu look, see line 42), so no TV-look check exists (review-rules A6) → run the same loop under the TV look too, through the all-looks helper or `tv: true`.
- **should** packages/party_host/test/city/art/city_character_test.dart:126-135 the brief's item 3 asked for "the head without it differs"; the test only checks the badge pixel is opaque, so a shadow-only fill that is opaque would pass → add a render with the badge off, or compare the badge pixel to the head colour.
- **should** packages/party_host/test/city/art/city_overlay_painter_test.dart:256 the expected paragraph count uses `scene.tokens.length`, but `_paintTokens` skips tokens whose road is unknown (city_overlay_painter.dart:121), so a skipped token and a missing paragraph cancel out → count the painted tokens, or assert the scene has no unknown road in `_fourPlayers`.
- **could** packages/party_host/test/city/art/city_character_test.dart:133 the failure reason hard-codes "(124, 147)", which repeats the computed value and goes stale if `cityBadgeOffsetShare` changes → build the text from `badgeCentre`.

## Decisions to confirm

- The badge is drawn on every seat at the same size. At the smallest token (`cityMinTokenDiameterDp` 24.0, city_map_view.dart:21, so head radius 12 dp) the badge radius is 4.8 dp and the digit font is 4.8 dp (city_character.dart:137-146). Readability is unproven; the brief said to keep the share and font, so this needs an owner's call (the f4 report raised it as question 1).
- The new test sits in `city_character_test.dart`, which the brief's allow list permits, but guidelines §9 says new tests go in a new file. The brief and the guideline disagree; per §11 this should have been stopped and reported, not decided.
- The name-count tests were changed by the runner by hand (run.log: "HAND-FIX f4: 6 lines changed"), which is how the out-of-allow edit got in. It is not in the f4 report.

## Could not check

- The failing-first claim: the report says `mine.sh` failed on the base code for seats 0-5. No run output is in the repo (`run-findings.md` does not exist, and run.log has no f4 test result), so I could not confirm it.
- "6 tests pass in packages/party_host": not run, since this is a read-only review.
- The shadow alpha at the badge centre (0.4 per the report) was checked by arithmetic only, from the shadow sizes in the code.
- Whether other city tests (city_marks_test.dart, city_map_view_test.dart) still pass with the badge on every seat: I read no assertion in them that counts drawn paragraphs or pixels, but did not run them.

## Commit message — a draft

```
docs: review of map3fix wave 1 (f4)

Read-only review of the f4 number-badge commit against the guidelines,
the review rules and its brief. Findings in the report: one must (an
edit outside the allow list in city_map_view_scale_test.dart), three
should (badge test under one look only, no head-without-badge check,
paragraph count that uses tokens instead of painted tokens) and one
could. No code changed.
```

## Status row

- map3fix wave 1 review (f4): done (report written; verdict needs Claude). Open: revert or approve the out-of-allow edit in `city_map_view_scale_test.dart:98`; add the TV-look and head-without-badge checks; fix the token count in `city_overlay_painter_test.dart:256`; decide badge readability at the 12 dp head.

## Delete

- none
