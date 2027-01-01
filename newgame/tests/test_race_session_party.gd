## The race for several players: who gets which car, whose inputs steer it and who drives it while they are away.
extends "res://tests/case.gd"

const RaceSession := preload("res://scripts/race/race_session.gd")
const RacePlayer := preload("res://scripts/race/race_player.gd")
const Options := preload("res://scripts/race/race_options.gd")
const RallyCar := preload("res://scripts/rally/rally_car.gd")
const Steer := preload("res://scripts/rally/steer.gd")

const STEP_S := 1.0 / 60.0
## The 3 s countdown in steps.
const COUNTDOWN_STEPS := 180
## Ten thousand steps are 167 s, past the hard stop and the countdown.
const MOST_STEPS := 10000


func _players(ids: Array[String]) -> Array[RacePlayer]:
	var out: Array[RacePlayer] = []
	for i in ids.size():
		out.append(RacePlayer.new(ids[i], i))
	return out


func _short_race() -> Options:
	var options := Options.new()
	options.laps = 1
	options.car_speed = 5.0
	return options


func _spots(session: RaceSession) -> Array[Vector2]:
	var out: Array[Vector2] = []
	for car: RallyCar in session.sim.cars.values():
		out.append(Vector2(car.x, car.y))
	return out


func _steps(session: RaceSession, count: int) -> void:
	for i in count:
		session.run_for(STEP_S)


func test_one_player_gets_the_last_place_behind_three_computer_cars_on_loop_a() -> void:
	var options := Options.new()
	options.track_id = "loop_a"
	var session := RaceSession.new(options, 1, _players(["s2"]))
	eq(session.sim.cars.keys(), ["cpu1", "cpu2", "cpu3", "s2"] as Array[String], "grid")
	eq(session.drivers.keys(), ["cpu1", "cpu2", "cpu3"] as Array[String], "computer cars")
	eq(session.place(), 4, "the player's place")
	eq([session.lap(), session.bolts()], [1, 0], "the player's lap and bolts")


func test_two_to_four_players_race_alone_in_seat_order() -> void:
	for ids: Array in [["a", "b"], ["a", "b", "c", "d"]]:
		var typed: Array[String] = []
		typed.assign(ids)
		var session := RaceSession.new(Options.new(), 1, _players(typed))
		eq(session.sim.cars.keys(), typed, "grid of %d" % typed.size())
		eq(session.drivers.size(), 0, "computer cars with %d players" % typed.size())


func test_a_fifth_player_gets_no_car() -> void:
	var session := RaceSession.new(Options.new(), 1, _players(["a", "b", "c", "d", "e"]))
	eq(session.sim.cars.keys(), ["a", "b", "c", "d"] as Array[String], "the first 4 in seat order")


# RIGHT turns the heading up and LEFT down. A quarter second after Go: by half a second the two outer cars are at the
# road's edge, where the nose is turned back along the road.
func test_each_players_input_steers_that_players_car() -> void:
	var session := RaceSession.new(Options.new(), 2, _players(["a", "b", "c", "d"]))
	_steps(session, COUNTDOWN_STEPS)
	var from: Array[float] = []
	for id: String in ["a", "b", "c", "d"]:
		from.append((session.sim.cars[id] as RallyCar).heading)
	session.set_input("a", Steer.Kind.LEFT)
	session.set_input("b", Steer.Kind.RIGHT)
	session.set_input("c", Steer.Kind.RIGHT)
	session.set_input("d", Steer.Kind.LEFT)
	_steps(session, 15)
	var turned: Array[int] = []
	for i in 4:
		var car: RallyCar = session.sim.cars[["a", "b", "c", "d"][i]]
		var by := wrapf(car.heading - from[i], -PI, PI)
		turned.append(1 if by > 0.2 else (-1 if by < -0.2 else 0))
	eq(turned, [-1, 1, 1, -1] as Array[int], "which way each car turned")


# The same inputs, taken at the same steps: one race run a step a call, one three steps a call.
func test_the_same_inputs_at_the_same_steps_give_the_same_race() -> void:
	var fine := RaceSession.new(_short_race(), 3, _players(["a", "b"]))
	var coarse := RaceSession.new(_short_race(), 3, _players(["a", "b"]))
	var kinds: Array[Steer.Kind] = [Steer.Kind.NONE, Steer.Kind.RIGHT, Steer.Kind.NONE, Steer.Kind.LEFT]
	var differed := 0
	var turns := 0
	while turns < MOST_STEPS / 3 and not fine.race_over():
		for session: RaceSession in [fine, coarse]:
			session.set_input("a", kinds[(turns / 7) % 4])
			session.set_input("b", kinds[(turns / 11) % 4])
		_steps(fine, 3)
		coarse.run_for(3 * STEP_S)
		differed += 0 if _spots(fine) == _spots(coarse) else 1
		turns += 1
	check(turns > 100, "a race was run: %d" % turns)
	eq(differed, 0, "pictures that differ")
	eq(fine.sim.tick, coarse.sim.tick, "steps")


func test_an_away_player_is_ignored_and_steers_again_when_back() -> void:
	var left := RaceSession.new(Options.new(), 4, _players(["a", "b"]))
	var right := RaceSession.new(Options.new(), 4, _players(["a", "b"]))
	for session: RaceSession in [left, right]:
		_steps(session, COUNTDOWN_STEPS)
		session.set_away("a", true)
	left.set_input("a", Steer.Kind.LEFT)
	right.set_input("a", Steer.Kind.RIGHT)
	_steps(left, 300)
	_steps(right, 300)
	eq(_spots(left), _spots(right), "away: what a holds changes nothing")
	left.set_away("a", false)
	right.set_away("a", false)
	_steps(left, 30)
	_steps(right, 30)
	check(_spots(left)[0].distance_to(_spots(right)[0]) > 0.1, "back: what a holds steers again")


# A lone player who is away from the start leaves four computer-driven cars, with computer cars on grid places 1 to 3.
# Several players who are all away must drive just the same, whatever strength the settings ask of computer cars.
# Both races are loop_a's, where the start follows the seats whoever is a player. No kick here: a stand-in is not
# thrown by a bump and a computer car is.
func test_an_away_car_drives_as_a_computer_car_of_half_strength_on_that_grid_place() -> void:
	var usual := _short_race()
	usual.track_id = "loop_a"
	usual.bump_strength = 0.0
	var alone := RaceSession.new(usual, 5)
	var strong := _short_race()
	strong.track_id = "loop_a"
	strong.driver_strength = 1.0
	strong.bump_strength = 0.0
	var party := RaceSession.new(strong, 5, _players(["a", "b", "c", "d"]))
	alone.set_away(RaceSession.PLAYER_ID, true)
	for id: String in ["a", "b", "c", "d"]:
		party.set_away(id, true)
	var differed := 0
	for i in MOST_STEPS:
		_steps(alone, 1)
		_steps(party, 1)
		differed += 0 if _spots(alone) == _spots(party) else 1
	eq(differed, 0, "steps that differ")


func test_a_race_with_everybody_away_runs_to_the_end() -> void:
	var session := RaceSession.new(_short_race(), 6, _players(["a", "b", "c"]))
	for id: String in ["a", "b", "c"]:
		session.set_away(id, true)
	_steps(session, MOST_STEPS)
	eq(session.race_over(), true, "over")
	eq(session.sim.finish_ticks.size() > 0, true, "somebody crossed the line")
	var order := session.places()
	order.sort()
	eq(order, ["a", "b", "c"] as Array[String], "every car has a place")


func test_an_unknown_id_changes_nothing() -> void:
	var plain := RaceSession.new(Options.new(), 7, _players(["a", "b"]))
	var poked := RaceSession.new(Options.new(), 7, _players(["a", "b"]))
	poked.set_input("cpu1", Steer.Kind.LEFT)
	poked.set_input("z", Steer.Kind.RIGHT)
	poked.set_away("z", true)
	_steps(plain, 400)
	_steps(poked, 400)
	eq(_spots(poked), _spots(plain), "the cars")
	eq(poked.sim.cars.keys(), ["a", "b"] as Array[String], "no new car")


# Both over the line on one step with the same bolts: the lower seat is first. A lone player wins a tie, as before.
func test_a_tie_goes_to_the_lower_seat_and_each_player_has_a_place() -> void:
	var session := RaceSession.new(Options.new(), 8, _players(["a", "b"]))
	for id: String in ["a", "b"]:
		session.sim.finish_ticks[id] = 500
	eq(session.places(), ["a", "b"] as Array[String], "level")
	eq([session.place_of("a"), session.place_of("b")], [1, 2], "each player's place")
	(session.sim.cars["b"] as RallyCar).bolts = 3
	eq([session.bolts_of("a"), session.bolts_of("b")], [0, 3], "each player's bolts")
	eq([session.lap_of("a"), session.lap_of("b")], [1, 1], "each player's lap")
	var alone := RaceSession.new(Options.new(), 8, _players(["s3"]))
	for id: String in ["cpu1", "cpu2", "cpu3", "s3"]:
		alone.sim.finish_ticks[id] = 500
	eq(alone.places()[0], "s3", "a lone player")
