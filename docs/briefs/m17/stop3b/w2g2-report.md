## Summary

LocalShopPanel (stand-alone, stateless) with its card tile in local_shop_card.dart; three new ShopText strings. No wiring.
`tools/mine.sh`: format, analyze OK; party_host touched tests OK (26 tests reported). 7 new tests, each in both looks and the three frames.

Decisions
- Card tile split into local_shop_card.dart (public LocalShopCard, plus localShopStyle helper and the dp floors) to keep files small.
- Lock button is always tappable (a lock with no pick is the caller's rule). The change button replaces the lock button once locked.
- Picked mark: tinted fill, double outline, Semantics(selected). The test reads LocalShopCard.picked.
- A card with maxCount 1 that is tapped again calls onPick(id, 1).
- Tap targets: card minHeight/minWidth 48/scale; button height max(look button height, 48/scale). Text size max(base, 12/scale).
- Test panel height 420 frame px (body height guess); computed values: scale 0.667 -> 72.0 frame px min tap, 1.333 -> 36.0, 2.0 -> 24.0; text floor 18.0 / 9.0 / 6.0 frame px.

Self-check: 1 n/a (widget only) · 2 n/a, no kept state · 3 not wired (w2g3) · 4 only allowed files · 5 no stop · 6 every test runs menu and TV looks, no fixed look-sized pixel height (panel height comes from the caller).

## Hand-over
w2g3 mounts it in a 300 px column beside the map and keeps pickedId, pickedCount and locked.

## Commit message
stop3b w2g2: LocalShopPanel for the host phone's own shop

New stand-alone LocalShopPanel and LocalShopCard: cards with cost and
detail, count cycling on the picked card, lock in and change buttons.
Tap targets at least 48 real dp, text at least 12 real dp, scrolls.
Adds ShopText.yourShop, lockIn, change. Not wired yet (w2g3).

## Status row
w2g2 done: LocalShopPanel widget and tests; open: mounting beside the map and feeding it from the ChoiceRound (w2g3).

## Delete
- none
