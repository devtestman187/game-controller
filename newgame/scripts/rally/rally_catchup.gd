## Light catch-up for the back half of the field.
extends RefCounted

const RallyPlace := preload("res://scripts/rally/rally_place.gd")
const Rules := preload("res://scripts/rally/rally_rules.gd")


## The ids in places ceil(N/2)+1 to N, from the standings the players see.
static func back_half(places: Array[RallyPlace]) -> Array[String]:
	var out: Array[String] = []
	for i in range((places.size() + 1) >> 1, places.size()):
		out.append(places[i].id)
	return out


## The drift charge factor of a car.
static func charge_factor(is_back_half: bool) -> float:
	return Rules.CATCH_UP_CHARGE_FACTOR if is_back_half else 1.0
