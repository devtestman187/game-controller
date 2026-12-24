## A phone that locks or switches apps: the client keeps its tries while away, starts over on resume and can be told
## to try again after giving up.
extends "res://tests/join_client_case.gd"

## A phone locked for 5 minutes, fed in steps of a second.
const LOCKED_STEPS := 300


## The client alone, with no host stepped, until it gives up: tries of over 4 s and their waits, past 30 s.
func _give_up(player: JoinClient) -> void:
	for i in 40:
		player.step(4001)
	eq(player.state(), JoinClient.State.FAILED, "gave up")


func test_in_the_background_no_try_is_used_and_resume_gets_the_same_seat() -> void:
	start()
	seated()
	var second := seated()
	second.pause()
	# The host drops the silent phone.
	server.step(4001)
	for i in LOCKED_STEPS:
		second.step(1000)
	check(second.state() != JoinClient.State.FAILED, "not given up after 300 s away: state %d" % second.state())
	eq(second.problem(), "", "no problem while away")
	events.clear()
	second.resume()
	check(reaches(second, JoinClient.State.PLAYING), "back: state %d" % second.state())
	for i in 100:
		tick(5)
	eq(second.seat(), 2, "same seat")
	check(events.has("joined 2"), "joined again: %s" % [events])


func test_resume_starts_over_at_once_with_all_its_tries() -> void:
	start()
	var player := seated()
	server.close()
	check(reaches(player, JoinClient.State.RECONNECTING), "notices")
	# 21 of the 30 s used: 3 x (3000 + 4001) ms.
	for i in 3:
		player.step(3000)
		player.step(4001)
	player.pause()
	player.resume()
	eq(player.state(), JoinClient.State.CONNECTING, "at once")
	# A fresh 30 s: the sixth try breaks 26755 ms after the first, so it still waits for a seventh.
	var waits: Array[int] = [250, 500, 1000, 2000, 3000, 3000]
	player.step(1)
	for attempt in waits.size():
		# Past the 4 s an attempt may take, then the wait before the next.
		player.step(4001)
		eq(player.state(), JoinClient.State.RECONNECTING, "attempt %d is tried again" % attempt)
		player.step(waits[attempt])


func test_the_first_step_after_resume_does_not_count_the_time_away() -> void:
	start()
	var player := seated()
	player.pause()
	player.resume()
	player.step(300000)
	eq(player.state(), JoinClient.State.CONNECTING, "still on its first try")


func test_resume_after_giving_up_starts_again() -> void:
	start()
	var player := seated()
	_give_up(player)
	player.resume()
	eq(player.state(), JoinClient.State.CONNECTING, "started over")
	check(reaches(player, JoinClient.State.PLAYING), "back: state %d" % player.state())


func test_focus_without_having_left_keeps_a_good_line() -> void:
	start()
	var player := seated()
	player.resume()
	eq(player.state(), JoinClient.State.PLAYING, "still playing")


func test_try_again_uses_the_secret_first() -> void:
	start()
	seated()
	var second := seated()
	_give_up(second)
	second.retry()
	eq(second.problem(), "", "problem cleared")
	check(reaches(second, JoinClient.State.PLAYING), "back without a code: state %d" % second.state())
	eq(second.seat(), 2, "same seat")


func test_try_again_does_nothing_while_playing() -> void:
	start()
	var player := seated()
	player.retry()
	eq(player.state(), JoinClient.State.PLAYING, "still playing")
