## Light catch-up for the back half of the field.
extends RefCounted

const Rules := preload("res://scripts/rally/rally_rules.gd")


## The ids in places ceil(N/2)+1 to N, from the car ids in the standings' order.
static func back_half(standing: Array[String]) -> Array[String]:
	return standing.slice((standing.size() + 1) >> 1)


## The drift charge factor of a car.
static func charge_factor(is_back_half: bool) -> float:
	return Rules.CATCH_UP_CHARGE_FACTOR if is_back_half else 1.0
