## Summary

STATUS: stopped. No code changed. The brief cannot be met as written: no spot "just above the fountain" is clear of
every token head for a pill about 200 units wide. This needs a design decision.

Numbers, by hand from city_grid.dart (`x = 960 + (gx-gy)*60`, foot `y = 130 + (gx+gy+1)*30`, head centre 27 units
above the foot, radius 30). The fountain centre is (960, 520) and its star top is about y 468.

Head centres of the road cells around the fountain, all 8 roads, index 0-5:
- y 313: (960). y 343: (1020). y 373: (960), (1080).
- y 403: (900), (1020). y 433: (960), (840), (1080).
- y 463: (900), (1020), (840). y 493: (840), (1080).
- y 523: (900), (1020). y 553: (960). y 583: (900), (1020).

- The columns x=900 and x=1020 hold heads from y 373 to y 553, one every 60 units. They are tangent circles with
  no vertical gap between them.
- A pill 200 units wide centred on x=960 spans x 860-1060, so it always covers both columns. It cannot sit anywhere
  between y 343 and y 583.
- The only gap at the fountain is x 930-990, which is 60 units wide. The Plaza tile (5,5) token at (960, 433)
  blocks it above and the (7,7) token at (960, 553) blocks it below.
- The first free place for a 200-wide pill is about y 283 or higher. That is more than 180 units above the
  fountain, so it is not "just above" it.
- Below the fountain, the old pill at y 550-590 already hid the (7,7) token. Placing it lower (above y 613 plus
  the head radius) leaves the Plaza.

## Questions

1. Which should win: "never over a token head" (the pill moves to about y 260, far from the fountain), or "just
   above the fountain" (the pill covers some tokens, which are drawn above it after the paint-order change)?
2. Should the pill be narrower than 200 (60 wide or less fits the x 930-990 gap, which is too small for the text)?
3. Or should the test (a) check the road tile diamonds instead of the head circles?

I did not run tools/mine.sh because nothing was changed. I did not run the check script either.

## Commit message

none (no change)

## Status row

f3: stopped, no spot above the fountain for a 200-wide pill is clear of token heads; owner decision needed.

## Delete

- none
