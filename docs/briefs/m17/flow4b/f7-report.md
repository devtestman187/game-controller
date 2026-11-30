## Summary

Changed only `packages/party_host/test/city/flow4b_render_test.dart`. `tools/mine.sh`: format, analyze and the one touched test all pass (1 test).

- `_save` now notes a `takeException()`, writes the PNG and overlap.txt first, then fails with `expect(raised, isNull, reason: name)`. The test checks once more at the end.
- The shop is drawn for tv, tablet, phone host and the 640x360 frame. Each has an affordable frame (Build picked) and a poor frame. The files are `shop-<frame>-host(.png|-poor.png)` and `shop-phone-640(.png|-poor.png)`. `shop-phone.png` is no longer written.
- Poor frame: no `saveBolts`, then `night.spend('p1', night.bolts('p1'))`. The test checks `bolts('p1') < rules.tileCost` and that `localShopReason` is inside the Build card.
- The reveal rig colors players with `ToyLookScope.of(context).colors.player(n)` (p1=1, p2=2, p3=3). A new check compares the pill dot's `DecoratedBox` color with `player(1)`, the passer.
- `reveal-final-<frame>` also checks `stopOvertake` is gone.
- `loadLookFonts` runs through `tester.runAsync` at the start.

Computed values: the Bolts value is not printed. The test asserts only that p1's Bolts are below `tileCost` after the spend, and the spend leaves p1 with 0. The test passes without loosening any overlap assertion. f8, f9 and f10 are in this worktree.

Self-check:
1. TV, tablet, phone host and 640x360 host frames: the one render test. Other setups don't apply to this rig.
2. Not applicable: no kept state.
3. Not applicable: no state combination changed.
4. Stayed in the allow list.
5. No stop needed.
6. TV look only, as the rig always was (`HostLook.tv`). No fixed pixel heights were added.

## Decisions

- `colorOf` maps an id to its slot with `_names.keys.toList().indexOf(id) + 1`. The ids are p1 to p3 in order, so that equals the number.
- `_lines` is now a top-level list, like `_notes`, so `_save` can write overlap.txt before it fails.

## Hand-over

Nothing open. Measured evidence is in the PNGs and overlap.txt in the render directory.

## Commit message

flow4b f7: render rig fails on overflow, adds poor shop and 640 frame

_save writes the PNG and overlap.txt, then fails on any exception.
The shop is drawn affordable and poor on tv, tablet, phone host and 640x360.
The reveal rig uses the look's player colors and checks the pill dot color.
The pill must be gone after the reveal. Real fonts are loaded.

## Status row

flow4b f7 done: render rig fails on overflow and shows the greyed Build and the 640x360 shop; nothing open.

## Delete

- none
