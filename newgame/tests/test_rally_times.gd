## Lap times, splits and the time behind first. A made-up lap of 10 tiles: a mark every 0.5 tiles, so 20 to a lap, and
## every distance used here is a mark. A time of -1 is "none yet".
extends "res://tests/case.gd"

const RallyTimes := preload("res://scripts/rally/rally_times.gd")
const CarTimes := preload("res://scripts/rally/rally_car_times.gd")
const RaceSession := preload("res://scripts/race/race_session.gd")
const Options := preload("res://scripts/race/race_options.gd")
const Steer := preload("res://scripts/rally/steer.gd")

const LAP := 10.0
const NONE := -1.0
const NEAR := 1e-6


func _times(laps := 5) -> RallyTimes:
	return RallyTimes.new(LAP, laps, ["a", "b", "c"] as Array[String])


func _near(got: float, want: float, what: String) -> void:
	check(absf(got - want) < NEAR, "%s: got %s, want %s" % [what, got, want])


func test_the_first_lap_has_a_time_and_a_best_and_no_split() -> void:
	var times := _times()
	times.note("a", -0.5, 0.25)
	eq(times.of("a").last_s, NONE, "no lap before the line")
	eq(times.of("a").best_s, NONE, "no best before the line")
	times.note("a", LAP, 6.0)
	# Lap 1 counts from the start signal at 0.
	_near(times.of("a").last_s, 6.0, "last")
	_near(times.of("a").best_s, 6.0, "best")
	eq(times.of("a").has_split, false, "split on lap 1")


func test_last_best_and_split_follow_each_lap_at_the_line() -> void:
	var times := _times()
	var car := times.of("a")
	times.note("a", LAP, 5.0)
	# Lap 2: 9 - 5 = 4, which is 1 faster than lap 1.
	times.note("a", 2 * LAP, 9.0)
	_near(car.last_s, 4.0, "last after lap 2")
	_near(car.best_s, 4.0, "best after lap 2")
	eq(car.has_split, true, "split after lap 2")
	_near(car.split_s, -1.0, "split after lap 2")
	times.note("a", 2.5 * LAP, 11.0)
	_near(car.last_s, 4.0, "last holds between lines")
	# Lap 3: 13.5 - 9 = 4.5, which is 0.5 slower than lap 2; the best stays.
	times.note("a", 3 * LAP, 13.5)
	_near(car.last_s, 4.5, "last after lap 3")
	_near(car.best_s, 4.0, "best after lap 3")
	_near(car.split_s, 0.5, "split after lap 3")


func test_going_back_over_the_line_times_no_lap_again() -> void:
	var times := _times()
	times.note("a", LAP, 5.0)
	times.note("a", LAP - 0.5, 6.0)
	times.note("a", LAP, 7.0)
	_near(times.of("a").last_s, 5.0, "last")
	eq(times.of("a").has_split, false, "split")


func test_the_gap_is_blank_until_the_first_car_has_passed_the_place() -> void:
	var times := _times()
	times.note("a", -0.5, 0.25)
	times.note("b", -1.0, 0.25)
	eq(times.of("a").gap_s, NONE, "a behind the line")
	eq(times.of("b").gap_s, NONE, "b behind the line")
	times.note("a", 0.0, 0.5)
	times.note("b", -0.5, 1.0)
	eq(times.of("a").gap_s, NONE, "the first car has none")
	eq(times.of("b").gap_s, NONE, "b not yet at a place a has passed")
	# a was at the line at 0.5: 1.5 - 0.5 = 1.
	times.note("b", 0.0, 1.5)
	_near(times.of("b").gap_s, 1.0, "b at the line")


func test_a_lapped_car_is_timed_against_the_same_total_distance_not_the_same_spot() -> void:
	var times := _times()
	times.note("a", 5.0, 2.5)
	times.note("a", 15.0, 7.5)
	times.note("a", 25.0, 12.5)
	# b is at total distance 5, where a was at 2.5: 10 - 2.5 = 7.5. a's latest time at the same spot would be too new.
	times.note("b", 5.0, 10.0)
	_near(times.of("b").gap_s, 7.5, "lapped car")
	# A lap on, b is at total distance 15, where a was at 7.5 (not at the 2.5 of the lap before): 20 - 7.5 = 12.5.
	times.note("b", 15.0, 20.0)
	_near(times.of("b").gap_s, 12.5, "lapped car, a lap on")


func test_the_gap_follows_a_change_of_leader() -> void:
	var times := _times()
	times.note("a", 5.0, 2.0)
	times.note("b", 5.0, 3.0)
	_near(times.of("b").gap_s, 1.0, "b behind a")
	# b goes by and is first to 6.
	times.note("b", 6.0, 3.5)
	eq(times.of("b").gap_s, NONE, "b leads")
	times.note("a", 6.0, 4.0)
	_near(times.of("a").gap_s, 0.5, "a behind b")


func test_after_the_finish_the_times_stand_still() -> void:
	var times := _times(1)
	times.note("a", LAP, 5.0)
	times.note("b", LAP, 7.0)
	# A finished car stays where it is while the race goes on.
	times.note("a", LAP, 20.0)
	times.note("b", LAP, 20.0)
	eq(times.of("a").gap_s, NONE, "winner's gap")
	_near(times.of("b").gap_s, 2.0, "second's gap")
	_near(times.of("b").last_s, 7.0, "second's lap")
	# c still runs and is timed against the winner's passing: 8 - 5 = 3.
	times.note("c", LAP, 8.0)
	_near(times.of("c").gap_s, 3.0, "a car still running")


func test_the_memory_kept_is_bounded_by_the_laps_of_the_race() -> void:
	var times := _times(3)
	for i in 4000:
		times.note("a", i * 0.25, i * 0.1)
		times.note("b", i * 0.2, i * 0.1)
	# 3 laps of 20 marks, and the start line.
	eq(times.marks_kept(), 61, "marks kept")
	# Lap 3 ends at distance 30: sample 120 of a, at 12 s, so each of a's laps took 4 s; nothing after it counts.
	_near(times.of("a").last_s, 4.0, "last lap of the race")


# The finish line is a place every car passes, so the rules' own finish times give the values to meet.
func test_a_race_session_keeps_the_times_of_its_cars() -> void:
	var options := Options.new()
	options.laps = 2
	options.car_speed = Options.CAR_SPEED_MAX
	var session := RaceSession.new(options, 5)
	session.advance(0.1, Steer.Kind.NONE)
	eq(session.times_of("cpu1").gap_s, NONE, "gap in the countdown")
	for frame in 10000:
		if session.race_over():
			break
		session.advance(1.0 / 60.0, Steer.Kind.NONE)
	var finished: Dictionary[String, float] = session.sim.finish_times_s
	check(finished.size() >= 2, "two finishers, got %d" % finished.size())
	if finished.size() < 2:
		return
	var ids := finished.keys()
	var first: CarTimes = session.times_of(ids[0])
	var second: CarTimes = session.times_of(ids[1])
	# Lap 2 is last, lap 1 is last - split; the two add up to the finish.
	eq(first.has_split, true, "split")
	_near(2.0 * first.last_s - first.split_s, finished[ids[0]], "winner's laps add up")
	_near(second.gap_s, finished[ids[1]] - finished[ids[0]], "second's gap at the line")
	eq(first.gap_s, NONE, "winner's gap")
