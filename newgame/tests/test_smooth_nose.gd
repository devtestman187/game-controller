## A drifting car's nose turns into the corner and back out over 0.2 s of race time, where the rules' 25 degrees come and
## go within one step. So it turns at 125 degrees a second, 2.1 degrees a picture at 60.
extends "res://tests/case.gd"

const NoseEase := preload("res://scripts/race/race_nose_ease.gd")
const RaceWorld := preload("res://scripts/race/race_world.gd")
const RaceSession := preload("res://scripts/race/race_session.gd")
const Options := preload("res://scripts/race/race_options.gd")
const RallyCar := preload("res://scripts/rally/rally_car.gd")

const FULL := deg_to_rad(25.0)
const MOST_DEG := 6.0
## At speed 2 a car turns fast enough beside its nose that the nose goes on at half its rate, 62.5 / 60 = 1.04 degrees
## a picture: a car turning up to 6 by itself is drawn turning at most 7.05.
const MOST_DEG_AT_SPEED_2 := 7.05
const STEP_S := 1.0 / 60.0


func _near(got_rad: float, want_deg: float, what: String) -> void:
	check(absf(rad_to_deg(got_rad) - want_deg) < 0.01, "%s: got %.3f deg, want %.3f" % [what, rad_to_deg(got_rad),
		want_deg])


func test_the_nose_turns_in_and_out_in_a_fifth_of_a_second() -> void:
	var ease := NoseEase.new()
	_near(ease.offset(0.0, 1.0), 0.0, "straight")
	_near(ease.offset(FULL, 1.1), 12.5, "0.1 s into a drift")
	_near(ease.offset(FULL, 1.2), 25.0, "0.2 s into it")
	_near(ease.offset(FULL, 2.0), 25.0, "never past the full angle")
	_near(ease.offset(0.0, 2.1), 12.5, "0.1 s out of it")
	_near(ease.offset(0.0, 2.2), 0.0, "0.2 s out of it")


func test_a_drift_that_changes_sides_passes_through_straight() -> void:
	var ease := NoseEase.new()
	ease.offset(FULL, 1.0)
	_near(ease.offset(-FULL, 1.2), 0.0, "0.2 s after the change")
	_near(ease.offset(-FULL, 1.4), -25.0, "0.4 s after it")


func test_a_new_race_starts_with_the_nose_as_the_car_has_it() -> void:
	var ease := NoseEase.new()
	ease.offset(FULL, 1.0)
	# Only 0.05 s earlier, too little to turn back the whole way by the rate.
	_near(ease.offset(0.0, 0.95), 0.0, "an earlier time")


# The drawn car turns by the car's turn and the nose's together: 345 degrees a second at the most, 5.75 a picture.
func _a_picture_back_from_full(turned_deg: float) -> float:
	var ease := NoseEase.new()
	ease.offset(FULL, 1.0, 0.0)
	return ease.offset(0.0, 1.0 + STEP_S, deg_to_rad(turned_deg))


func test_the_nose_waits_on_a_car_turning_the_same_way() -> void:
	# The car takes 4.3 of the 5.75, which leaves the nose 1.45 of its 2.083: 25 - 1.45.
	_near(_a_picture_back_from_full(-4.3), 23.55, "beside a turn of 4.3")


func test_the_nose_never_stops_for_a_fast_turning_car() -> void:
	# A car turning 9 leaves nothing, so the nose goes at half its rate: 25 - 62.5 / 60.
	_near(_a_picture_back_from_full(-9.0), 23.958, "beside a turn of 9")


func test_the_nose_has_its_full_rate_against_the_cars_turn() -> void:
	# The two turns take from each other: 25 - 125 / 60.
	_near(_a_picture_back_from_full(4.3), 22.917, "against a turn of 4.3")


func _drawn_yaw(body: Node3D) -> float:
	var nose := -body.basis.z
	return atan2(nose.z, nose.x)


# A long race just past Go with the computer driving every car.
func _driven(world: RaceWorld, speed: float) -> RaceSession:
	var options := Options.new()
	options.laps = 100
	options.car_speed = speed
	var session := RaceSession.new(options, 11)
	session.set_away("you", true)
	while session.countdown_left_s() > 0.0:
		session.run_for(STEP_S)
	world.update(session)
	return session


func test_no_drawn_car_snaps_round_in_a_driven_minute_at_speed_1() -> void:
	await _check_a_driven_minute(1.0, MOST_DEG)


func test_no_drawn_car_snaps_round_in_a_driven_minute_at_speed_2() -> void:
	await _check_a_driven_minute(2.0, MOST_DEG_AT_SPEED_2)


# Only pictures where the car turns up to 6 degrees by itself are held to most_drawn_deg.
func _check_a_driven_minute(speed: float, most_drawn_deg: float) -> void:
	var world := RaceWorld.new()
	await mount(world, Vector2i(956, 440))
	var session := _driven(world, speed)
	var drawn: Dictionary[String, float] = {}
	var rules: Dictionary[String, float] = {}
	var turned: Dictionary[String, float] = {}
	var drifts := 0
	var snaps := 0
	var most := 0.0
	for i in 3600:
		session.run_for(STEP_S)
		world.update(session)
		for id: String in world.cars:
			var car: RallyCar = session.sim.cars[id]
			var yaw := _drawn_yaw(world.cars[id])
			if car.drifting():
				drifts += 1
			if drawn.has(id):
				var turn := absf(rad_to_deg(angle_difference(rules[id], car.heading)))
				# The picture is a step behind, so the rules' turn of the step before counts too.
				var own := maxf(turn, turned.get(id, 0.0))
				var change := absf(rad_to_deg(angle_difference(drawn[id], yaw)))
				if own <= MOST_DEG:
					most = maxf(most, change)
					snaps += 1 if change > most_drawn_deg else 0
				turned[id] = turn
			drawn[id] = yaw
			rules[id] = car.heading
	check(drifts > 60, "too few drifting pictures to show anything: %d" % drifts)
	eq(snaps, 0, "pictures with a car turned over %.2f degrees at once (most %.2f)" % [most_drawn_deg, most])
