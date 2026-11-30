# hud4c f5 report

STATUS: done.

## Files changed
- `packages/party_host/lib/src/ui/city_hud.dart`: `_legendWidthPhone` 420 to 380, `_legendTop` 780 to 784, `_legendHeight` 150 to 146 (bottom stays 930); comment says why.
- `packages/party_host/test/city/city_hud_test.dart`: legend pin is now (48, 784, 380 phone or 360, 146).
- `packages/party_host/test/city/city_hud_real_font_test.dart`: `_pump` takes `hasBanner` (the same GateBanner as hud4c_render_test.dart); all three checks run without and with the banner.
- `packages/party_host/test/city/hud4c_render_test.dart`: each overlap line now also lists the name pill rects (`pills=`, the Plaza pill on the phone frame).
- `city_hud_mount_test.dart`, `stop_view_test.dart`: no change needed (no legend number pinned there).

## Tests first
Before the lib change the three real-font checks failed with the banner at 1200x540@0.667, 8 seats, menu look:
legend `Rect.fromLTRB(161.2, 373.5, 276.7, 414.8)` against Plaza pill left edge 267.2 (about 9.5 px overlap), and a name pill `(267.2, 385.0, 398.4, 422.5)` met a HUD rect.
After the change all pass: city_hud_real_font, city_hud, city_hud_mount, stop_view and hud4c_render tests (31 tests), and `tools/mine.sh` is ok.
No width-only STOP was needed; 380 with top 784 clears every pair in every frame and look tested. I did not read the new legend rect numbers, so there are no computed margins to report.

## Questions
- None. One note: the legend text's fit in 380 units passes the existing legend tests (no overflow).

## Commit message
hud4c f5: narrow phone legend to clear the Plaza pill

The phone legend card met the Center Plaza pill in the gate-banner frame.
Phone legend width 420 to 380; legend top 780 to 784, height 150 to 146
(bottom stays 930), which also clears the gate marker by about 3 units.
Real-font tests now run with the banner; the render overlap lines list
the name pills.

## Status row
hud4c f5: phone legend vs Plaza pill fixed in the banner frame (380 wide, top 784); nothing open.

## Delete
- none
