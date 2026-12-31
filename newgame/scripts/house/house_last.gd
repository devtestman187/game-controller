## The floor to come on the board before the last game, as plain times and heights (house_goal.gd does the same for
## the goal page): the tall golden one rises once, slowly, then a shine runs up it now and then.
extends RefCounted

const HouseGoal := preload("res://scripts/house/house_goal.gd")
const HouseFloor := preload("res://scripts/house/house_floor.gd")

## The one golden floor, as high as this many and rising over as long as they would.
const FLOORS := 1
const HIGH := HouseGoal.HIGH * HouseFloor.GOLDEN_COUNTS
const RISE_S := HouseGoal.RISE_S * HouseFloor.GOLDEN_COUNTS
## A moment for the page to come up before the first floor starts.
const RISE_AT_S := 0.4
## The shine: the first one a moment after the floors stand, one every so often, and how long one takes on its way up.
const SHINE_AT_S := 2.4
const SHINE_EVERY_S := 3.0
const SHINE_S := 1.0
## How far the shine reaches over and under its middle; it starts and ends that far outside the floors.
const SHINE_HALF := 0.7
## No shine anywhere: below every floor.
const NO_SHINE := -100.0


## How much of the floor stands, 0 to 1, `t` seconds after the town is seen.
static func grown(t: float) -> float:
	return smoothstep(0.0, 1.0, clampf((t - RISE_AT_S) / RISE_S, 0.0, 1.0))


## How far the toys stand over their roofs: on top of what has risen.
static func lift(t: float) -> float:
	return grown(t) * HIGH


## The height of the shine's middle over the floors' foot, or NO_SHINE.
static func shine(t: float) -> float:
	var at := fmod(t - SHINE_AT_S, SHINE_EVERY_S)
	if t < SHINE_AT_S or at >= SHINE_S:
		return NO_SHINE
	return lerpf(-SHINE_HALF, HIGH + SHINE_HALF, at / SHINE_S)
