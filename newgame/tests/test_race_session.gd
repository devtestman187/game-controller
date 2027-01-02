## One race against three computer cars, without drawing. A lap is 34.8 tiles, so 24.9 s at the usual 1.4 tiles a
## second and 5 s at speed 5; most races here run fast to keep the suite short.
extends "res://tests/case.gd"

const RaceSession := preload("res://scripts/race/race_session.gd")
const Options := preload("res://scripts/race/race_options.gd")
const RallyDriver := preload("res://scripts/rally/rally_driver.gd")
const RallyCar := preload("res://scripts/rally/rally_car.gd")
const RallySimEvent := preload("res://scripts/rally/rally_sim_event.gd")
const SteeringHelp := preload("res://scripts/rally/steering_help.gd")
const Steer := preload("res://scripts/rally/steer.gd")

## One picture at 60 a second.
const FRAME_S := 1.0 / 60.0


## What happened while a race was run to its end.
class Story:
	var takeoffs := 0
	var laps_seen: Array[int] = []
	var first_call_s := 0.0
	var call_began_at_s := 0.0
	var trace: Array[String] = []


func _options(laps: int, speed: float) -> Options:
	var options := Options.new()
	options.laps = laps
	options.car_speed = speed
	return options


# The player's script: a driver of its own, or with `hold` one steer the whole way.
func _run(session: RaceSession, hold := -1) -> Story:
	var script := RallyDriver.new(RaceSession.PLAYER_ID, 1.0, 99)
	var story := Story.new()
	# 10000 pictures are 167 s, past the hard stop of 150 s and the countdown.
	for frame in 10000:
		if session.race_over():
			break
		var steer: Steer.Kind = script.steer(session.sim) if hold < 0 else hold as Steer.Kind
		for event: RallySimEvent in session.advance(FRAME_S, steer):
			if event.kind == RallyCar.Event.TAKEOFF:
				story.takeoffs += 1
		if not story.laps_seen.has(session.lap()):
			story.laps_seen.append(session.lap())
		if story.first_call_s == 0.0 and session.last_call_left_s() > 0.0:
			story.first_call_s = session.last_call_left_s()
			story.call_began_at_s = session.sim.race_time_s
		var you: RallyCar = session.sim.cars[RaceSession.PLAYER_ID]
		story.trace.append("%.6f %.6f" % [you.x, you.y])
	return story


func test_the_race_is_loop_b_with_ramps_no_hazards_and_the_lone_player_in_front() -> void:
	var session := RaceSession.new(Options.new(), 1)
	eq(session.sim.track.id, "loop_b", "track")
	eq(session.sim.settings.ramps, true, "ramps")
	eq(session.sim.settings.hazards, false, "hazards")
	eq(session.sim.settings.countdown, true, "countdown")
	eq(session.sim.settings.laps, 5, "laps")
	eq(session.sim.cars.keys(), ["cpu1", "cpu2", "cpu3", "you"] as Array[String], "grid order")
	eq(session.drivers.keys(), ["cpu1", "cpu2", "cpu3"] as Array[String], "computer drivers")
	eq(session.lap(), 1, "lap at the start")
	# One car a row on loop_b, players before computer cars (race_start.gd), so the only player has row 0.
	eq(session.place(), 1, "place at the start")
	eq(session.bolts(), 0, "bolts at the start")
	eq(session.race_over(), false, "over at the start")
	for id: String in session.sim.cars:
		eq(session.sim.cars[id].jumps, 0, "jumps of %s" % id)


func test_the_cars_wait_out_a_3_second_countdown() -> void:
	var session := RaceSession.new(Options.new(), 2)
	var you: RallyCar = session.sim.cars["you"]
	var cpu: RallyCar = session.sim.cars["cpu1"]
	var you_from := Vector2(you.x, you.y)
	var cpu_from := Vector2(cpu.x, cpu.y)
	eq(session.countdown_left_s(), 3.0, "at the start")
	for i in 60:
		session.advance(FRAME_S, Steer.Kind.LEFT)
	check(absf(session.countdown_left_s() - 2.0) < 1e-6, "after 1 s: %s" % session.countdown_left_s())
	for i in 119:
		session.advance(FRAME_S, Steer.Kind.LEFT)
	eq([Vector2(you.x, you.y), Vector2(cpu.x, cpu.y)], [you_from, cpu_from], "frozen through step 179")
	session.advance(FRAME_S, Steer.Kind.LEFT)
	eq(session.countdown_left_s(), 0.0, "after 3 s")
	session.advance(FRAME_S, Steer.Kind.LEFT)
	check(Vector2(you.x, you.y) != you_from and Vector2(cpu.x, cpu.y) != cpu_from, "both move")


func test_time_is_run_in_steps_of_a_sixtieth() -> void:
	var session := RaceSession.new(Options.new(), 3)
	session.advance(1.0 / 30.0, Steer.Kind.NONE)
	eq(session.sim.tick, 2, "a thirtieth")
	session.advance(0.01, Steer.Kind.NONE)
	eq(session.sim.tick, 2, "0.01 is not a step yet")
	session.advance(0.01, Steer.Kind.NONE)
	eq(session.sim.tick, 3, "0.02 holds one step")
	session.advance(-1.0, Steer.Kind.NONE)
	eq(session.sim.tick, 3, "no time, no step")


# The catch-up is capped at 0.1 s, which is 6 steps.
func test_a_long_frame_runs_6_steps_at_most_and_the_rest_is_dropped() -> void:
	var session := RaceSession.new(Options.new(), 4)
	session.advance(5.0, Steer.Kind.NONE)
	eq(session.sim.tick, 6, "a 5 s frame")
	session.advance(0.0, Steer.Kind.NONE)
	eq(session.sim.tick, 6, "nothing kept")


func test_a_5_lap_race_runs_to_last_call_and_places() -> void:
	var session := RaceSession.new(_options(5, 3.0), 5)
	var story := _run(session)
	eq(session.race_over(), true, "over")
	eq(story.laps_seen, [1, 2, 3, 4, 5] as Array[int], "the player's laps")
	check(story.first_call_s > 19.9 and story.first_call_s <= 20.0, "last call from %s" % story.first_call_s)
	var order := session.places()
	var sorted := order.duplicate()
	sorted.sort()
	eq(sorted, ["cpu1", "cpu2", "cpu3", "you"] as Array[String], "every car has a place")
	eq(session.place(), order.find("you") + 1, "the player's place")
	eq(session.last_call_left_s(), 0.0, "no call after the end")
	var total := 0
	for car: RallyCar in session.sim.cars.values():
		total += car.jumps
	check(total > 0, "somebody jumped")
	eq(story.takeoffs, total, "a takeoff event for every jump")


# Left held all the way scrapes along the walls, far slower than the computer cars: over 3 laps the player falls more
# than the last call's 20 s behind the winner.
func test_the_last_call_ends_the_race_for_a_car_that_has_not_finished() -> void:
	var session := RaceSession.new(_options(3, 1.0), 6)
	var story := _run(session, Steer.Kind.LEFT)
	eq(session.race_over(), true, "over")
	eq((session.sim.cars["you"] as RallyCar).finished, false, "the player did not finish")
	eq(session.place(), 4, "last")
	eq(session.places()[3], "you", "last in the order")
	var waited := session.sim.race_time_s - story.call_began_at_s
	check(absf(waited - 20.0) < 0.05, "ended %s s after the call began" % waited)
	var tick := session.sim.tick
	session.advance(0.1, Steer.Kind.NONE)
	eq(session.sim.tick, tick, "no steps after the end")


func test_the_same_seed_gives_the_same_race() -> void:
	var traces: Array[Array] = []
	for race_seed: int in [7, 7, 8]:
		traces.append(_run(RaceSession.new(_options(1, 5.0), race_seed)).trace)
	check(traces[0].size() > 400, "a race was run: %d pictures" % traces[0].size())
	check(traces[0] == traces[1], "same seed, same race")
	check(traces[0] != traces[2], "another seed, another race")


func test_a_race_with_the_default_options() -> void:
	var session := RaceSession.new(Options.new(), 9)
	eq(session.sim.settings.speed, 2.0, "car speed")
	eq(session.sim.settings.jump_tiles, 1.0, "jump length")
	eq(session.sim.settings.help, SteeringHelp.Help.LIGHT, "help")
	eq(session.drivers["cpu1"].strength, 0.5, "strength")


# A car's cruise is 1.4 tiles a second times the speed setting.
func test_settings_past_their_ends_are_clamped_and_reach_the_sim_and_the_drivers() -> void:
	for ends: Array in [[9.0, 9.0, 9.0, 5.0, 2.0, 1.0, 7.0], [-1.0, -1.0, -1.0, 1.0, 0.5, 0.0, 1.4]]:
		var options := Options.new()
		options.car_speed = ends[0]
		options.jump_tiles = ends[1]
		options.driver_strength = ends[2]
		options.help = SteeringHelp.Help.STRONG
		var session := RaceSession.new(options, 10)
		eq(session.sim.settings.speed, ends[3], "car speed")
		eq(session.sim.settings.jump_tiles, ends[4], "jump length")
		for id in session.drivers:
			eq(session.drivers[id].strength, ends[5], "strength of %s" % id)
		for car: RallyCar in session.sim.cars.values():
			var want: float = ends[6]
			check(is_equal_approx(car.cruise, want), "cruise of %s: %s" % [car.id, car.cruise])
		eq(session.sim.settings.help, SteeringHelp.Help.STRONG, "help")
		eq(options.car_speed, ends[0], "the caller's options are left alone")


# Where the computer cars are after 20 s under this help setting, with the player's car out of their way.
func _computer_cars_after_20_s(help: SteeringHelp.Help) -> Array[Vector2]:
	var options := Options.new()
	options.help = help
	# The weakest drivers reach the walls, where help changes a car's path.
	options.driver_strength = 0.0
	var session := RaceSession.new(options, 12)
	# A car marked finished is neither moved nor pushed.
	(session.sim.cars["you"] as RallyCar).finished = true
	for i in 1200:
		session.advance(FRAME_S, Steer.Kind.NONE)
	var out: Array[Vector2] = []
	for id in session.drivers:
		var car: RallyCar = session.sim.cars[id]
		out.append(Vector2(car.x, car.y))
	return out


func test_the_steering_help_setting_leaves_the_computer_cars_alone() -> void:
	var usual := _computer_cars_after_20_s(SteeringHelp.Help.LIGHT)
	eq(_computer_cars_after_20_s(SteeringHelp.Help.OFF), usual, "with help off")
	eq(_computer_cars_after_20_s(SteeringHelp.Help.STRONG), usual, "with strong help")


# Holding nothing from the grid: only the help can turn the player's car, so the setting shows in its path.
func test_the_steering_help_setting_reaches_the_players_car() -> void:
	var ends: Array[Vector2] = []
	for help: SteeringHelp.Help in [SteeringHelp.Help.OFF, SteeringHelp.Help.STRONG]:
		var options := Options.new()
		options.help = help
		var session := RaceSession.new(options, 12)
		for i in 600:
			session.advance(FRAME_S, Steer.Kind.NONE)
		var you: RallyCar = session.sim.cars["you"]
		ends.append(Vector2(you.x, you.y))
	check(ends[0].distance_to(ends[1]) > 0.1, "off and strong end apart: %s" % [ends])


# All four cars over the line on one tick with the same bolts: the grid's last seat is the player's, and it is first.
func test_an_exact_tie_at_the_finish_goes_to_the_player() -> void:
	var session := RaceSession.new(Options.new(), 13)
	for id in RaceSession.GRID:
		session.sim.finish_ticks[id] = 500
		(session.sim.cars[id] as RallyCar).bolts = 2
	eq(session.places(), ["you", "cpu1", "cpu2", "cpu3"] as Array[String], "all level")
	eq(session.place(), 1, "the player's place")
	(session.sim.cars["cpu2"] as RallyCar).bolts = 3
	eq(session.places(), ["cpu2", "you", "cpu1", "cpu3"] as Array[String], "more bolts still win")
	session.sim.finish_ticks["cpu3"] = 499
	eq(session.places()[0], "cpu3", "an earlier finish still wins")


func test_the_start_line_names_every_setting() -> void:
	var options := Options.new()
	options.car_speed = 2.0
	options.jump_tiles = 1.5
	options.driver_strength = 0.25
	options.help = SteeringHelp.Help.OFF
	options.laps = 3
	eq(RaceSession.new(options, 11).start_line(),
			"race: track loop_b, seed 11, laps 3, ramps on, hazards off, countdown on, car speed 2.00, "
			+ "car size 1.00, jump length 1.50, driver strength 0.25, steering help off, drift normal, new drift off, "
			+ "timer scale 1.00", "start line")
