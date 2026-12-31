## The bump: two cars that touch at more than a gentle closing speed (0.4 tiles/s) hop apart. On a road so wide that
## no car meets a wall, unless a test says otherwise. A body is 0.553 tiles wide; a bump opens a pair by 0.1 tiles
## more, half each, over 0.2 s (12 steps of 1/60 s); the same pair bumps again 0.9 s (54 steps) later at the earliest, and only once it has been apart for 0.15 s.
extends "res://tests/rally/rally_car_case.gd"

const Bump := preload("res://scripts/rally/rally_bump.gd")
const RallySettings := preload("res://scripts/rally/rally_settings.gd")
const RallySimEvent := preload("res://scripts/rally/rally_sim_event.gd")
const RallySim := preload("res://scripts/rally/rally_sim.gd")
const RallySlot := preload("res://scripts/rally/rally_slot.gd")
const RampSpec := preload("res://scripts/rally/rally_ramp.gd")
const RampView := preload("res://scripts/race/race_ramps.gd")
const RaceSession := preload("res://scripts/race/race_session.gd")
const NEAR := 1e-5


## A track that counts how often it is asked where a point lies.
class AskedTrack extends "res://tests/rally/timed_track.gd":
	var asked := 0
	## Segments measured for all of those questions.
	var looked := 0

	func _nearest(x: float, y: float) -> PackedFloat64Array:
		asked += 1
		var found := super(x, y)
		looked += _search.looked
		return found


func _bump(track: RallyTrack = null, ramps := false) -> Bump:
	var rules := RallySettings.new()
	rules.bump = true
	rules.ramps = ramps
	return Bump.new(wide() if track == null else track, rules)


# A car of the usual speed, 1.4 tiles/s.
func _car(id: String, x: float, y: float, heading := 0.0) -> RallyCar:
	return RallyCar.new(id, x, y, heading)


# Runs `steps` steps of the contact alone (the cars do not drive) and returns every event.
func _run(bump: Bump, cars: Array[RallyCar], steps: int) -> Array[RallySimEvent]:
	var out: Array[RallySimEvent] = []
	for i in steps:
		out.append_array(bump.step(DT, cars))
	return out


func _who(events: Array[RallySimEvent]) -> Array:
	var out := []
	for event in events:
		eq(event.kind, RallyCar.Event.BUMP, "kind")
		out.append([event.id, event.other_id])
	return out


# Side by side 0.25 apart, noses turned toward each other: they close at 2 * 1.4 * sin(0.2) = 0.556 tiles/s.
func _converging(y := 2.0) -> Array[RallyCar]:
	return [_car("a", 5.0, y, 0.2), _car("b", 5.0, y + 0.25, -0.2)]


func test_a_bump_parts_the_pair_at_once_and_a_tenth_of_a_tile_more_and_turns_and_slows_nobody() -> void:
	var cars := _converging()
	var bump := _bump()
	_run(bump, cars, 2)
	check(cars[1].y - cars[0].y >= 0.553, "a body apart after two steps, not %s" % (cars[1].y - cars[0].y))
	_run(bump, cars, 10)
	var gap := cars[1].y - cars[0].y
	check(gap >= 0.653, "and the hop's 0.1 by 0.2 s, not %s" % gap)
	near(cars[0].y + cars[1].y, 4.25, 0.02, "half each")
	_run(bump, cars, 12)
	near(cars[1].y - cars[0].y, gap, NEAR, "apart, so no more")
	eq([cars[0].heading, cars[1].heading, cars[0].speed, cars[1].speed], [0.2, -0.2, 1.4, 1.4], "headings, speeds")


func test_a_gentle_touch_parts_with_no_bump() -> void:
	# 2 * 1.4 * sin(0.14) = 0.3907 tiles/s is gentle; 2 * 1.4 * sin(0.15) = 0.4184 is a bump.
	var gentle: Array[RallyCar] = [_car("a", 5.0, 2.0, 0.14), _car("b", 5.0, 2.45, -0.14)]
	eq(_who(_run(_bump(), gentle, 2)), [], "gentle")
	check(gentle[1].y - gentle[0].y >= 0.553, "a body apart, not %s" % (gentle[1].y - gentle[0].y))
	var harder: Array[RallyCar] = [_car("a", 5.0, 2.0, 0.15), _car("b", 5.0, 2.45, -0.15)]
	eq(_bump().step(DT, harder).size(), 2, "past gentle")


func test_the_one_closing_in_is_the_bumper() -> void:
	# Behind and faster: 2.8 against 1.4, both heading right.
	var cars: Array[RallyCar] = [_car("front", 5.2, 2.0), _car("rear", 5.0, 2.0)]
	cars[1].speed = 2.8
	eq(_who(_bump().step(DT, cars)), [["rear", "front"]], "from behind")
	# Beside: only b turns in, 1.4 * sin(0.4) = 0.545.
	var beside: Array[RallyCar] = [_car("a", 5.0, 2.0), _car("b", 5.0, 2.45, -0.4)]
	eq(_who(_bump().step(DT, beside)), [["b", "a"]], "from the side")


func test_cars_closing_near_equally_both_bump() -> void:
	eq(_who(_bump().step(DT, _converging())), [["a", "b"], ["b", "a"]], "both")


func test_a_pair_bumps_at_most_once_in_0_9_s() -> void:
	var bump := _bump()
	var at_steps: Array[int] = []
	var apart: Array[RallyCar] = [_car("a", 5.0, 2.0), _car("b", 5.0, 4.0)]
	for i in 130:
		# Into the same touch every 20 steps, and well apart in between.
		if not bump.step(DT, _converging() if i % 20 == 0 else apart).is_empty():
			at_steps.append(i)
	eq(at_steps, [0, 60, 120] as Array[int], "steps with a bump")


func test_a_pair_that_stays_in_each_others_way_bumps_once() -> void:
	var bump := _bump()
	var at_steps: Array[int] = []
	for i in 120:
		# Put back into the same touch before every step.
		if not bump.step(DT, _converging()).is_empty():
			at_steps.append(i)
	eq(at_steps, [0] as Array[int], "steps with a bump")


func test_a_car_in_the_air_is_never_bumped_and_stops_sliding() -> void:
	var cars := _converging()
	cars[1].take_off(1.0, 0.0)
	eq(_who(_run(_bump(), cars, 12)), [], "in the air")
	near(cars[0].y, 2.0, NEAR, "a")
	near(cars[1].y, 2.25, NEAR, "b")
	var later := _converging()
	var bump := _bump()
	_run(bump, later, 6)
	var held := [later[0].x, later[0].y, later[1].x, later[1].y]
	later[1].take_off(1.0, 0.0)
	_run(bump, later, 6)
	eq([later[0].x, later[0].y, later[1].x, later[1].y], held, "both stop when b takes off")


func test_a_pair_apart_asks_the_track_nothing() -> void:
	# Far apart, and nose to tail just past the 1.193 tiles where they no longer touch.
	for x: float in [9.0, 1.2]:
		var track := AskedTrack.new()
		var cars: Array[RallyCar] = [_car("a", 0.0, 2.0), _car("b", x, 2.0)]
		eq(_who(_run(_bump(track, true), cars, 12)), [], "no bump at %s apart" % x)
		eq(track.asked, 0, "times the track is asked at %s apart" % x)
		eq([cars[0].x, cars[0].y, cars[1].x, cars[1].y], [0.0, 2.0, x, 2.0], "places at %s apart" % x)


# Halving a stopped move asks 18 spots a car, all within a step's push: only the few segments that can be closest along
# it are measured, where a cell of the grid lists three times as many.
func test_a_slide_stopped_at_the_wall_measures_few_segments_a_question() -> void:
	var track := AskedTrack.new()
	var cars := _pair_on(track, 3.5, -0.9)
	_run(_bump(track), cars, 12)
	check(track.asked > Bump.HALVINGS, "the slide was never stopped: %d questions" % track.asked)
	check(track.looked <= 6 * track.asked, "%d segments for %d questions" % [track.looked, track.asked])


func test_from_behind_the_front_car_gains_at_most_0_05_tiles_and_the_rear_one_loses_nothing() -> void:
	# 0.9 apart, nose into tail: the middles are past the 0.64 where the two would be side by side.
	var cars: Array[RallyCar] = [_car("rear", 5.0, 2.0), _car("front", 5.9, 2.0)]
	cars[0].speed = 2.8
	_run(_bump(), cars, 30)
	near(cars[1].x, 5.95, NEAR, "front")
	near(cars[0].x, 5.0, NEAR, "rear")
	check(absf(cars[1].y - cars[0].y) >= 0.45,"and they part sideways: %s" % absf(cars[1].y - cars[0].y))


func test_a_side_bump_between_turned_cars_takes_nobody_back() -> void:
	var cars := _converging()
	var from: Array[Vector2] = [Vector2(cars[0].x, cars[0].y), Vector2(cars[1].x, cars[1].y)]
	var bump := _bump()
	for i in 12:
		bump.step(DT, cars)
		for c in 2:
			var moved := Vector2(cars[c].x, cars[c].y) - from[c]
			check(moved.dot(Vector2.from_angle(cars[c].heading)) >= -NEAR, "car %d taken back at step %d" % [c, i])


# A car `lateral` tiles right of the middle, its nose turned `turn` radians right of the road.
func _on_road(track: RallyTrack, id: String, progress: float, lateral: float, turn: float) -> RallyCar:
	var at := track.point_beside(progress, lateral)
	var along := track.tangent_at(progress)
	return _car(id, at.x, at.y, atan2(along.y, along.x) + turn)


# Two cars side by side, a on the left, noses turned toward each other.
func _pair_on(track: RallyTrack, progress: float, left: float) -> Array[RallyCar]:
	return [_on_road(track, "a", progress, left, 0.2), _on_road(track, "b", progress, left + 0.25, -0.2)]


# 3.5 tiles along loop_a is on its straight top; the road reaches 1.0 from the middle and the wall margin 0.95.
func test_the_slide_stops_short_of_the_wall_margin_and_the_other_car_goes_farther() -> void:
	var cars := _pair_on(loop_a(), 3.5, -0.9)
	_run(_bump(loop_a()), cars, 12)
	var out := loop_a().distance_to_centerline(cars[0].x, cars[0].y)
	check(out > 0.9499 and out <= 0.95, "a stops at the margin, not %s out" % out)
	var apart := loop_a().lateral_offset(cars[1].x, cars[1].y) - loop_a().lateral_offset(cars[0].x, cars[0].y)
	check(apart >= 0.553, "b takes what a could not: %s apart" % apart)


func test_a_car_beside_a_ramp_is_never_slid_onto_it() -> void:
	# The ramp covers the right half from 0.9375 before its lip at 4.0.
	var track := RallyTrack.new("ramped", Data.loop_a_waypoints(), [], [], 0.0)
	track.road_width = 100.0
	track.ramps = [RampSpec.new(4.0, 1.0, 1.0)]
	var cars := _pair_on(track, 3.5, -0.3)
	_run(_bump(track, true), cars, 12)
	var side := track.lateral_offset(cars[1].x, cars[1].y)
	check(side <= 0.0 and side > -0.001, "b stops beside the ramp, not %s" % side)
	# 1.7 before the lip is short of the ramp, so the same slide crosses the middle.
	var clear := _pair_on(track, 2.3, -0.3)
	_run(_bump(track, true), clear, 12)
	check(track.lateral_offset(clear[1].x, clear[1].y) > 0.075, "no ramp beside")


func test_the_ramps_stretch_is_the_one_drawn() -> void:
	eq(Bump.Rules.BUMP_RAMP_LONG_TILES, RampView.LONG_TILES, "length")


func test_three_cars_in_a_row_part_into_a_row() -> void:
	var cars: Array[RallyCar] = [_car("a", 5.0, 2.0, 0.3), _car("b", 5.0, 2.25), _car("c", 5.0, 2.5, -0.3)]
	var events := _who(_run(_bump(), cars, 30))
	check(events.has(["a", "b"]) and events.has(["c", "b"]), "the outer two bump: %s" % [events])
	check(cars[1].y - cars[0].y >= 0.54 and cars[2].y - cars[1].y >= 0.54,
			"a, b, c at %s, %s, %s" % [cars[0].y, cars[1].y, cars[2].y])


func test_the_bare_rules_have_no_bump_and_the_race_has_it_on_both_loops() -> void:
	eq(RallySettings.new().bump, false, "bare")
	for track_id: String in ["loop_a", "loop_b"]:
		var options := RaceSession.Options.new()
		options.track_id = track_id
		eq(RaceSession.new(options, 1).sim.settings.bump, true, track_id)


func test_the_sim_reports_a_bump_and_only_with_the_setting() -> void:
	for on: bool in [false, true]:
		var rules := RallySettings.new()
		rules.bump = on
		var slots: Array[RallySlot] = [RallySlot.new("a"), RallySlot.new("b")]
		var sim := RallySim.new(wide(), slots, rules, func() -> float: return 0.5)
		for id: String in ["a", "b"]:
			var car := sim.cars[id]
			car.x = 5.0
			car.y = 2.0 if id == "a" else 2.25
			car.heading = 0.2 if id == "a" else -0.2
		var seen := []
		for event in sim.step(DT, {}):
			if event.kind == RallyCar.Event.BUMP:
				seen.append([event.id, event.other_id])
		eq(seen, [["a", "b"], ["b", "a"]] if on else [], "bump %s" % on)
