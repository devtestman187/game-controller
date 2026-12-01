# remoteshop1a2 mutations (driver, real output)
## k5 mutation: never release (_hold early-returns when on=false)
00:00 +3 -4: while this phone hosts, the client rule never turns the screen off [E]
00:00 +3 -4: joined and left work the same on TargetPlatform.android
00:00 +3 -5: joined and left work the same on TargetPlatform.android [E]
00:00 +3 -5: joined and left work the same on TargetPlatform.iOS
00:00 +3 -6: joined and left work the same on TargetPlatform.iOS [E]
00:00 +3 -6: Some tests failed.
## k5 mutation: never take (_hold early-returns when on=true)
00:00 +1 -6: while this phone hosts, the client rule never turns the screen off [E]
00:00 +1 -6: joined and left work the same on TargetPlatform.android
00:00 +1 -7: joined and left work the same on TargetPlatform.android [E]
00:00 +1 -7: joined and left work the same on TargetPlatform.iOS
00:00 +1 -8: joined and left work the same on TargetPlatform.iOS [E]
00:00 +1 -8: Some tests failed.
## k4 mutation: hold removed (holdSilent increments nothing)
00:01 +1 -4: a panel disposed after the sound engine restarted never throws
00:01 +2 -4: a TV host and a phone host both silence the lobby under the stop
00:01 +2 -5: a TV host and a phone host both silence the lobby under the stop [E]
00:01 +2 -5: the hold is above a waiting card and a playing round, and release is never below zero
00:01 +2 -6: the hold is above a waiting card and a playing round, and release is never below zero [E]
00:01 +2 -6: a stop logs when it opens and when it closes
00:02 +3 -6: Some tests failed.

## Main's own runs, Dec 1 (one-line flips, each file restored after)
k3 reason arm off, k4 hold off, k4 release off, k5 window, k5 take: all caught at 8d3e1f79.
k1 save before city start: +18 -2. k1 in-flight guard off: +28 -1. k1 guard not released: +28 -1. k1 pair not waiting: +22 -7. k1 picked button not waiting: +27 -2. k1 Expanded back to Flexible: +19 -1.
k6 ellipsis back: +40 -2. k6 width capped at 190: +30 -12. k6 drop under the bar removed: +30 -12.
