## Driving, the steer ramp, walls, steering help and lap counting of one car. Cases and numbers are those of today's
## packages/rally_game/test/rally_car_test.dart and of the RallyRules values.
extends "res://tests/rally/rally_car_case.gd"


func test_no_input_drives_straight_at_cruise_speed() -> void:
	var car := new_car()
	drive(car, Steer.Kind.NONE, 1.0)
	near(car.x, 5.5 + 1.4, 1e-6, "x after 1 s")
	near(car.y, 2.5, 1e-9, "y")
	near(car.speed, 1.4, 1e-9, "speed")


func test_the_speed_setting_scales_cruise_and_turning() -> void:
	var car := RallyCar.new("p", 5.5, 2.5, 0.0, 2.0)
	near(car.speed, 2.8, 1e-9, "speed at the start")
	car.step(DT, Steer.Kind.RIGHT, wide())
	# First step: 0.6 of 2 rad/s, times 2 for the speed.
	near(car.heading, 0.6 * 2.0 * 2.0 * DT, 1e-9, "heading")


func test_steer_ramps_from_60_percent_to_full_over_0_3_s() -> void:
	var car := new_car()
	near(car.steer_factor(Steer.Kind.RIGHT), 0.6, 1e-9, "at once")
	car.step(DT, Steer.Kind.RIGHT, wide())
	near(car.heading, 0.6 * 2.0 * DT, 1e-9, "first step turn")
	var half := new_car()
	drive(half, Steer.Kind.RIGHT, 0.15)
	near(half.steer_factor(Steer.Kind.RIGHT), 0.8, 1e-6, "after 0.15 s")
	var full := new_car()
	drive(full, Steer.Kind.RIGHT, 0.35)
	near(full.steer_factor(Steer.Kind.RIGHT), 1.0, 1e-9, "after 0.35 s")


func test_release_and_a_direction_change_restart_the_ramp() -> void:
	var car := new_car()
	drive(car, Steer.Kind.RIGHT, 0.3)
	car.step(DT, Steer.Kind.NONE, wide())
	near(car.steer_factor(Steer.Kind.RIGHT), 0.6, 1e-9, "after release")
	drive(car, Steer.Kind.RIGHT, 0.3)
	near(car.steer_factor(Steer.Kind.LEFT), 0.6, 1e-9, "the other side")
	car.step(DT, Steer.Kind.LEFT, wide())
	near(car.steer_factor(Steer.Kind.LEFT), 0.6 + 0.4 * DT / 0.3, 1e-6, "one step left")


func test_left_turns_the_other_way() -> void:
	var car := new_car()
	car.step(DT, Steer.Kind.LEFT, wide())
	near(car.heading, -0.6 * 2.0 * DT, 1e-9, "heading")


func test_a_wall_bump_puts_the_car_on_the_edge_and_ends_the_drift() -> void:
	var track := loop_a()
	var car := drifting_car()
	drive(car, Steer.Kind.RIGHT, 0.7)
	eq(car.drift_tier(), 1, "level before the wall")
	var at := track.nearest_progress(5.5, 2.5)
	# 1.1 tiles right of the middle of a road 2 tiles wide: 0.1 past the edge.
	var beside := track.point_beside(at, 1.1)
	car.x = beside.x
	car.y = beside.y
	var events := car.step(DT, Steer.Kind.RIGHT, track)
	check(car.bumped, "bumped")
	check(events.has(RallyCar.Event.WALL_BUMP), "wall bump event: got %s" % [events])
	check(not car.drifting(), "the drift ends")
	check(track.is_on_road(car.x, car.y), "back on the road")
	near(track.lateral_offset(car.x, car.y), 1.0, 0.05, "on the right edge")
	car.step(DT, Steer.Kind.NONE, track)
	near(car.boost_remaining, 0.0, 0.0, "no boost after release")


func test_a_wall_bump_costs_15_percent_speed_for_half_a_second() -> void:
	var car := new_car()
	car.y = 3.6
	car.step(DT, Steer.Kind.NONE, loop_a())
	check(car.bumped, "bumped")
	near(car.speed, 1.4 * 0.85, 1e-9, "slowed")
	car.y = 2.5
	drive(car, Steer.Kind.NONE, 0.6, loop_a())
	check(not car.bumped, "not bumped later")
	near(car.speed, 1.4, 1e-9, "recovered")


## A car on the centerline (or `lateral` right of it) at progress 5, 0.5 rad off the road, stepped once for 0.1 s.
## Returns how much the heading changed.
func _help_turn(help: SteeringHelp.Help, lateral: float, track: RallyTrack) -> float:
	var spot := track.point_beside(5.0, lateral)
	var along := track.tangent_at(5.0)
	var start := atan2(along.y, along.x) + 0.5
	var car := RallyCar.new("p", spot.x, spot.y, start)
	car.step(0.1, Steer.Kind.NONE, track, help)
	return car.heading - start


func test_strong_help_eases_an_unsteered_car_toward_the_road() -> void:
	# 0.6 rad/s for 0.1 s.
	near(_help_turn(SteeringHelp.Help.STRONG, 0.0, wide()), -0.06, 1e-9, "strong")
	near(_help_turn(SteeringHelp.Help.LIGHT, 0.0, wide()), 0.0, 1e-9, "light")
	near(_help_turn(SteeringHelp.Help.OFF, 0.0, wide()), 0.0, 1e-9, "off")


func test_help_turns_a_scraping_car_back_but_off_does_not() -> void:
	# 0.96 right of the middle is within 0.05 of the edge; 3 rad/s for 0.1 s.
	near(_help_turn(SteeringHelp.Help.LIGHT, 0.96, loop_a()), -0.3, 1e-9, "light")
	near(_help_turn(SteeringHelp.Help.OFF, 0.96, loop_a()), 0.0, 1e-9, "off")


func test_a_car_behind_the_line_has_a_negative_race_distance() -> void:
	var spot := loop_a().point_at(-0.5)
	var car := RallyCar.new("p", spot.x, spot.y, 0.0)
	near(car.race_distance(loop_a()), -0.5, 1e-6, "behind the line")


func _put(car: RallyCar, progress: float) -> int:
	var spot := loop_a().point_at(progress)
	car.x = spot.x
	car.y = spot.y
	return car.track_distance(loop_a())


func test_a_lap_counts_once_however_often_the_line_is_crossed() -> void:
	var car := RallyCar.new("p", 0.0, 0.0, 0.0)
	var length := loop_a().length()
	eq(_put(car, -0.5), 0, "start behind the line")
	eq(_put(car, 10.0), 0, "a third round")
	eq(_put(car, 25.0), 0, "two thirds round")
	eq(_put(car, length + 0.5), 1, "over the line")
	eq(_put(car, length - 0.5), 0, "back over it")
	eq(_put(car, length + 0.5), 0, "over it again")
	eq(car.laps_completed, 1, "laps")
	near(car.race_distance(loop_a()), length + 0.5, 1e-6, "followed distance")
