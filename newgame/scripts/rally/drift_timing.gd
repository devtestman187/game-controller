## How soon a drift starts and how soon its first level comes (the night's Drift setting). Level 2 and the release
## boosts are the same for every choice.
extends RefCounted

const Rules := preload("res://scripts/rally/rally_rules.gd")

enum Timing { QUICK, NORMAL, SLOW }


## Quick: a shorter hold and an earlier first level, for players who want to drift sooner.
const QUICK_HOLD_S := 0.2
const QUICK_TIER_1_S := 0.25
## Slow: a longer hold and a later first level, so a drift takes a steadier hand.
const SLOW_HOLD_S := 0.45
const SLOW_TIER_1_S := 0.5


## Steer held this long starts a drift.
static func hold_s(timing: Timing) -> float:
	if timing == Timing.QUICK:
		return QUICK_HOLD_S
	return SLOW_HOLD_S if timing == Timing.SLOW else Rules.DRIFT_HOLD_S


## Drift time that reaches level 1.
static func tier_1_s(timing: Timing) -> float:
	if timing == Timing.QUICK:
		return QUICK_TIER_1_S
	return SLOW_TIER_1_S if timing == Timing.SLOW else Rules.DRIFT_TIER_1_S
