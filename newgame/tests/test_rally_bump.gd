## The bump: two cars that touch at more than a gentle closing speed hop apart. On a road so wide that no car meets a
## wall, unless a test says otherwise. A car's gap is 0.3 tiles; a bump opens a pair by 0.25 tiles, half each, over
## 0.2 s (12 steps of 1/60 s); the same pair bumps again 0.6 s (36 steps) later at the earliest.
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


func _bump(track: RallyTrack = null, computers: Array[String] = [], ramps := false) -> Bump:
	var rules := RallySettings.new()
	rules.bump = true
	rules.ramps = ramps
	return Bump.new(wide() if track == null else track, rules, computers)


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


func test_a_bump_opens_the_pair_a_quarter_tile_in_0_2_s_and_turns_and_slows_nobody() -> void:
	var cars := _converging()
	var bump := _bump()
	_run(bump, cars, 6)
	# Half the time, half the way: each has moved 0.0625.
	near(cars[0].y, 1.9375, NEAR, "a after 0.1 s")
	near(cars[1].y, 2.3125, NEAR, "b after 0.1 s")
	_run(bump, cars, 6)
	near(cars[0].y, 1.875, NEAR, "a after 0.2 s")
	near(cars[1].y, 2.375, NEAR, "b after 0.2 s")
	_run(bump, cars, 12)
	near(cars[1].y - cars[0].y, 0.5, NEAR, "apart, so no more")
	eq([cars[0].heading, cars[1].heading, cars[0].speed, cars[1].speed], [0.2, -0.2, 1.4, 1.4], "headings, speeds")


func test_a_gentle_touch_only_gets_the_soft_push() -> void:
	# 2 * 1.4 * sin(0.1) = 0.2795 tiles/s is gentle; 2 * 1.4 * sin(0.115) = 0.3213 is a bump.
	var gentle: Array[RallyCar] = [_car("a", 5.0, 2.0, 0.1), _car("b", 5.0, 2.25, -0.1)]
	eq(_who(_bump().step(DT, gentle)), [], "gentle")
	# The soft push: a quarter of the 0.05 overlap each.
	near(gentle[0].y, 1.9875, NEAR, "soft push")
	var harder: Array[RallyCar] = [_car("a", 5.0, 2.0, 0.115), _car("b", 5.0, 2.25, -0.115)]
	eq(_bump().step(DT, harder).size(), 2, "past gentle")


func test_the_one_closing_in_is_the_bumper() -> void:
	# Behind and faster: 2.8 against 1.4, both heading right.
	var cars: Array[RallyCar] = [_car("front", 5.2, 2.0), _car("rear", 5.0, 2.0)]
	cars[1].speed = 2.8
	eq(_who(_bump().step(DT, cars)), [["rear", "front"]], "from behind")
	# Beside: only b turns in, 1.4 * sin(0.4) = 0.545.
	var beside: Array[RallyCar] = [_car("a", 5.0, 2.0), _car("b", 5.0, 2.25, -0.4)]
	eq(_who(_bump().step(DT, beside)), [["b", "a"]], "from the side")


func test_cars_closing_near_equally_both_bump() -> void:
	eq(_who(_bump().step(DT, _converging())), [["a", "b"], ["b", "a"]], "both")


func test_a_pair_bumps_at_most_once_in_0_6_s() -> void:
	var bump := _bump()
	var at_steps: Array[int] = []
	for i in 80:
		# Put back into the same touch before every step.
		if not bump.step(DT, _converging()).is_empty():
			at_steps.append(i)
	eq(at_steps, [0, 36, 72] as Array[int], "steps with a bump")


func test_a_car_in_the_air_is_never_bumped_and_stops_sliding() -> void:
	var cars := _converging()
	cars[1].take_off(1.0, 0.0)
	eq(_who(_run(_bump(), cars, 12)), [], "in the air")
	near(cars[0].y, 2.0, NEAR, "a")
	near(cars[1].y, 2.25, NEAR, "b")
	var later := _converging()
	var bump := _bump()
	_run(bump, later, 6)
	later[1].take_off(1.0, 0.0)
	_run(bump, later, 6)
	near(later[0].y, 1.9375, NEAR, "a stops when b takes off")
	near(later[1].y, 2.3125, NEAR, "b stops in the air")


func test_a_pair_apart_asks_the_track_nothing() -> void:
	# Far apart, and exactly at the 0.3 tiles where they no longer touch.
	for x: float in [9.0, 0.3]:
		var track := AskedTrack.new()
		var cars: Array[RallyCar] = [_car("a", 0.0, 2.0), _car("b", x, 2.0)]
		eq(_who(_run(_bump(track, [], true), cars, 12)), [], "no bump at %s apart" % x)
		eq(track.asked, 0, "times the track is asked at %s apart" % x)
		eq([cars[0].x, cars[0].y, cars[1].x, cars[1].y], [0.0, 2.0, x, 2.0], "places at %s apart" % x)


# Halving a stopped move asks 18 spots a car, all within a step's slide of 0.01 tile: only the few segments that can be
# closest along it are measured, where a cell of the grid lists three times as many.
func test_a_slide_stopped_at_the_wall_measures_few_segments_a_question() -> void:
	var track := AskedTrack.new()
	var cars := _pair_on(track, 3.5, -0.9)
	_run(_bump(track), cars, 12)
	check(track.asked > Bump.HALVINGS, "the slide was never stopped: %d questions" % track.asked)
	check(track.looked <= 6 * track.asked, "%d segments for %d questions" % [track.looked, track.asked])


func test_from_behind_the_front_car_gains_at_most_0_05_tiles() -> void:
	var cars: Array[RallyCar] = [_car("rear", 5.0, 2.0), _car("front", 5.2, 2.0)]
	cars[0].speed = 2.8
	_run(_bump(), cars, 12)
	near(cars[1].x, 5.25, NEAR, "front")
	# The rear car takes its own half, 0.125.
	near(cars[0].x, 4.875, NEAR, "rear")


func test_a_computer_car_never_moves_a_player_back() -> void:
	# The player runs into a computer car: the computer car gains its 0.05, the player keeps their place.
	var cars: Array[RallyCar] = [_car("p", 5.0, 2.0), _car("cpu", 5.2, 2.0)]
	cars[0].speed = 2.8
	_run(_bump(null, ["cpu"] as Array[String]), cars, 12)
	near(cars[0].x, 5.0, NEAR, "player")
	near(cars[1].x, 5.25, NEAR, "computer")
	# A gentle touch too: the soft push may not take the player back either.
	var soft: Array[RallyCar] = [_car("p", 5.0, 2.0), _car("cpu", 5.2, 2.0)]
	_run(_bump(null, ["cpu"] as Array[String]), soft, 1)
	near(soft[0].x, 5.0, NEAR, "player, gentle")
	near(soft[1].x, 5.225, NEAR, "computer, gentle")


func test_a_car_whose_player_is_away_counts_as_a_computer_car() -> void:
	for away: bool in [true, false]:
		var bump := _bump()
		bump.set_away("x", away)
		var cars: Array[RallyCar] = [_car("p", 5.0, 2.0), _car("x", 5.2, 2.0)]
		cars[0].speed = 2.8
		_run(bump, cars, 12)
		# Away: the player keeps their place. Back at the controls: the two share the hop, 0.125 back.
		near(cars[0].x, 5.0 if away else 4.875, NEAR, "player, other away %s" % away)


# A car `lateral` tiles right of the middle, its nose turned `turn` radians right of the road.
func _on_road(track: RallyTrack, id: String, progress: float, lateral: float, turn: float) -> RallyCar:
	var at := track.point_beside(progress, lateral)
	var along := track.tangent_at(progress)
	return _car(id, at.x, at.y, atan2(along.y, along.x) + turn)


# Two cars side by side, a on the left, noses turned toward each other.
func _pair_on(track: RallyTrack, progress: float, left: float) -> Array[RallyCar]:
	return [_on_road(track, "a", progress, left, 0.2), _on_road(track, "b", progress, left + 0.25, -0.2)]


# 3.5 tiles along loop_a is on its straight top; the road reaches 1.0 from the middle and the wall margin 0.95.
func test_the_slide_stops_short_of_the_wall_margin() -> void:
	var cars := _pair_on(loop_a(), 3.5, -0.9)
	var from := Vector2(cars[1].x, cars[1].y)
	_run(_bump(loop_a()), cars, 12)
	var out := loop_a().distance_to_centerline(cars[0].x, cars[0].y)
	check(out > 0.9499 and out <= 0.95, "a stops at the margin, not %s out" % out)
	near(from.distance_to(Vector2(cars[1].x, cars[1].y)), 0.125, NEAR, "b slides its own half")


func test_a_car_beside_a_ramp_is_never_slid_onto_it() -> void:
	# The ramp covers the right half from 0.9375 before its lip at 4.0.
	var track := RallyTrack.new("ramped", Data.loop_a_waypoints(), [], [], 0.0)
	track.road_width = 100.0
	track.ramps = [RampSpec.new(4.0, 1.0, 1.0)]
	var cars := _pair_on(track, 3.5, -0.3)
	_run(_bump(track, [], true), cars, 12)
	var side := track.lateral_offset(cars[1].x, cars[1].y)
	check(side <= 0.0 and side > -0.001, "b stops beside the ramp, not %s" % side)
	# 1.7 before the lip is short of the ramp, so the same slide crosses the middle.
	var clear := _pair_on(track, 2.3, -0.3)
	_run(_bump(track, [], true), clear, 12)
	near(track.lateral_offset(clear[1].x, clear[1].y), 0.075, 1e-3, "no ramp beside")


func test_the_ramps_stretch_is_the_one_drawn() -> void:
	eq(Bump.Rules.BUMP_RAMP_LONG_TILES, RampView.LONG_TILES, "length")


func test_three_cars_in_a_row_bump_in_pairs_and_the_middle_one_stays() -> void:
	var cars: Array[RallyCar] = [_car("a", 5.0, 2.0, 0.3), _car("b", 5.0, 2.25), _car("c", 5.0, 2.5, -0.3)]
	eq(_who(_bump().step(DT, cars)), [["a", "b"], ["c", "b"]], "the outer two bump")
	var bump := _bump()
	cars = [_car("a", 5.0, 2.0, 0.3), _car("b", 5.0, 2.25), _car("c", 5.0, 2.5, -0.3)]
	_run(bump, cars, 12)
	near(cars[0].y, 1.875, NEAR, "a")
	near(cars[1].y, 2.25, NEAR, "b")
	near(cars[2].y, 2.625, NEAR, "c")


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
