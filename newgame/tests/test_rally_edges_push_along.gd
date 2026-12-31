## A push ALONG loop_b's soft ground toward the hedge costs the pushed car nothing: the grass tapers to nothing over
## the last tile before the hedge, so there the push must stop where the grass under the car does. Both ends of the
## hedge, each approached the way that leads into it, with bump on (the hop) and off (the soft push).
extends "res://tests/rally/rally_case.gd"

const Bump := preload("res://scripts/rally/rally_bump.gd")
const RallyCar := preload("res://scripts/rally/rally_car.gd")
const RallyTrack := preload("res://scripts/rally/rally_track.gd")
const RallySettings := preload("res://scripts/rally/rally_settings.gd")
const Steer := preload("res://scripts/rally/steer.gd")
const Help := preload("res://scripts/rally/steering_help.gd")

const DT := 1.0 / 60.0
## The hop takes 0.2 s, 12 steps; two more to see what follows it.
const STEPS := 14


func _b() -> RallyTrack:
	return RallyTrack.by_id("loop_b")


# The grass of the outer side runs from the hedge's far end (7.90, 8.08) to its start (3.09, 8.08), sketch tiles.
func _grass_end(forward: bool) -> float:
	var spot := Vector2(3.09, 8.08) if forward else Vector2(7.90, 8.08)
	return _b().nearest_progress(spot.x + 1.55, spot.y + 1.8)


## Just inside where the hedge holds a car's middle (0.845, 0.155 inside the road's edge).
const WALL_MIDDLE := 0.838


# A car on the outer side, `short` tiles of road before that end of the grass and `over` past where the hedge would hold
# it, with its nose toward the hedge.
func _car(id: String, forward: bool, short: float, over: float) -> RallyCar:
	var wanted := _grass_end(forward) + (-short if forward else short)
	# Out on a bend the nearest place of the road is not quite the one the spot was taken from: aim again.
	var progress := wanted
	for i in 8:
		var spot := _b().point_beside(progress, -(WALL_MIDDLE + over))
		progress += wanted - _b().nearest_progress(spot.x, spot.y)
	var at := _b().point_beside(progress, -(WALL_MIDDLE + over))
	near(_b().nearest_progress(at.x, at.y), wanted, 0.001, "where car %s stands" % id)
	var t := _b().tangent_at(progress)
	var car := RallyCar.new(id, at.x, at.y, atan2(t.y, t.x) + (0.0 if forward else PI))
	# It does not drive by itself, so whatever happens to it comes from the push.
	car.speed_scale = 0.0
	return car


# The pushed car stands 0.02 short of the grass's end, the other 0.04 behind it. The grass is at most 0.45 * 0.02 =
# 0.009 deep there, and the push (0.26 * 0.25 = 0.065, or the hop's 0.05 forward) takes the car past the end.
func _pushed(bump_on: bool, forward: bool) -> void:
	var rules := RallySettings.new()
	rules.bump = bump_on
	var bump := Bump.new(_b(), rules)
	var a := _car("a", forward, 0.02, 0.005)
	var b := _car("b", forward, 0.06, 0.007)
	# Closing at 1.4 - 0.7 = 0.7 tiles a second: enough to hop.
	a.speed = 0.7
	b.speed = 1.4
	var cars: Array[RallyCar] = [a, b]
	var case := "bump %s, forward %s" % [bump_on, forward]
	var bumps := 0
	var worst_jump := 0.0
	var worst_share := false
	var start := Vector2(a.x, a.y)
	for i in STEPS:
		var before := Vector2(a.x, a.y)
		bump.step(DT, cars)
		var pushed := Vector2(a.x, a.y)
		var events := a.step(DT, Steer.Kind.NONE, _b(), Help.Help.OFF)
		bumps += events.count(RallyCar.Event.WALL_BUMP)
		worst_jump = maxf(worst_jump, pushed.distance_to(Vector2(a.x, a.y)) - before.distance_to(pushed))
		worst_share = worst_share or is_equal_approx(a.edges.speed_share(), 0.9)
	eq(bumps, 0, "WALL_BUMP events, %s" % case)
	eq(a.edges.wall_hits, 0, "wall hits, %s" % case)
	check(not worst_share, "slowed to the wall's share, %s" % case)
	check(worst_jump <= 1e-9, "set back %s more than the push, %s" % [worst_jump, case])
	check(start.distance_to(Vector2(b.x, b.y)) > 0.04, "the other car was not pushed away, %s" % case)


func test_a_soft_push_forward_into_the_hedges_start_is_no_wall_hit() -> void:
	_pushed(false, true)


func test_a_hop_forward_into_the_hedges_start_is_no_wall_hit() -> void:
	_pushed(true, true)


func test_a_soft_push_back_into_the_hedges_far_end_is_no_wall_hit() -> void:
	_pushed(false, false)


func test_a_hop_back_into_the_hedges_far_end_is_no_wall_hit() -> void:
	_pushed(true, false)


# 0.5 short of the end the grass is at most 0.225 deep, so a car 0.3 past the road's edge is past it. A push from
# farther out takes it inward all the same: 0.065 of it, less a little for the bend.
func test_a_car_past_the_taper_can_still_be_pushed_back_toward_the_road() -> void:
	for bump_on: bool in [false, true]:
		var rules := RallySettings.new()
		rules.bump = bump_on
		var a := _car("a", true, 0.5, 0.3)
		var b := _car("b", true, 0.5, 0.34)
		var cars: Array[RallyCar] = [a, b]
		Bump.new(_b(), rules).step(DT, cars)
		var out := _b().distance_to_centerline(a.x, a.y)
		check(out < 1.1, "bump %s: still %s from the middle" % [bump_on, out])
