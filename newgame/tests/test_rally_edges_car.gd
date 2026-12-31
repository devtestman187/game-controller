## A car at the edges of loop_b: the hedge's wall, the grass, the floor under a held stick, help, and jumps. The car is
## put beside the left straight at (0, 4.2) of the look sketch (hedge on its left, grass on its right) unless told.
## Speeds by hand: cruise 1.4; wall 0.9 x 1.4 = 1.26; grass 0.62 x 1.4 = 0.868.
extends "res://tests/rally/rally_case.gd"

const RallyCar := preload("res://scripts/rally/rally_car.gd")
const RallyTrack := preload("res://scripts/rally/rally_track.gd")
const Steer := preload("res://scripts/rally/steer.gd")
const Help := preload("res://scripts/rally/steering_help.gd")

const DT := 1.0 / 60.0
const SHIFT := Vector2(1.55, 1.8)
const LEFT := -1.0
const RIGHT := 1.0


func _b() -> RallyTrack:
	return RallyTrack.by_id("loop_b")


func _straight() -> float:
	return _b().nearest_progress(SHIFT.x, 4.2 + SHIFT.y)


## A car `lateral` right of the road's middle at `progress`, turned `turn_deg` from along the road (right positive).
func _car(lateral: float, turn_deg: float, progress := -1.0, pace := 1.0) -> RallyCar:
	var p := _straight() if progress < 0.0 else progress
	var at := _b().point_beside(p, lateral)
	var t := _b().tangent_at(p)
	return RallyCar.new("p", at.x, at.y, atan2(t.y, t.x) + deg_to_rad(turn_deg), pace)


func _lateral(car: RallyCar) -> float:
	return _b().lateral_offset(car.x, car.y)


## How far the nose is from along the road, in radians.
func _off_road_angle(car: RallyCar) -> float:
	var t := _b().tangent_at(_b().nearest_progress(car.x, car.y))
	return absf(angle_difference(car.heading, atan2(t.y, t.x)))


func _run(car: RallyCar, steer: Steer.Kind, seconds: float, help := Help.Help.OFF) -> Array[RallyCar.Event]:
	var seen: Array[RallyCar.Event] = []
	for i in roundi(seconds / DT):
		seen.append_array(car.step(DT, steer, _b(), help))
	return seen


# Steps until the car meets the wall (at most 2 s).
func _to_wall(car: RallyCar, steer := Steer.Kind.NONE) -> bool:
	for i in 120:
		if car.step(DT, steer, _b(), Help.Help.OFF).has(RallyCar.Event.WALL_BUMP):
			return true
	return false


func test_the_wall_turns_the_nose_along_the_road_in_0_15_s() -> void:
	var car := _car(-0.8,-90.0)
	check(_to_wall(car), "no wall hit")
	_run(car, Steer.Kind.NONE, 0.0667)
	check(_off_road_angle(car) > 0.3, "turned at once, %s rad left after 0.08 s" % _off_road_angle(car))
	_run(car, Steer.Kind.NONE, 0.1)
	near(_off_road_angle(car), 0.0, 0.02, "nose after 0.18 s")


func test_the_wall_sets_the_car_0_15_back_smoothly() -> void:
	var car := _car(-0.8,-45.0)
	check(_to_wall(car), "no wall hit")
	# The hedge holds the car's side: its middle stops 0.155 inside the road's edge.
	near(_lateral(car), -0.845, 0.02, "at the wall")
	var last := _lateral(car)
	var largest := 0.0
	for i in 30:
		car.step(DT, Steer.Kind.NONE, _b(), Help.Help.OFF)
		largest = maxf(largest, absf(_lateral(car) - last))
		last = _lateral(car)
	near(_lateral(car), -0.695, 0.03, "set back")
	check(largest < 0.03, "a jump of %s in one step" % largest)


func test_the_wall_costs_a_tenth_of_the_speed_for_0_3_s() -> void:
	var car := _car(-0.8,-45.0)
	check(_to_wall(car), "no wall hit")
	near(car.speed, 1.26, 1e-6, "at the hit")
	_run(car, Steer.Kind.NONE, 0.25)
	near(car.speed, 1.26, 1e-6, "after 0.25 s")
	_run(car, Steer.Kind.NONE, 0.1)
	near(car.speed, 1.4, 1e-6, "after 0.35 s")


func test_holding_into_the_wall_is_one_hit_and_slides_at_90_percent() -> void:
	var car := _car(-0.5, -45.0)
	var seen := _run(car, Steer.Kind.LEFT, 3.0)
	eq(seen.count(RallyCar.Event.WALL_BUMP), 1, "hits")
	eq(car.edges.wall_hits, 1, "hits the look reads")
	near(car.speed, 1.26, 1e-6, "still sliding")
	check(_lateral(car) >= -1.0 - 1e-6, "past the wall: %s" % _lateral(car))
	near(_off_road_angle(car), 0.0, 0.05, "along the road")


func test_leaving_the_wall_and_coming_back_is_a_second_hit() -> void:
	var car := _car(-0.8,-45.0)
	check(_to_wall(car), "no wall hit")
	_run(car, Steer.Kind.NONE, 0.2)
	_run(car, Steer.Kind.RIGHT, 0.25)
	_run(car, Steer.Kind.LEFT, 0.25)
	_run(car, Steer.Kind.NONE, 0.8)
	check(_lateral(car) < -0.545 or car.edges.wall_hits > 1, "never came back: %s" % _lateral(car))
	_run(car, Steer.Kind.LEFT, 1.0)
	eq(car.edges.wall_hits, 2, "hits")


func test_the_wall_tells_the_look_where_it_was_touched() -> void:
	var car := _car(-0.8,-90.0)
	check(_to_wall(car), "no wall hit")
	eq(car.edges.wall_hit_side, LEFT, "side")
	var touched := Vector2(car.edges.wall_hit_x, car.edges.wall_hit_y)
	near(_b().lateral_offset(touched.x, touched.y), -0.845, 0.02, "touched where the car's side meets the hedge")


func test_a_wall_hit_ends_a_drift_but_not_a_boost() -> void:
	var car := _car(-0.3, -20.0)
	# Held for 0.45 s the car drifts (0.3 s), then it is put at the wall.
	_run(car, Steer.Kind.LEFT, 0.45)
	check(car.drifting(), "no drift to end")
	car.grant_boost(2.0)
	var at := _b().point_beside(_straight(), -1.05)
	car.x = at.x
	car.y = at.y
	var events := car.step(DT, Steer.Kind.LEFT, _b(), Help.Help.OFF)
	check(events.has(RallyCar.Event.WALL_BUMP), "no hit: %s" % [events])
	check(not car.drifting(), "drift goes on")
	# 1.4 x 1.5 x 0.9 = 1.89.
	near(car.speed, 1.89, 1e-6, "boosted and slowed")


func test_on_the_grass_the_car_runs_at_62_percent_until_0_2_s_after_the_return() -> void:
	var car := _car(1.2, 0.0)
	_run(car, Steer.Kind.NONE, 0.05)
	near(car.speed, 0.868, 1e-6, "on the grass")
	check(car.edges.on_grass(), "not told it is on grass")
	eq(car.edges.grass_side, RIGHT, "side")
	var back := _b().point_beside(_b().nearest_progress(car.x, car.y), 0.0)
	car.x = back.x
	car.y = back.y
	_run(car, Steer.Kind.NONE, 0.15)
	check(not car.edges.on_grass(), "still told it is on grass")
	check(car.edges.slowed_by_grass(), "not slow 0.15 s after")
	near(car.speed, 0.868, 1e-6, "0.15 s after")
	_run(car, Steer.Kind.NONE, 0.1)
	near(car.speed, 1.4, 1e-6, "0.25 s after")


func test_the_grass_ends_a_drift() -> void:
	var car := _car(0.5, 20.0)
	_run(car, Steer.Kind.RIGHT, 0.45)
	check(car.drifting(), "no drift to end")
	var at := _b().point_beside(_straight(), 1.2)
	car.x = at.x
	car.y = at.y
	car.step(DT, Steer.Kind.RIGHT, _b(), Help.Help.OFF)
	check(not car.drifting(), "drift goes on")


func test_the_strips_end_turns_the_nose_without_a_bounce_or_a_hit() -> void:
	var car := _car(0.5, 90.0)
	var seen: Array[RallyCar.Event] = []
	var deepest := 0.0
	for i in 90:
		seen.append_array(car.step(DT, Steer.Kind.NONE, _b(), Help.Help.OFF))
		deepest = maxf(deepest, _lateral(car))
	# Half the road 1 and the depth 0.45.
	near(deepest, 1.45, 0.01, "farthest")
	near(_lateral(car), 1.45, 0.02, "stays there: no bounce")
	near(_off_road_angle(car), 0.0, 0.02, "nose")
	eq(seen.count(RallyCar.Event.WALL_BUMP), 0, "wall hits")


func test_a_car_on_the_grass_cannot_circle_round_under_a_held_stick() -> void:
	var car := _car(0.5, 0.0)
	var backward := 0
	for i in 180:
		car.step(DT, Steer.Kind.RIGHT, _b(), Help.Help.OFF)
		var t := _b().tangent_at(_b().nearest_progress(car.x, car.y))
		backward += int(cos(car.heading) * t.x + sin(car.heading) * t.y < -0.95)
	eq(backward, 0, "steps driving back along the road")


func test_the_stick_held_outward_keeps_half_the_way_from_any_angle_in_every_help() -> void:
	# The left straight, a leg of the notch and the bend at the top left.
	var spots: Array[float] = [_straight(), _b().nearest_progress(7.2 + SHIFT.x, 5.8 + SHIFT.y),
			_b().nearest_progress(0.556 + SHIFT.x, 0.556 + SHIFT.y)]
	for help: Help.Help in [Help.Help.OFF, Help.Help.LIGHT, Help.Help.STRONG]:
		for pace: float in [1.0, 2.0]:
			var worst := INF
			var at := ""
			for spot in spots:
				for side: float in [LEFT, RIGHT]:
					for angle: float in [0.0, 15.0, 30.0, 45.0, 60.0, 75.0, 90.0]:
						var way := _way_held(spot, side, angle, help, pace)
						# Against a free car: cruise x 3 s.
						var share := way / (1.4 * pace * 3.0)
						if share < worst:
							worst = share
							at = "tile %.0f side %s angle %s" % [spot, side, angle]
			check(worst >= 0.5, "help %d pace %s: worst way %.2f of a free car at %s, want 0.5" % [help, pace, worst, at])


# The way along the road in 3 s from half a tile toward `side`, the nose `angle` toward it, the stick held that way:
# each step's move along the road's heading there. (Not the progress: on the outside of a bend any car's progress is
# slower, as its way round is longer.)
func _way_held(spot: float, side: float, angle: float, help: Help.Help, pace: float) -> float:
	var car := _car(0.5 * side, angle * side, spot, pace)
	var held := Steer.Kind.RIGHT if side > 0.0 else Steer.Kind.LEFT
	var way := 0.0
	for i in 180:
		var from := Vector2(car.x, car.y)
		car.step(DT, held, _b(), help)
		var t := _b().tangent_at(_b().nearest_progress(car.x, car.y))
		way += (Vector2(car.x, car.y) - from).dot(Vector2(t.x, t.y))
	return way


func test_every_help_lets_a_car_steer_back_from_the_grass() -> void:
	for help: Help.Help in [Help.Help.OFF, Help.Help.LIGHT, Help.Help.STRONG]:
		var car := _car(1.3, 0.0)
		_run(car, Steer.Kind.NONE, 0.2, help)
		_run(car, Steer.Kind.LEFT, 0.8, help)
		# 0.3 past the edge; steering at 2 rad/s turns it back well inside 0.8 s.
		check(_lateral(car) < 1.0, "help %d: still %s out" % [help, _lateral(car)])


func test_an_airborne_car_is_held_at_the_edges_and_slows_on_landing_on_grass() -> void:
	var car := _car(1.3, 0.0)
	car.take_off(1.0, 0.0)
	car.fly(DT, _b())
	near(car.speed, 1.4, 1e-6, "in the air over grass")
	check(not car.edges.on_grass(), "on grass in the air")
	car.land()
	car.step(DT, Steer.Kind.NONE, _b(), Help.Help.OFF)
	near(car.speed, 0.868, 1e-6, "landed")
	var far := _car(1.6, 0.0)
	far.take_off(1.0, 0.0)
	far.fly(DT, _b())
	near(_lateral(far), 1.45, 0.01, "held at the strip's end")
	var walled := _car(-1.2, 0.0)
	walled.take_off(1.0, 0.0)
	var events := walled.fly(DT, _b())
	near(_lateral(walled), -0.845, 0.01, "held at the wall")
	check(events.has(RallyCar.Event.WALL_BUMP), "no hit in the air: %s" % [events])
