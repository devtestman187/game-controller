# flow4a e4 report

## Files changed
- shop_text.dart: gatePickBanner, gateWhy, gatePlaced.
- stop_controller.dart: isGatePick, gatePicker (winner while picking), gateTarget (rival the gate was placed on).
- gate_banner.dart (new): GateBanner (headline, optional why line, optional picker colour dot `gateBannerDot`).
- city_stop_panel.dart: Stack over CityStopView with the `gateBanner` overlay; passes the panel title.
- local_shop_panel.dart: `title`, default ShopText.yourShop (so stop_view tests, outside allow, still compile).
- city_stop_gate_pick_test.dart: `settings` param on _mount; tests for banner during/after pick, no pick made,
  build-only stop, kids night (menu and tv looks).
- gate_banner_test.dart (new): the widget in both looks.

## Computed values
No numeric expectations; names come from the roster (Mia picks, Kim is the rival, game = rules.gateGame).

## Self-check
1. Host-phone picker and build-only (phone without choices) stops: gate_pick_test banner and build-only tests.
2. Banner starts with the pick and ends with the stop; no pick made -> none: "a pick nobody made".
3. Pause menu, away, dropped link, results: not covered; the banner follows controller state only.
4. Stayed inside allow.
6. Both looks tested; banner has no fixed height.

## Questions
- The why line shows controller.roundNumber as the game number.
- Banner is overlaid at the top of the stop view and may cover the view's top row; not checked visually.
- The city_stop_mount/phone_host/local_shop/local_shop_panel tests were not changed.

## Commit message
flow4a e4: gate banner on the TV and the right picker title

Adds GateBanner over the stop: who picks and why during the gate pick,
then "Gate on <rival>'s road". StopController exposes isGatePick,
gatePicker and gateTarget. The host-phone picker panel is titled
"Gate a rival" instead of "Your shop". Tests in both looks.

## Status row
e4: gate banner and picker title done on the TV; a rival's phone line stays deferred.

## Delete
- none
