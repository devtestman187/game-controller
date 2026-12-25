## Going on in a game: a race that had begun to move is held for a 3-2-1 of 3 s of picture time, which is 30 pictures
## of 100 ms; the phones are heard all along. A new pause starts it over. A race still in its start count begins that
## count again from 3, and no other going on has a count.
extends "res://tests/party_host_case.gd"

const RaceSession := preload("res://scripts/race/race_session.gd")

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


## A game whose start count has `steps` of the race's steps left.
func _with_start_steps_left(steps: int) -> void:
	open_room(1)
	to_game()
	# Half a step over, so that a float's slack does not count one step too many.
	while hosting.race.session.countdown_left_s() > RaceSession.STEP_S * (steps + 0.5):
		hosting.step(ceili(RaceSession.STEP_S * 1000.0), RaceSession.STEP_S)
	eq(roundi(hosting.race.session.countdown_left_s() / RaceSession.STEP_S), steps, "steps left")


# The whole 3 s again: 30 pictures of 100 ms without a car moving, then the cars go.
func _counts_again(from: String) -> void:
	eq([hosting.resume_left_ms, hosting.race.session.countdown_left_s()], [0, 3.0], "%s: one count, from 3" % from)
	for i in COUNT_PICTURES:
		picture()
		eq(_race_s(), 0.0, "%s: held in picture %d" % [from, i + 1])
	picture()
	check(_race_s() > 0.0, "%s: then the cars go" % from)


func test_a_pause_on_the_last_step_of_the_start_count_counts_again() -> void:
	_with_start_steps_left(1)
	_pause_and_go_on()
	_counts_again("last step")


func test_a_pause_one_step_before_the_last_of_the_start_count_counts_again() -> void:
	_with_start_steps_left(2)
	_pause_and_go_on()
	_counts_again("two steps left")


func test_a_phone_s_pause_on_the_last_step_of_the_start_count_counts_again() -> void:
	_with_start_steps_left(1)
	say_ask(clients[0], "pause")
	# On the line before the next step of the race, which would be the count's last.
	OS.delay_msec(LINE_MS)
	check(until(func() -> bool: return hosting.party.paused), "the phone's pause is heard")
	say_ask(clients[0], "go_on")
	check(until(func() -> bool: return not hosting.party.paused), "the phone's go on is heard")
	# Short pictures ran while the go on was on the line, so a little of the new 3 s may be gone.
	var left_s := hosting.race.session.countdown_left_s()
	check(left_s > 2.5 and left_s <= 3.0, "counts again: %.3f s left" % left_s)
	eq([hosting.resume_left_ms, _race_s()], [0, 0.0], "one count, the cars stand")
	for i in floori(left_s * 10.0) - 1:
		picture()
		eq(_race_s(), 0.0, "held in picture %d" % (i + 1))
	for i in 3:
		picture()
	check(_race_s() > 0.0, "then the cars go")


func test_a_pause_one_step_after_go_is_held_for_the_count() -> void:
	_with_start_steps_left(1)
	hosting.step(ceili(RaceSession.STEP_S * 1000.0), RaceSession.STEP_S)
	eq(hosting.race.session.countdown_left_s(), 0.0, "go")
	_pause_and_go_on()
	eq(hosting.resume_left_ms, 3000, "the count begins")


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
