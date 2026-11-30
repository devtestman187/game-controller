# flow4b f8 report: the night scoreboard card overflows 56 px at 8 players

## Summary

- Fixed: `_ScoreCard` now passes `scrollBody: rows.length > _rowsThatFitCard` to `ToyCard`, so only a card with 7 or 8 rows scrolls. `_rowsThatFitCard` is 6, a named constant with its reason in the doc comment.
- Tests first: the card test now runs the 8-player scoreboard on a small phone (640x360, body 392 px) in both looks via `forEachLook`. Both new tests failed on the old code (see the arithmetic below).
- No change to `ToyCard`, rows, text, colors, protocol, wire or snapshot. `MatchSnapshot.version` stays 2; `maxCards` is untouched.
- The frame test (4 and 6 players, no `Scrollable`) stays green.

### Files changed

- `packages/party_host/lib/src/ui/night_scoreboard_widgets.dart`: `_ScoreCard` passes `scrollBody: rows.length > _rowsThatFitCard`. New top-level constant `_rowsThatFitCard = 6` with its reason (six rows at 52 px plus padding fit the 392 px body). The `_ScoreCard` doc now says seven or eight rows scroll.
- `packages/party_host/test/night_scoreboard_card_test.dart`: `_pumpScoreboard` takes `look` and mounts with `pumpHostLook`; the four existing calls pass `HostLook.menu`, which is the same mount as before. New constants `_eightNames`, `_eightPoints`, `_smallPhone`. Two new tests at the end of `main`. Import `support/all_looks.dart` added; `support/host_harness.dart` removed (analyze reported it unused).
- `docs/briefs/m17/flow4b/f8-report.md`: this report.

### Computed values

- Small phone device 640x360; frame 960x540; body 392 px (the test file's own doc, from the frame's arithmetic).
- Eight rows: 8 x 52 px = 416 px. Card padding: 2 x `ToySizes.space16` = 2 x 16 = 32 px. Content: 416 + 32 = 448 px.
- Overflow: 448 - 392 = 56 px. This matches the logged "RenderFlex overflowed by 56 pixels".
- Six rows: 6 x 52 = 312 + 32 = 344 px, under 392, so no scroll (4 and 6 players stay unscrolled).
- The winner's row on the final scores is taller (`scoreWinnerRowHeightPx`), so the final-scores case needs the scroll too; that test covers it.

### Test evidence

- Before the fix (`tools/mine.sh`, first run): both new tests FAILED. The between-rounds test failed on the `takeException()` / `Scrollable` expectations; the final-scores test failed on the exception expectation.
- After the fix: `tools/mine.sh` reported `OK 23 tests packages/party_host`; format and analyze of `packages/party_host` clean (2 files formatted by the script, no analyzer findings).
- `flutter test test/night_scoreboard_frame_test.dart`: All tests passed, 34 of 34 (run from `packages/party_host`).
- No `tools/check.sh` run by me, per the brief.

### Self-check (review-rules part A)

1. Host setups: the new tests run the TV look and the menu look (`forEachLook`); the phone setup is the 640x360 small phone. The `Play on this phone` / `Show on this device` / joined / older-peer setups are not touched by this change.
2. Kept state: none added; `ToyCard` keeps its own pop-in (off here, `popIn: false`).
3. Combinations: the scroll flag only changes the card's body; the pause menu, host away, player away, "Get ready", dropped link, results and leaving paths are not changed. Not separately exercised.
4. Stayed in the allow list: yes, three source files and this report.
5. Nothing overstepped; `ToyCard` is shared and unchanged.
6. Every look: both looks (menu and TV) for the 8-player tests. No fixed pixel height was added to any look-sized widget.

### Intrinsic-size check

No intrinsic-size error. `ToyCard._card` wraps the body in `IntrinsicWidth`, and `scrollBody` puts a `Flexible(SingleChildScrollView)` in that column; the 8-player tests in both looks ran with no exception from it.

## Hand-over

- Done: the overflow fix and its tests. The fix is measured: the 8-player test failed before and passes after.
- Open: the device check (a real phone at 8 players) is not run; the tests use the widget harness only.

## Commit message — a draft

Scroll the night scoreboard card past six rows

The scoreboard card has 52 px rows and 16 px padding, so eight players
need 448 px, 56 px more than the 392 px body of a small phone. Pass
scrollBody to the card only when it has more than six rows, so seven or
eight rows scroll and smaller nights are unchanged. ToyCard is shared
and not changed.

Tests: the card test runs eight players on a small phone in both looks
and checks there is no exception; the frame test's 4 and 6 player cases
still expect no scroll.

## Status row

flow4b f8: done. The 8-player scoreboard card scrolls its rows on a small phone (no overflow, both looks, tests first). Open: a real-device check at 8 players; the 852x393 and 1920x1080 bodies are not tested at 8 players.

## Delete

- none

## Questions and suggestions

1. The 8-player tests run only at 640x360 (body 392). The 852x393 and 1920x1080 devices also have a 392 body; add them to the same test? I kept one size to keep the test short.
2. `_pumpScoreboard` now has six parameters. It is test code, so I left it; a value object would fix it if the team wants the five-parameter rule in tests too.
3. Should the 4 and 6 player cases also run in both looks? They run in the menu look only (`HostLook.menu`), as before.
