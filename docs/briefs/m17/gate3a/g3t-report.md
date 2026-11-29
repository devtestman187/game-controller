# g3t report: gate pick with 7 rivals shows the 6 furthest ahead

## Summary

- Owner rule (Q-G, Nov 28): with 7 rivals the gate pick shows the 6 furthest ahead; ties go to the lower seat (shown).
  `ChoicesMessage.maxCards` stays 6 (choices.dart:110), not raised. No protocol or stop-controller change.
- `gateRivals` now sorts the `gateTargets` candidates furthest ahead first, ties in slot order, and takes
  `ChoicesMessage.maxCards` (the real constant). `gateCards` already built from `gateRivals`, so it is capped too.
- Dart's `List.sort` is not stable, so the tie-break compares seat index explicitly (`indexOf`), not relying on sort order.
- Tests first: five new cases in `gate_round_test.dart` (group "the gate rivals with a long night"). Before the fix,
  mine.sh reported all five failing (6-rival order, 7-rival cut, Plaza-next, six-or-fewer order, card count 7 vs 6).
  After the fix: `OK 43 tests packages/party_host`.
- Decisions:
  1. Put the cap and ordering in `gate_round.dart`, not `rules.dart` `gateTargets` (not in the allow list). `gateTargets`
     keeps its slot order; its own tests are unchanged.
  2. Kept the existing "slot order" test: all its rivals have 0 tiles, so it still passes with furthest-first.
  3. Used `indexOf` for the tie-break: at most 8 players, so O(n²) is negligible and no `!` is needed.

## Files changed

- `packages/party_host/lib/src/city/gate_round.dart`: `gateRivals` sorts furthest first (stable tie on seat) and takes
  `ChoicesMessage.maxCards`; dartdoc updated.
- `packages/party_host/test/city/gate_round_test.dart`: new group "the gate rivals with a long night" (5 tests, written first).
- Not changed: `stop_gate_test.dart`, `city_stop_gate_pick_test.dart`, `docs/briefs/m17/gate3a/g3t-report.md` (this file, new).

## Computed test values

Eight-player night, p1 the winner. Rivals' tiles built (slot order p2..p8): p2=2, p3=4, p4=3, p5=2, p6=4, p7=2, p8=2.

- 7 rivals, cut at 6: furthest first, ties by seat → `['p3','p6','p4','p2','p5','p7']`; p8 dropped (ties at 2 with p7; p7 kept as lower seat).
- Plaza-next rival (p2 at roadLength-1 = 5 tiles, standard roadLength 6): p2 excluded before the cut; 6 eligible →
  `['p3','p6','p4','p5','p7','p8']`.
- Six-player night, rivals p2..p6 tiles 1, 3, 0, 3, 2 → `['p3','p5','p6','p2','p4']` (all listed).
- `gateCards` length 6, `<= ChoicesMessage.maxCards` (6).

## Checks

- `tools/mine.sh`: failed before the fix (5 new cases, as above); after the fix `OK 43 tests packages/party_host`,
  `RESULT: ok: 2 file(s) formatted, 1 package(s) analyzed, 1 package(s) tested`. mine.sh runs analyze on party_host.
- Not run by me: `stop_gate_test.dart` and `city_stop_gate_pick_test.dart` (named in allow). Their existing expectations
  (`gate:b, gate:c, gate:d` and `gate:p2, gate:p3`) read as ties at 0 tiles, so the order should not change, but I did
  not confirm it by running them.

## Questions and suggestions

1. Does the stop-controller test rig give b, c and d any built tiles? If yes, the expected order in `stop_gate_test.dart:110`
   could change; please run the stop suite once.
2. `gateTargets` in `rules.dart` still returns slot order; the cap lives in `gateRivals`. If another caller needs
   furthest-first, the sort should move there (needs a rules.dart allow entry).
3. The rule "ties by seat" depends on `night.playerIds` being slot order; that holds today.

## Commit message — a draft: a subject line under 72 characters, a blank line, then at most 8 lines on what changed and why.

gate: show the 6 furthest-ahead rivals in the gate pick

With seven rivals the gate pick offered every rival, past the 6 cards a
choice round allows. gateRivals now sorts the candidates furthest ahead
first, ties by seat (lower seat kept at the cut), and takes
ChoicesMessage.maxCards. maxCards stays 6. Five tests written first in
gate_round_test.dart cover the cut, the tie, Plaza-next, six or fewer,
and the card cap.

## Status row — one line for the milestone's STATUS.md: what is now done, and what is open.

Gate pick: 7 rivals show the 6 furthest ahead, ties to lower seat (done, mine.sh 43 OK); open: stop-suite run to confirm stop_gate_test expectations.

## Delete

- none

## Self-check (review-rules part A, added by the driver after review)

1. Setups: the pure gate_round.dart list and cards; no screen or host variant changed.
2. Kept state: not affected (the gate itself is saved by the existing night save).
3. Pause, host away, "Get ready", a dropped link: not affected.
4. Stayed in the allowed files.
5. No stop was needed.
6. Looks and frames: not affected (no UI change); the pick panel is tested in city_stop_gate_pick_test.dart.
