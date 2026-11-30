# flow4a e4 report

## Summary
- Gate banner over the City stop on the TV: during the gate pick it shows who picks and why; after the pick, "Gate on <rival>'s road".
- `StopController` exposes `isGatePick`, `gatePicker` and `gateTarget`; no banner when no pick was made.
- The host-phone picker panel is titled "Gate a rival" instead of "Your shop".
- Tests: in e4's own run (not re-run by the fix job) the banner tests cover the pick, the stop after it, no pick made, a build-only stop and a kids night, in both looks.
- Decisions: the banner is overlaid, not a new route; the why line shows the controller's round number as the game number.
- Open: a rival's phone line (deferred); the banner may cover the stop view's top row (not checked visually).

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
1. Host-phone picker and build-only (phone without choices) stops: the banner and build-only tests in city_stop_gate_pick_test.dart. Peer one build older, TV or PC host, "Show on this device" and a joined phone are not covered.
2. Banner starts with the pick and ends with the stop; no pick made gives no banner: the "no pick made" test in city_stop_gate_pick_test.dart.
3. Pause menu, away, dropped link, results: not covered; the banner follows controller state only.
4. Stayed inside allow, except `local_shop_panel.dart` (see item 5).
5. Overstep named: `local_shop_panel.dart` got a `title` with a default `ShopText.yourShop`, so the stop_view tests (outside allow) still compile. No stop was taken.
6. Both looks tested (city_stop_gate_pick_test.dart and gate_banner_test.dart); banner has no fixed height.

## Hand-over
- Status: the gate banner and picker title are done on the TV; the rival's phone line is deferred.
- Open: the banner may cover the stop view's top row (not checked visually); the why line's game number is the controller's round.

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
