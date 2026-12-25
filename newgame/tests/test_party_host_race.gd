## The party host's race: made on entering the game, run only there, kept for its places in the results, paused with
## the party, and its result given to the party once, before the phones are told of the picture.
extends "res://tests/party_host_case.gd"

const Steer := preload("res://scripts/rally/steer.gd")


func test_the_race_is_made_in_the_picture_that_enters_the_game() -> void:
	open_room(2)
	check(screen(Asks.What.START), "started")
	drop(clients[1], 2)
	eq(hosting.party.phase, Party.Phase.CARD, "on the card")
	check(hosting.race.session == null, "no race on the card")
	check(pictures_to(Party.Phase.GAME), "game")
	check(hosting.race.session != null, "made at once")
	if hosting.race.session == null:
		return
	check(hosting.race.car_of(1) != "", "a car for the phone here")
	check(hosting.race.car_of(2) != "", "a car for the phone away")
	eq(hosting.race.session.sim.track.id, "loop_b", "the party's track")
	# 3 s of countdown, less the one picture of 100 ms it has already run.
	check(hosting.race.session.countdown_left_s() < 2.95, "it ran in that picture")


func test_a_phones_pause_stops_the_race_in_the_picture_it_is_heard() -> void:
	open_room(1)
	to_game()
	if hosting.race.session == null:
		check(false, "no race")
		return
	say_ask(clients[0], "pause")
	_stops_in_the_picture_that_pauses("the pause heard")
	check(screen(Asks.What.GO_ON), "go on")
	# Read after going on, which begins the start count again.
	var left := hosting.race.session.countdown_left_s()
	picture()
	eq(hosting.race.paused, false, "going on")
	check(hosting.race.session.countdown_left_s() < left, "time passes")


## Its old connection is still open, so the server hears it gone and joined again in one step.
func test_a_phone_that_rejoins_over_its_open_connection_does_not_pause_the_game() -> void:
	open_room(1)
	var secret := first_answer(clients[0]).secret
	to_game()
	var turn := hosting.party.turn
	var again := arrive(Codec.encode(Message.join_with_secret(secret)))
	eq(first_answer(again).type, Message.WELCOME, "welcomed")
	check(hosting.party.player(1).here, "here")
	eq([hosting.party.paused, hosting.party.turn], [false, turn], "goes on")


func test_the_last_phone_going_pauses_the_race_before_it_moves() -> void:
	open_room(1)
	to_game()
	if hosting.race.session == null:
		check(false, "no race")
		return
	clients[0].socket.close()
	_stops_in_the_picture_that_pauses("the last phone gone")


func test_the_party_gets_the_result_once_and_the_phones_are_told_in_that_picture() -> void:
	open_room(1)
	to_game()
	check(pictures_to(Party.Phase.RESULTS), "results")
	# The line only: no further picture of the host.
	for i in MAX_TICKS:
		clients[0].poll()
		if told(clients[0]).phase == "results":
			break
		OS.delay_msec(1)
	eq(told(clients[0]).phase, "results", "told in the same picture")
	var points := hosting.party.player(1).points
	for i in PING_EVERY:
		picture()
	eq(hosting.party.games_played, 1, "one game")
	eq(hosting.party.player(1).points, points, "points once")


func test_the_race_stays_for_its_places_and_is_gone_on_the_board() -> void:
	open_room(1)
	to_game()
	check(pictures_to(Party.Phase.RESULTS), "results")
	picture()
	check(hosting.race.session != null and hosting.race.session.race_over(), "kept, over")
	check(screen(Asks.What.NEXT), "board")
	check(hosting.race.session == null, "gone on the board")
	eq(hosting.race.car_of(1), "", "and its cars")


func test_a_skipped_or_ended_game_has_no_race() -> void:
	open_room(1)
	to_game()
	check(screen(Asks.What.SKIP), "skip")
	check(hosting.race.session == null, "gone after a skip")
	check(screen(Asks.What.NEXT), "next card")
	check(pictures_to(Party.Phase.GAME), "game 2")
	check(hosting.race.session != null, "a new race")
	check(screen(Asks.What.END), "end")
	check(hosting.race.session == null, "gone at the end")


func test_out_of_the_tree_it_hears_the_server_no_more() -> void:
	open_room(0)
	for signal_name: String in ["player_joined", "player_gone", "player_input", "player_named", "player_asked"]:
		eq(server.get_signal_connection_list(signal_name).filter(_is_the_hosts).size(), 1, signal_name + " heard")
	tree.root.remove_child(hosting)
	for signal_name: String in ["player_joined", "player_gone", "player_input", "player_named", "player_asked"]:
		eq(server.get_signal_connection_list(signal_name).filter(_is_the_hosts).size(), 0, signal_name)
	tree.root.add_child(hosting)


func _name(number: int) -> String:
	var player := hosting.party.player(number)
	return "" if player == null else player.name


func _is_the_hosts(link: Dictionary) -> bool:
	var heard: Callable = link["callable"]
	return heard.get_object() == hosting


## The wiring of a phone's steering to its car and of its name to the party.
func test_a_phones_steering_and_name_reach_the_race_and_the_party() -> void:
	open_room(1)
	clients[0].socket.send_text(Codec.encode(Message.hello("Wm9l")))
	check(until(func() -> bool: return _name(1) == "Zoe"), "named Zoe")
	to_game()
	if hosting.race.session == null:
		check(false, "no race")
		return
	clients[0].socket.send_text(Codec.encode(Message.input(1, 1.0, 0.0, 0)))
	clients[0].poll()
	var car := hosting.race.car_of(1)
	check(until(func() -> bool: return hosting.race.session._held.get(car) == Steer.Kind.RIGHT), "steering right")


## The points are set by hand on each card. The most points start in front; the one computer car is last.
func test_the_partys_points_decide_who_starts_in_front() -> void:
	open_room(3)
	check(screen(Asks.What.START), "started")
	_starts_in_order([2, 9, 5], ["s2", "s3", "s1"])
	check(screen(Asks.What.SKIP), "skipped")
	check(screen(Asks.What.NEXT), "the next card")
	_starts_in_order([7, 1, 4], ["s1", "s3", "s2"])


func _starts_in_order(points: Array[int], want: Array[String]) -> void:
	for i in points.size():
		hosting.party.player(i + 1).points = points[i]
	check(pictures_to(Party.Phase.GAME), "game")
	if hosting.race.session == null:
		check(false, "no race")
		return
	eq(hosting.race.session.places().slice(0, want.size()), want, "points %s" % [points])


## Steps the host until the party is paused, and checks that the race did not move in the picture that paused it.
func _stops_in_the_picture_that_pauses(what: String) -> void:
	for i in MAX_TICKS:
		var left := hosting.race.session.countdown_left_s()
		tick(TICK_MS)
		if hosting.party.paused:
			check(left > 0.0, what + ": still counting down, so that a move would show")
			eq([hosting.race.paused, hosting.race.session.countdown_left_s()], [true, left], what)
			return
	check(false, what + ": never paused")
