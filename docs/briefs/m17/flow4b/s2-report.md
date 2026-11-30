# flow4b s2 — Escape does nothing under the Last round beat

## Summary

- Escape on the night scoreboard no longer pops or opens "End the party night?" while the Last round beat is up.
  The beat itself is unchanged: no look change, no other key binding.
- The Escape binding is now rebuilt from `controller.lastRoundBeat` (a `ValueListenable`), so it follows the beat live.
  With no controller, or once the beat clears, Escape works as before.
- Test first: the new test file failed on the base for both looks (menu, tv) on "with the beat up, Escape neither opens
  the end-night dialog nor leaves the beat". The "once the beat clears" test passes on the base too, as a guard against
  the fix breaking Escape after the beat.
- After the fix: `tools/mine.sh` → OK, 5 tests, analyze clean on packages/party_host.

## Files changed

- `packages/party_host/lib/src/ui/night_scoreboard_screen.dart`: the frame is no longer wrapped in a `CallbackShortcuts`
  at build time. New `_escapeBinding` wraps it, and while `lastRoundBeat` holds a round its bindings are empty. Added the
  `ValueListenable` import from `flutter/foundation.dart` (not re-exported by material).
- `packages/party_host/test/night_scoreboard_escape_beat_test.dart` (new): two tests per look (menu, tv).

## Checks

- Base run (before the lib fix): 2 failures, the beat-up test, one per look (the dialog opened under the beat).
- `tools/mine.sh` after the fix: format ok (2 files), analyze packages/party_host clean, touched test 5/5 OK, churn revert ok.

## Computed values

- City Rush night: `_cityRounds` = 5; the scoreboard is shown with 4 games recorded; the beat is on game 5 (round 5 of 5).
- Points per round `{p1: 9, p2: 5, p3: 2}`, winner p1; three phones p1–p3.

## Self-check (docs/review-rules.md part A)

1. Host setups: the test uses the TV look and the menu look of the host screen (`pumpHostLook`); the phone-hosted setups are
   not touched by this change.
2. Kept state: the binding holds no state of its own; it follows `lastRoundBeat` and is empty when there is no controller.
3. Combinations: the beat-up case (this change). The pause menu, host away, "Get ready", dropped link and leaving are
   not changed; the binding still reads the same `maybePop` and PopScope path when no beat is up.
4. Files: only the allowed files were changed.
5. Stopped: nothing.
6. Looks: the tests run under both looks; no fixed pixel height was added.

## Decisions

- The binding is gated with an empty bindings map rather than a no-op callback, so Escape is not consumed while the beat
  is up. Nothing else in the key tree handles Escape there, so it is simply ignored.
- The "no route popped" check is asserted as "scoreboard still shown", because the test has a single route; a pop would
  have removed the scoreboard.

## Questions

1. The brief allows `packages/party_host/test/last_round_beat_test.dart`, but it was not needed. Left unchanged.
2. Escape with no beat but the stop panel up (`isStopping`) still pops as before. This matches "no change otherwise";
   say if the stop panel should also block Escape.
3. The line `// A City Rush night over but not final ...` in the scoreboard is already over 120 columns (pre-existing).
   Not touched.

## Hand-over

Nothing is staged or committed.

## Commit message — a draft

flow4b s2: Escape does nothing under the Last round beat

Escape on the night scoreboard popped or opened "End the party night?" while
the full-screen Last round beat was up. The frame's Escape binding now follows
controller.lastRoundBeat live and is empty while a round is held, so the beat
absorbs Escape like it absorbs taps. Once the beat clears, Escape works as before.
Tests: night_scoreboard_escape_beat_test (menu and tv looks), fails on the base.

## Status row

flow4b S5 done: Escape is ignored under the Last round beat (menu and tv tests, scoreboard binding follows the beat). Open: none for S5; the stop panel's Escape is not covered (question 2).

## Delete

- none
