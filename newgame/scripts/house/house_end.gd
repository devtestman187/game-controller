## The end of a party as plain times and rules: the town is seen for a moment, then a winner's crown comes in from over
## the picture, sinks in DOWN_S and sits. Alone, the crown hangs at the height of a tower of two stars a floor, one floor more than there are
## games; a tower that reaches it wins it.
extends RefCounted

const Sizes := preload("res://scripts/house/house_sizes.gd")
const HouseFloor := preload("res://scripts/house/house_floor.gd")

## Alone, the tower to reach has this many stars a floor, and this many floors more than there are games.
const STARS_WANTED := 2
const FLOORS_MORE := 1
## The town is seen with the crown in its sky for this long, then the way down takes this long.
const WAIT_S := 0.6
const DOWN_S := 1.2
const SITS_S := WAIT_S + DOWN_S


## Where the alone party's crown hangs, as a house's height (HouseSizes.height).
static func crown_high(games: int) -> float:
	return Sizes.BASE_HIGH + Sizes.PART * _parts_wanted(games) + Sizes.ROOF_HIGH


static func reaches(floors_parts: int, games: int) -> bool:
	return floors_parts >= _parts_wanted(games)


static func _parts_wanted(games: int) -> int:
	return (games + FLOORS_MORE) * (HouseFloor.PARTS_BARE + STARS_WANTED)


## Where the crown's foot is `share` of the way down: from `high`, `sway` beside its toy, in a curve onto `onto`.
static func crown_foot(share: float, high: float, onto: Vector3, sway: float) -> Vector3:
	var left := 1.0 - share
	return Vector3(onto.x + sway * left * left, lerpf(high, onto.y, share), onto.z)


## The crown's way from over the picture (0) onto the toys (1), `t` seconds after the town was seen.
static func down(t: float) -> float:
	return smoothstep(0.0, 1.0, clampf((t - WAIT_S) / DOWN_S, 0.0, 1.0))


static func sits(t: float) -> bool:
	# A hair early is in time: the seconds are sums of picture times.
	return t >= SITS_S - 0.001
