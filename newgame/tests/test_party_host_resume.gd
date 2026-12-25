## Going on in a game: a race that had begun to move is held for a 3-2-1 of 3 s of picture time, which is 30 pictures
## of 100 ms; the phones are heard all along. A new pause starts it over, and no other going on has a count.
extends "res://tests/party_host_case.gd"

## The count of 3 s in pictures of 100 ms.
const COUNT_PICTURES := 30
## More than the race's own countdown of 3 s, in pictures of 100 ms.
const PAST_START_PICTURES := 35


## One phone, in a game whose cars are driving.
func _moving() -> void:
	open_room(1)
	to_game()
	for i in PAST_START_PICTURES:
		picture()
	check(hosting.race.session != null and hosting.race.session.sim.race_time_s > 0.0, "the cars drive")


func _pause_and_go_on() -> void:
	check(screen(Asks.What.PAUSE), "paused")
	picture()
	check(screen(Asks.What.GO_ON), "go on")


func _race_s() -> float:
	return hosting.race.session.sim.race_time_s


func test_the_race_is_held_for_3_s_and_then_runs() -> void:
	_moving()
	_pause_and_go_on()
	eq([hosting.resume_left_ms, hosting.party.paused], [3000, false], "the count begins")
	var held_at := _race_s()
	for i in COUNT_PICTURES:
		picture()
		# 3000 ms less 100 a picture.
		eq(hosting.resume_left_ms, 2900 - 100 * i, "left after picture %d" % (i + 1))
		eq(_race_s(), held_at, "held in picture %d" % (i + 1))
	picture()
	check(_race_s() > held_at, "picture 31 runs the race")


func test_a_pause_during_the_count_starts_it_over() -> void:
	_moving()
	_pause_and_go_on()
	var held_at := _race_s()
	for i in 10:
		picture()
	eq(hosting.resume_left_ms, 2000, "a second into the count")
	# A phone is heard during the count: it pauses, and then goes on.
	say_ask(clients[0], "pause")
	check(until(func() -> bool: return hosting.party.paused), "the phone's pause is heard")
	eq(hosting.resume_left_ms, 0, "no count while paused")
	say_ask(clients[0], "go_on")
	check(until(func() -> bool: return not hosting.party.paused), "the phone's go on is heard")
	# The picture in which the go on was heard is the first of the new count.
	var left := hosting.resume_left_ms
	check(left > 2000 and left <= 3000, "started over: %d ms left" % left)
	# Those pictures were short ones, so the last whole one may have less than its 100 ms left to count.
	for i in ceili(float(left) / RACE_PICTURE_MS):
		picture()
	eq([hosting.resume_left_ms, _race_s()], [0, held_at], "held to the end of the new count")
	picture()
	check(_race_s() > held_at, "then it runs")


func test_a_race_still_in_its_start_countdown_goes_on_without_a_count() -> void:
	open_room(1)
	to_game()
	picture()
	_pause_and_go_on()
	eq(hosting.resume_left_ms, 0, "no count")
	var left_s := hosting.race.session.countdown_left_s()
	picture()
	check(hosting.race.session.countdown_left_s() < left_s, "the countdown goes on at once")


func test_going_on_outside_a_game_has_no_count() -> void:
	open_room(1)
	check(screen(Asks.What.START), "started")
	_pause_and_go_on()
	eq([hosting.party.phase, hosting.resume_left_ms], [Party.Phase.CARD, 0], "card")
	check(pictures_to(Party.Phase.RESULTS), "results")
	# The finished race is still there for its places.
	_pause_and_go_on()
	eq([hosting.party.phase, hosting.resume_left_ms], [Party.Phase.RESULTS, 0], "results")
	check(screen(Asks.What.NEXT), "the moment")
	check(pictures_to(Party.Phase.BOARD), "board")
	_pause_and_go_on()
	eq([hosting.party.phase, hosting.resume_left_ms], [Party.Phase.BOARD, 0], "board")


func test_leaving_the_game_ends_the_count() -> void:
	_moving()
	_pause_and_go_on()
	check(screen(Asks.What.SKIP), "skip")
	eq(hosting.resume_left_ms, 0, "no count on the board")
	check(screen(Asks.What.NEXT), "next card")
	check(pictures_to(Party.Phase.GAME), "game 2")
	var left_s := hosting.race.session.countdown_left_s()
	picture()
	check(hosting.race.session.countdown_left_s() < left_s, "game 2 is not held")
