## The Rally behind the interface the host knows every game by (party_game.gd), with no phone.
extends "res://tests/party_host_case.gd"

const RallyGame := preload("res://scripts/party/party_rally_game.gd")

## The 3-2-1 before a race goes on after a pause.
const COUNT_MS := 3000

var game: RallyGame


func test_a_started_rally_runs_until_its_cars_are_in_and_gives_its_places() -> void:
	var party := _started(2)
	eq(game.under_way(), true, "under way")
	eq([game.result(party.players), game.is_over()], [null, false], "while it runs")
	var result := _run_out(party)
	if result == null:
		return
	eq(result.kind, Result.Game.RALLY, "kind")
	eq([result.places.has(1), result.places.has(2)], [true, true], "both placed")
	eq(game.is_over(), true, "over")
	eq(game.under_way(), true, "still shown")
	eq(game.result(party.players), result, "the same again")
	game.stop()
	eq([game.under_way(), game.is_over()], [false, false], "stopped")


func test_a_rally_with_no_player_does_not_start() -> void:
	var party := _started(0)
	eq([party.players.size(), game.under_way()], [0, false], "not under way")


func test_a_paused_rally_stands_and_counts_again_once_the_cars_drive() -> void:
	_started(1)
	while game.race.session.countdown_left_s() > 0.0:
		_picture()
	game.hold(true, true)
	eq(game.race.paused, true, "paused")
	game.go_on()
	game.hold(false, true)
	eq([game.resume_left_ms, game.race.paused], [COUNT_MS, true], "the count")
	for i in 29:
		_picture()
	eq([game.resume_left_ms, game.race.paused], [100, true], "after 2.9 s")
	_picture()
	eq([game.resume_left_ms, game.race.paused], [0, false], "goes on")


func test_a_pause_in_the_start_count_begins_that_count_again() -> void:
	_started(1)
	var whole := game.race.session.countdown_left_s()
	for i in 10:
		_picture()
	check(game.race.session.countdown_left_s() < whole, "it runs")
	game.hold(true, true)
	game.go_on()
	game.hold(false, true)
	eq([game.race.session.countdown_left_s(), game.resume_left_ms], [whole, 0], "one count, whole")


func test_out_of_the_game_the_count_is_dropped() -> void:
	_started(1)
	while game.race.session.countdown_left_s() > 0.0:
		_picture()
	game.go_on()
	game.hold(false, false)
	eq([game.resume_left_ms, game.race.paused], [0, false], "dropped")


## A Rally of one quick lap for the players 1 to count.
func _started(count: int) -> Party:
	start()
	game = RallyGame.new()
	game.open(server)
	game.options.laps = 1
	game.options.car_speed = 5.0
	var rng := RandomNumberGenerator.new()
	rng.seed = 1
	var offered: Array[int] = [Result.Game.RALLY]
	var party := Party.new(offered, rng)
	for i in count:
		party.join(i + 1, i + 1)
	eq(game.start(party.players, 1), count > 0, "started")
	return party


func _picture() -> void:
	game.step(RACE_PICTURE_MS, RACE_PICTURE_MS / 1000.0)


func _run_out(party: Party) -> Result:
	for i in MOST_PICTURES:
		var result := game.result(party.players)
		if result != null:
			return result
		_picture()
	check(false, "the race ends")
	return null
