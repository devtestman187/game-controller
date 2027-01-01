## The host reads the choices' files for a request that begins a party, and for no other: a request may come in any
## picture of a game, and a phone may send several in one.
extends "res://tests/party_host_case.gd"

const RaceFile := preload("res://scripts/race/race_file.gd")
const SetupFile := preload("res://scripts/party/party_setup_file.gd")


class CountedRaceFile extends RaceFile:
	var reads := 0

	func read() -> String:
		reads += 1
		return ""


class CountedSetup extends SetupFile:
	var reads := 0

	func game_choice() -> String:
		reads += 1
		return super()


var race_file: CountedRaceFile
var setup: CountedSetup


## Two phones in a lobby, with nothing counted yet.
func _counted_room() -> void:
	open_room(2)
	race_file = CountedRaceFile.new(run_path("counted_race.json"))
	setup = CountedSetup.new()
	hosting.race_file = race_file
	hosting.setup = setup


func _reads() -> int:
	return race_file.reads + setup.reads


func test_ready_and_a_start_that_is_refused_read_nothing() -> void:
	_counted_room()
	say_ask(clients[0], "ready")
	check(until(func() -> bool: return hosting.party.player(1).ready), "ready was heard")
	# The second player is not ready and does not lead: the first may not start, and the second never may.
	say_ask(clients[0], "start")
	say_ask(clients[1], "start")
	say_ask(clients[1], "ready")
	check(until(func() -> bool: return hosting.party.player(2).ready), "the last ask was heard")
	eq(hosting.party.phase, Party.Phase.LOBBY, "still in the lobby")
	eq(_reads(), 0, "files read")


func test_a_start_reads_the_choices() -> void:
	_counted_room()
	check(screen(Asks.What.START), "started")
	check(race_file.reads > 0 and setup.reads > 0, "read: %d and %d" % [race_file.reads, setup.reads])


func test_a_late_start_reads_nothing() -> void:
	_counted_room()
	check(not hosting.ask(Asks.What.START, hosting.party.turn - 1), "a start of an older turn is refused")
	eq(_reads(), 0, "files read")


func test_a_pause_and_going_on_in_a_game_read_nothing() -> void:
	_counted_room()
	to_game()
	var before := _reads()
	say_ask(clients[0], "pause")
	check(until(func() -> bool: return hosting.party.paused), "paused by a phone")
	check(screen(Asks.What.GO_ON), "went on")
	eq(_reads() - before, 0, "files read")


func test_play_again_reads_the_choice_of_games() -> void:
	_counted_room()
	to_game()
	check(screen(Asks.What.END), "ended")
	var before := setup.reads
	check(screen(Asks.What.AGAIN), "again")
	check(setup.reads > before, "read for the next party")
