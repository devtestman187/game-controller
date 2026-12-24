## One Rally of a party: who is in it, and the result it gives back by player number, with who counts as away.
## The phones of the race stay gone, so the stand-ins drive; whether a player is here is the party's flag, which the
## test turns as it likes.
extends "res://tests/join_case.gd"

const HostRace := preload("res://scripts/join/host_race.gd")
const PartyRally := preload("res://scripts/party/party_rally.gd")
const Player := preload("res://scripts/party/party_player.gd")
const Result := preload("res://scripts/party/party_result.gd")
const RaceSession := preload("res://scripts/race/race_session.gd")
const Options := preload("res://scripts/race/race_options.gd")
const RallyCar := preload("res://scripts/rally/rally_car.gd")
const SteeringHelp := preload("res://scripts/rally/steering_help.gd")

const SEED := 3
## 100 s of race in pictures of 100 ms: far past the end of a one-lap race, so a race that hangs fails.
const MOST_PICTURES := 1000

var race: HostRace
var rally := PartyRally.new()
var players: Array[Player] = []
var result: Result


func _init() -> void:
	super()
	race = HostRace.new(func(_seat: int, _message: Message) -> bool: return true)


func _options() -> Options:
	var options := Options.new()
	options.laps = 1
	options.car_speed = 5.0
	return options


# Player n + 10 sits on seat n, so a number is never a seat.
func _players(count: int) -> void:
	for seat in range(1, count + 1):
		var player := Player.new()
		player.number = seat + 10
		player.seat = seat
		player.here = true
		players.append(player)


func _start(count: int, options: Options = null) -> bool:
	_players(count)
	return rally.start(race, options if options != null else _options(), SEED, players)


func _picture() -> void:
	race.step(100)
	result = rally.read(race.session, players)


func _finished(id: String) -> bool:
	var car: RallyCar = race.session.sim.cars[id]
	return car.finished


# Runs until the named car has crossed the line; false when it never does.
func _until_finished(id: String) -> bool:
	for i in MOST_PICTURES:
		_picture()
		if _finished(id):
			return true
	return false


func _to_the_end() -> void:
	for i in MOST_PICTURES:
		if result != null:
			return
		_picture()


# The first car over the line in the run of this seed, found by running it: its id and its player.
func _first_over() -> Player:
	for i in MOST_PICTURES:
		_picture()
		for player in players:
			if _finished(race.car_of(player.number)):
				return player
	return null


func test_it_starts_the_partys_players_on_loop_b() -> void:
	var options := _options()
	options.track_id = "loop_a"
	eq(_start(2, options), true, "started")
	if race.session == null:
		return
	eq(race.session.sim.track.id, "loop_b", "the track")
	eq([race.car_of(11), race.car_of(12)], ["s1", "s2"], "their cars")


func test_a_party_without_players_starts_nothing() -> void:
	race.joined(1, 11)
	eq(_start(0), false, "not started")
	check(race.session == null, "no race")


func test_one_player_races_three_computer_cars_which_are_0() -> void:
	if not _start(1):
		check(false, "started")
		return
	_picture()
	check(result == null, "no result while the race runs")
	_to_the_end()
	check(result != null, "a result")
	if result == null:
		return
	var sorted_places := result.places.duplicate()
	sorted_places.sort()
	eq(sorted_places, [0, 0, 0, 11] as Array[int], "three computer cars and the player")
	eq([result.kind, result.teams], [Result.Game.RALLY, Result.Teams.NONE], "a Rally, each for themself")


func test_the_winner_whose_phone_sleeps_after_the_finish_keeps_the_win() -> void:
	if not _start(2):
		check(false, "started")
		return
	var winner := _first_over()
	check(winner != null, "a car finished")
	if winner == null:
		return
	check(result == null, "the other car still races")
	winner.here = false
	_to_the_end()
	check(result != null, "a result")
	if result == null:
		return
	eq(result.places[0], winner.number, "first")
	check(not result.away.has(winner.number), "not away")


func test_a_phone_away_at_the_finish_is_away_even_when_back_before_the_end() -> void:
	if not _start(2):
		check(false, "started")
		return
	players[0].here = false
	players[1].here = false
	var first := _first_over()
	check(first != null and result == null, "one car finished, one races")
	if first == null:
		return
	players[0].here = true
	players[1].here = true
	_to_the_end()
	check(result != null, "a result")
	if result != null:
		eq(result.away, [first.number] as Array[int], "only the one who had finished")


# Player 12's phone is in the race and nobody steers, without steering help: their car bumps along far slower than
# the stand-in that drives player 11's. Over 10 laps it is more than the 20 s of the last call behind.
func _start_with_one_slow() -> bool:
	var options := _options()
	options.laps = 10
	options.help = SteeringHelp.Help.OFF
	race.joined(2, 12)
	return _start(2, options)


func test_an_unfinished_player_is_judged_when_the_race_is_over() -> void:
	if not _start_with_one_slow():
		check(false, "started")
		return
	players[1].here = false
	check(_until_finished("s1"), "the stand-in finishes")
	check(result == null and not _finished("s2"), "seat 2 has not finished")
	players[1].here = true
	_to_the_end()
	check(result != null, "a result")
	if result == null:
		return
	check(not _finished("s2"), "seat 2 never finished")
	eq(result.away, [] as Array[int], "back before the end: the place counts")


func test_an_unfinished_player_gone_at_the_end_is_away() -> void:
	if not _start_with_one_slow():
		check(false, "started")
		return
	check(_until_finished("s1"), "the stand-in finishes")
	players[1].here = false
	_to_the_end()
	check(result != null, "a result")
	if result != null:
		eq(result.away, [12] as Array[int], "away")
		eq(result.places, [11, 12] as Array[int], "both have a place")


func test_the_result_stays_as_it_was_judged() -> void:
	if not _start(1):
		check(false, "started")
		return
	_to_the_end()
	check(result != null, "a result")
	if result == null:
		return
	players[0].here = false
	_picture()
	eq(result.away, [] as Array[int], "judged once")


func test_the_race_for_one_without_a_host_gives_the_same_kind_of_result() -> void:
	_players(1)
	rally.watch_alone(11)
	var session := RaceSession.new(_options(), SEED)
	session.set_away(RaceSession.PLAYER_ID, true)
	for i in MOST_PICTURES:
		session.run_for(0.1)
		result = rally.read(session, players)
		if result != null:
			break
	check(result != null, "a result")
	if result == null:
		return
	var sorted_places := result.places.duplicate()
	sorted_places.sort()
	eq(sorted_places, [0, 0, 0, 11] as Array[int], "the player among three computer cars")
	eq(result.away, [] as Array[int], "here")
