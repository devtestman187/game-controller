## A car pushed by another car on loop_b is never put on grass or past a wall by it, with bump on and off. The cars stand
## side by side on the left straight: the hedge is on the left (-), grass on the right (+). The road is 1 tile to each
## side of the middle, a push stops 0.05 short of the edge at 0.95, and the grass there is 0.45 deep, so to 1.45.
## A soft push moves each car (0.3 - apart) x 0.5 / 2; cars 0.04 apart move 0.26 x 0.25 = 0.065 each.
extends "res://tests/rally/rally_case.gd"

const Bump := preload("res://scripts/rally/rally_bump.gd")
const RallyCar := preload("res://scripts/rally/rally_car.gd")
const RallyTrack := preload("res://scripts/rally/rally_track.gd")
const RallySettings := preload("res://scripts/rally/rally_settings.gd")
const Steer := preload("res://scripts/rally/steer.gd")
const Help := preload("res://scripts/rally/steering_help.gd")

const DT := 1.0 / 60.0
const SHIFT := Vector2(1.55, 1.8)


func _b() -> RallyTrack:
	return RallyTrack.by_id("loop_b")


func _straight() -> float:
	return _b().nearest_progress(SHIFT.x, 4.2 + SHIFT.y)


# A car `lateral` right of the road's middle, turned `turn_deg` from along the road (right positive).
func _car(id: String, lateral: float, turn_deg := 0.0) -> RallyCar:
	var at := _b().point_beside(_straight(), lateral)
	var t := _b().tangent_at(_straight())
	return RallyCar.new(id, at.x, at.y, atan2(t.y, t.x) + deg_to_rad(turn_deg))


func _lateral(car: RallyCar) -> float:
	return _b().lateral_offset(car.x, car.y)


func _push(bump_on: bool, a: RallyCar, b: RallyCar, steps := 1) -> void:
	var rules := RallySettings.new()
	rules.bump = bump_on
	var bump := Bump.new(_b(), rules)
	var cars: Array[RallyCar] = [a, b]
	for i in steps:
		bump.step(DT, cars)


func test_a_soft_push_toward_the_grass_stops_at_the_roads_edge() -> void:
	for bump_on: bool in [false, true]:
		var a := _car("a", 0.94)
		var b := _car("b", 0.9)
		# With the bump, b moves 0.9 - 0.397 = 0.503 in all, at most 0.1 a step: six steps.
		_push(bump_on, a, b, 6 if bump_on else 1)
		# 0.94 + 0.065 = 1.005 unheld.
		near(_lateral(a), 0.95, 0.011, "pushed car, bump %s" % bump_on)
		check(_lateral(a) <= 0.9501, "bump %s: past the edge, at %s" % [bump_on, _lateral(a)])
		# With the bump, b takes what a may not: the whole overlap goes, b a body's 0.553 from a's 0.95.
		near(_lateral(b), 0.397 if bump_on else 0.835, 0.003, "the other car, bump %s" % bump_on)


func test_a_soft_push_toward_the_hedge_stops_at_the_roads_edge() -> void:
	for bump_on: bool in [false, true]:
		var a := _car("a", -0.79)
		var b := _car("b", -0.75)
		_push(bump_on, a, b)
		check(_lateral(a) >= -0.7951, "bump %s: its side into the hedge, at %s" % [bump_on, _lateral(a)])
		check(_lateral(a) <= -0.789, "bump %s: moved inward, at %s" % [bump_on, _lateral(a)])


func test_a_hop_toward_the_grass_stops_at_the_roads_edge() -> void:
	# The other car closes at 1.4 x sin 30 = 0.7, so they hop: 0.125 each over 0.2 s, 1.025 unheld.
	var a := _car("a", 0.9)
	var b := _car("b", 0.66, 30.0)
	_push(true, a, b, 14)
	near(_lateral(a), 0.95, 0.002, "the bumped car")


func test_a_car_on_the_grass_is_pushed_no_farther_than_its_strip() -> void:
	for bump_on: bool in [false, true]:
		var a := _car("a", 1.43)
		var b := _car("b", 1.39)
		_push(bump_on, a, b)
		# 1.43 + 0.065 = 1.495 unheld; the strip ends at 1.45.
		near(_lateral(a), 1.45, 0.002, "bump %s" % bump_on)


func test_a_pushed_car_at_the_grass_edge_is_not_on_grass_or_slowed() -> void:
	for bump_on: bool in [false, true]:
		var a := _car("a", 0.94)
		_push(bump_on, a, _car("b", 0.9))
		a.step(DT, Steer.Kind.NONE, _b(), Help.Help.OFF)
		check(not a.edges.on_grass(), "bump %s: on grass at %s" % [bump_on, _lateral(a)])
		near(a.speed, 1.4, 1e-6, "speed, bump %s" % bump_on)


# A car that has held right for 0.35 s drifts; set `lateral` out, along the road.
func _drifting(lateral: float) -> RallyCar:
	var a := _car("a", 0.0)
	for i in 21:
		a.step(DT, Steer.Kind.RIGHT, _b(), Help.Help.OFF)
	var at := _car("a", lateral)
	a.x = at.x
	a.y = at.y
	a.heading = at.heading
	return a


func test_a_push_to_the_hedge_is_no_wall_hit_and_ends_no_drift() -> void:
	for bump_on: bool in [false, true]:
		var a := _drifting(-0.79)
		check(a.drifting(), "not drifting to begin with")
		_push(bump_on, a, _car("b", -0.75))
		var events := a.step(DT, Steer.Kind.RIGHT, _b(), Help.Help.OFF)
		check(not events.has(RallyCar.Event.WALL_BUMP), "bump %s: a wall hit" % bump_on)
		eq(a.edges.wall_hits, 0, "wall hits, bump %s" % bump_on)
		check(a.drifting(), "bump %s: the drift ended" % bump_on)
