## Drifting and boosts of one car. Cases and numbers are those of today's rally_car_test.dart and
## rally_drift_timing_test.dart.
extends "res://tests/rally/rally_car_case.gd"

const DriftTiming := preload("res://scripts/rally/drift_timing.gd")


func test_a_drift_starts_after_0_3_s_of_one_steer() -> void:
	var car := new_car()
	drive(car, Steer.Kind.RIGHT, 0.28)
	check(not car.drifting(), "not at 0.28 s")
	drive(car, Steer.Kind.RIGHT, 0.04)
	check(car.drifting(), "drifting at 0.32 s")
	eq(car.drift_direction(), Steer.Kind.RIGHT, "direction")


func test_a_broken_hold_starts_over() -> void:
	var car := new_car()
	drive(car, Steer.Kind.RIGHT, 0.25)
	car.step(DT, Steer.Kind.NONE, wide())
	drive(car, Steer.Kind.RIGHT, 0.2)
	check(not car.drifting(), "drifting after a broken hold")


func test_a_car_at_60_percent_of_cruise_does_not_drift() -> void:
	var car := new_car()
	car.speed_scale = 0.6
	drive(car, Steer.Kind.RIGHT, 1.0)
	near(car.speed, 1.4 * 0.6, 1e-9, "speed")
	check(not car.drifting(), "drifting at 60%")
	car.speed_scale = 0.7
	car.step(DT, Steer.Kind.RIGHT, wide())
	check(car.drifting(), "drifting at 70%")


func test_a_drift_turns_almost_as_tight_as_grip_and_points_the_nose_25_degrees_in() -> void:
	var car := drifting_car()
	var before := car.heading
	car.step(DT, Steer.Kind.RIGHT, wide())
	# Full steer is 2 rad/s; a drift keeps 0.85 of it.
	near(car.heading - before, 2.0 * 0.85 * DT, 1e-9, "turn per step")
	near(car.drift_nose_offset_rad(), 25.0 * PI / 180.0, 1e-9, "nose right")
	near(drifting_car(Steer.Kind.LEFT).drift_nose_offset_rad(), -25.0 * PI / 180.0, 1e-9, "nose left")
	near(new_car().drift_nose_offset_rad(), 0.0, 0.0, "nose without a drift")


func test_level_1_comes_at_0_3_s_and_level_2_at_1_2_s() -> void:
	var car := drifting_car()
	eq(car.drift_tier(), 0, "at the start")
	drive(car, Steer.Kind.RIGHT, 0.27)
	eq(car.drift_tier(), 0, "0.27 s")
	drive(car, Steer.Kind.RIGHT, 0.06)
	eq(car.drift_tier(), 1, "0.33 s")
	drive(car, Steer.Kind.RIGHT, 0.84)
	eq(car.drift_tier(), 1, "1.17 s")
	near(car.drift_charge(), 1.17 / 1.2, 0.02, "charge below level 2")
	drive(car, Steer.Kind.RIGHT, 0.06)
	eq(car.drift_tier(), 2, "1.23 s")
	near(car.drift_charge(), 1.0, 0.0, "charge held at 1")


func test_each_level_is_one_event_on_the_step_it_comes() -> void:
	var car := drifting_car()
	var seen: Array[RallyCar.Event] = []
	for i in 90:
		seen.append_array(car.step(DT, Steer.Kind.RIGHT, wide()))
	eq(seen, [RallyCar.Event.DRIFT_TIER_1, RallyCar.Event.DRIFT_TIER_2] as Array[RallyCar.Event], "events")


func test_catch_up_charges_the_drift_faster() -> void:
	var car := drifting_car()
	car.drift_charge_factor = 1.25
	car.step(DT, Steer.Kind.RIGHT, wide())
	near(car.drift_seconds(), 1.25 * DT, 1e-9, "drift time after one step")


## Drifts for `seconds`, releases with `then`, and returns the car.
func _released(seconds: float, then := Steer.Kind.NONE) -> RallyCar:
	var car := drifting_car()
	drive(car, Steer.Kind.RIGHT, seconds)
	var events := car.step(DT, then, wide())
	check(not car.drifting(), "the release ends the drift")
	eq(events.has(RallyCar.Event.RELEASE_BOOST), car.boost_remaining > 0.0, "boost event")
	return car


func test_release_at_level_1_boosts_0_6_s_by_half() -> void:
	var car := _released(0.6)
	near(car.boost_remaining, 0.6, 1e-9, "boost")
	near(car.speed, 2.1, 1e-9, "boosted speed")
	drive(car, Steer.Kind.NONE, 0.55)
	near(car.speed, 2.1, 1e-9, "still boosted")
	drive(car, Steer.Kind.NONE, 0.1)
	near(car.speed, 1.4, 1e-9, "over")


func test_release_at_level_2_boosts_1_2_s() -> void:
	var car := _released(1.3, Steer.Kind.LEFT)
	near(car.boost_remaining, 1.2, 1e-9, "boost")
	drive(car, Steer.Kind.NONE, 1.15)
	near(car.speed, 2.1, 1e-9, "still boosted")
	drive(car, Steer.Kind.NONE, 0.1)
	near(car.speed, 1.4, 1e-9, "over")


func test_release_before_level_1_gives_no_boost() -> void:
	var car := _released(0.25)
	near(car.boost_remaining, 0.0, 0.0, "boost")
	near(car.speed, 1.4, 1e-9, "speed")


func test_boosts_do_not_stack_and_the_longer_one_wins() -> void:
	var car := new_car()
	car.grant_boost(1.5)
	car.grant_boost(0.6)
	near(car.boost_remaining, 1.5, 0.0, "the longer stays")
	car.grant_boost(2.0)
	near(car.boost_remaining, 2.0, 0.0, "a longer one replaces")
	car.step(DT, Steer.Kind.NONE, wide())
	near(car.speed, 2.1, 1e-9, "speed")


func test_the_three_drift_settings_have_the_owner_numbers() -> void:
	var want: Dictionary[int, Array] = {
		DriftTiming.Timing.QUICK: [0.2, 0.25],
		DriftTiming.Timing.NORMAL: [0.3, 0.3],
		DriftTiming.Timing.SLOW: [0.45, 0.5],
	}
	for timing: int in want:
		near(DriftTiming.hold_s(timing), want[timing][0], 0.0, "hold of setting %d" % timing)
		near(DriftTiming.tier_1_s(timing), want[timing][1], 0.0, "level 1 of setting %d" % timing)


func test_the_slow_setting_starts_and_charges_later() -> void:
	var car := new_car()
	car.drift_timing = DriftTiming.Timing.SLOW
	drive(car, Steer.Kind.RIGHT, 0.43)
	check(not car.drifting(), "not at 0.43 s")
	drive(car, Steer.Kind.RIGHT, 0.05)
	check(car.drifting(), "drifting at 0.48 s")
	drive(car, Steer.Kind.RIGHT, 0.4)
	eq(car.drift_tier(), 0, "0.4 s of drift")
