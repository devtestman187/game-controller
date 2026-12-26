## The times of the moment after a game, as pure answers for any time from 0 to TOTAL_S: all the 1-star floors come in,
## then the 2-star and the 3-star ones, a second each (a group nobody has takes no time), each roof lifting first; the
## camera goes close to the one or two houses with 3 stars, their toys cheer, and it comes back. At TOTAL_S all is as
## if there had been no moment. It knows houses by their place in the street, not by node.
extends RefCounted

const HouseFloor := preload("res://scripts/house/house_floor.gd")

const TOTAL_S := 8.0
## A roof's way up, over before its floor comes; the first group's floors start after it.
const LIFT_S := 0.6
## One group of equal stars; the two floors of a double entry share it.
const GROUP_S := 1.0
## The share of a floor's time in which it travels; the rest it is seen standing.
const TRAVEL_SHARE := 0.7
## Its "+N" comes in from this share of the floor's time, over PLUS_IN_SHARE of it.
const PLUS_AT_SHARE := 0.4
const PLUS_IN_SHARE := 0.3
## The camera's way there, and back so that it is home at TOTAL_S. All three groups end at 3.6 s, so it is close by
## 4.6 s at the latest and the cheer is over before it leaves.
const GLIDE_S := 1.0
const BACK_S := 1.0
const BACK_AT_S := TOTAL_S - BACK_S
const CHEER_S := 2.2
## The camera looks at no more houses than this at once; with more winners it keeps the whole row.
const CLOSE_MOST := 2
## The writing is gone when the camera has come this far of its way.
const WRITING_GONE_AT := 0.25

var _stars: Array[int] = []
var _doubles: Array[bool] = []
var _winners: Array[int] = []


## For each house the stars of its newest entry, 0 where there is no house, and whether that entry is double.
func _init(stars: Array[int], doubles: Array[bool]) -> void:
	_stars = stars.duplicate()
	_doubles = doubles.duplicate()
	for i in _stars.size():
		if _stars[i] == HouseFloor.STARS_MOST:
			_winners.append(i)


## Which group a floor of `stars_of_one` falls in among houses of `all_stars`: the number of lower star counts that
## somebody has, as a group nobody has takes no time. The host tells each phone this too.
static func group_of(all_stars: Array[int], stars_of_one: int) -> int:
	var out := 0
	for each in range(HouseFloor.STARS_LEAST, stars_of_one):
		out += int(each in all_stars)
	return out


## 0 to 1 and gentle at both ends, from `from_s` on for `long_s`.
static func eased(time_s: float, from_s: float, long_s: float) -> float:
	return smoothstep(0.0, 1.0, (time_s - from_s) / long_s)


func floors_of(house: int) -> int:
	if _stars[house] == 0:
		return 0
	return 2 if _doubles[house] else 1


## How far the roof has risen from the old floors to the height it will have with the new ones. It rises just before
## the house's own floor comes, so that no roof hangs over open posts while the others' floors come in.
func opened(house: int, time_s: float) -> float:
	return 0.0 if _stars[house] == 0 else eased(time_s, _from_s(house, 0) - LIFT_S, LIFT_S)


## How far floor `floor` of the new ones (0 the lower) has come in; 0 while it is not to be seen.
func arrived(house: int, floor: int, time_s: float) -> float:
	if floor >= floors_of(house):
		return 0.0
	return eased(time_s, _from_s(house, floor), _long_s(house) * TRAVEL_SHARE)


## How clearly the floor's "+N" is seen.
func plus_shown(house: int, floor: int, time_s: float) -> float:
	if floor >= floors_of(house):
		return 0.0
	var long := _long_s(house)
	var here := eased(time_s, _from_s(house, floor) + long * PLUS_AT_SHARE, long * PLUS_IN_SHARE)
	var out := here * (1.0 - eased(time_s, BACK_AT_S, BACK_S * 0.5))
	# Close up, the other houses' signs would hang at the picture's edge.
	return out if house in close_ones() else out * (1.0 - nearness(time_s))


## The houses the camera goes close to: the one or two with 3 stars, else none.
func close_ones() -> Array[int]:
	return _winners.duplicate() if _winners.size() <= CLOSE_MOST else [] as Array[int]


## The houses whose toys cheer: all with 3 stars, close or not.
func cheering() -> Array[int]:
	return _winners.duplicate()


## 0 with the camera over the whole row, 1 close to the winners.
func nearness(time_s: float) -> float:
	if close_ones().is_empty():
		return 0.0
	return eased(time_s, _glide_at_s(), GLIDE_S) - eased(time_s, BACK_AT_S, BACK_S)


## The share of the cheer that is over, evenly in time.
func cheer(time_s: float) -> float:
	var from := _glide_at_s() + (0.0 if close_ones().is_empty() else GLIDE_S)
	return clampf((time_s - from) / CHEER_S, 0.0, 1.0)


## How clearly the names and star counts are seen.
func writing_shown(time_s: float) -> float:
	return 1.0 - smoothstep(0.0, WRITING_GONE_AT, nearness(time_s))


func _long_s(house: int) -> float:
	return GROUP_S / floors_of(house)


func _from_s(house: int, floor: int) -> float:
	return LIFT_S + group_of(_stars, _stars[house]) * GROUP_S + floor * _long_s(house)


# When the last group is over.
func _glide_at_s() -> float:
	return LIFT_S + group_of(_stars, HouseFloor.STARS_MOST + 1) * GROUP_S
