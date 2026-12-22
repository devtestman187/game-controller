## Light catch-up, with the cases of today's rally_catchup_test.dart. The shield reach is in test_rally_items.gd.
extends "res://tests/rally/rally_car_case.gd"

const CatchUp := preload("res://scripts/rally/rally_catchup.gd")
const RallyPlace := preload("res://scripts/rally/rally_place.gd")


## The standings of `count` cars called a, b, c... in that order.
func _places(count: int) -> Array[RallyPlace]:
	var out: Array[RallyPlace] = []
	for i in count:
		out.append(RallyPlace.new("abcdefgh"[i], i + 1))
	return out


func test_the_back_half_is_the_places_after_half_rounded_up() -> void:
	var want: Array[Array] = [[], [], ["b"], ["c"], ["c", "d"], ["d", "e"], ["d", "e", "f"], ["e", "f", "g"],
			["e", "f", "g", "h"]]
	for count in range(0, 9):
		eq(Array(CatchUp.back_half(_places(count))), want[count], "%d cars" % count)


func test_the_charge_factor_is_1_25_in_the_back_half_only() -> void:
	near(CatchUp.charge_factor(true), 1.25, 0.0, "back half")
	near(CatchUp.charge_factor(false), 1.0, 0.0, "front half")


func test_the_back_half_reaches_drift_level_1_sooner() -> void:
	var front := drifting_car()
	var back := drifting_car()
	front.drift_charge_factor = CatchUp.charge_factor(false)
	back.drift_charge_factor = CatchUp.charge_factor(true)
	var front_start := front.drift_seconds()
	var back_start := back.drift_seconds()
	# 16 steps of 1/60 s is 0.2667 s of drift: 0.3333 s charged for the back half, past level 1 at 0.3 s.
	drive(front, Steer.Kind.RIGHT, 16.0 * DT)
	drive(back, Steer.Kind.RIGHT, 16.0 * DT)
	eq([front.drift_tier(), back.drift_tier()], [0, 1], "levels")
	near(back.drift_seconds() - back_start, 1.25 * (front.drift_seconds() - front_start), 1e-9, "charged time")
