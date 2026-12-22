## The cases no recorded race reaches, with the inputs and numbers of
## packages/rally_game/test/rally_trace_hand_test.dart, where the Dart rules pass them.
extends "res://tests/rally/rally_case.gd"

const RallySim := preload("res://scripts/rally/rally_sim.gd")
const RallyCar := preload("res://scripts/rally/rally_car.gd")
const RallyTrack := preload("res://scripts/rally/rally_track.gd")
const RallyItems := preload("res://scripts/rally/rally_items.gd")
const RallyCarItems := preload("res://scripts/rally/rally_car_items.gd")
const RallyRabbit := preload("res://scripts/rally/rally_rabbit.gd")
const RallySettings := preload("res://scripts/rally/rally_settings.gd")
const RallySlot := preload("res://scripts/rally/rally_slot.gd")
const Data := preload("res://scripts/rally/rally_track_data.gd")
const Steer := preload("res://scripts/rally/steer.gd")
const DT_S := 1.0 / 30.0


## Puts a car `behind` tiles before the line, `lateral` tiles right of the centerline, along the road, one lap run.
func _place(sim: RallySim, id: String, behind: float, lateral: float) -> void:
	var at := sim.track.length() - behind
	var p := sim.track.point_beside(at, lateral)
	var t := sim.track.tangent_at(at)
	var car := sim.cars[id]
	car.x = p.x
	car.y = p.y
	car.heading = atan2(t.y, t.x)
	car.laps_completed = 1


## Both cars take two steps of 1.4 / 30 = 0.047 tiles: the first leaves them short of the line, the second carries
## both over it.
func _tie(second_bolts: int) -> RallySim:
	var rules := RallySettings.new()
	rules.laps = 2
	var slots: Array[RallySlot] = [RallySlot.new("p1"), RallySlot.new("p2")]
	var sim := RallySim.new(RallyTrack.by_id("loop_a"), slots, rules, func() -> float: return 0.0)
	_place(sim, "p1", 0.07, -0.4)
	_place(sim, "p2", 0.06, 0.4)
	sim.cars["p2"].bolts = second_bolts
	var inputs: Dictionary[String, Steer.Kind] = {"p1": Steer.Kind.NONE, "p2": Steer.Kind.NONE}
	for i in 2:
		sim.step(DT_S, inputs)
	return sim


func test_two_cars_over_the_line_on_one_tick_the_lower_slot_is_first() -> void:
	var sim := _tie(0)
	eq(sim.finish_ticks, {"p1": 2, "p2": 2} as Dictionary[String, int], "finish ticks")
	near(sim.finish_times_s.get("p1", -1.0), 2.0 / 30.0, 1e-12, "p1 time")
	near(sim.finish_times_s.get("p2", -1.0), 2.0 / 30.0, 1e-12, "p2 time")
	eq(sim.place_order(), ["p1", "p2"] as Array[String], "order")
	eq(sim.ranking().map(func(p: RefCounted) -> int: return p.get("place")), [1, 2], "places")
	check(sim.race_over(), "race over")


func test_two_cars_over_the_line_on_one_tick_more_bolts_are_first() -> void:
	var sim := _tie(1)
	eq(sim.finish_ticks, {"p1": 2, "p2": 2} as Dictionary[String, int], "finish ticks")
	eq(sim.place_order(), ["p2", "p1"] as Array[String], "order")


## A loop A without items whose rabbit crosses 0.1 tiles after the line, and one car `behind` tiles before the line,
## updated while the first crossing is on.
func _rabbit(behind: float, shield: bool) -> RallyCarItems:
	var track := RallyTrack.new("wrap", Data.loop_a_waypoints(), [], [], 0.1)
	var p := track.point_at(track.length() - behind)
	var car := RallyCar.new("p1", p.x, p.y, 0.0)
	car.has_shield = shield
	var items := RallyCarItems.new(car, RallyItems.new(track, RallyRabbit.new(0.0)))
	items.update(DT_S, 0.1, false)
	return items


func test_the_rabbit_just_past_the_line_hits_a_car_just_before_it() -> void:
	# 0.2 tiles apart across the wrap, inside the 0.4 half length.
	var items := _rabbit(0.1, false)
	near(items.slow_factor(), 0.75, 0.0, "factor")
	near(items.slow_remaining(), 0.6, 0.0, "seconds")
	near(items.car.speed_scale, 0.75, 0.0, "car speed")


func test_a_shield_takes_the_rabbit_hit_across_the_line() -> void:
	var items := _rabbit(0.1, true)
	check(not items.car.has_shield, "the shield popped")
	near(items.slow_factor(), 1.0, 0.0, "factor")
	near(items.slow_remaining(), 0.0, 0.0, "seconds")
	near(items.car.speed_scale, 1.0, 0.0, "car speed")


func test_a_car_farther_than_the_half_length_across_the_line_is_not_hit() -> void:
	# 0.35 before the line and 0.1 after it: 0.45 apart.
	var items := _rabbit(0.35, true)
	check(items.car.has_shield, "the shield is kept")
	near(items.slow_remaining(), 0.0, 0.0, "seconds")
