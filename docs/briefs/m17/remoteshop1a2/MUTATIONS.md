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
