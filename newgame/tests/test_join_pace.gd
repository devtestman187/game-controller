## At 120 pictures a second the Host and Join pages still send at most 60 states and inputs a second.
extends "res://tests/join_player_case.gd"

const SendPace := preload("res://scripts/join/send_pace.gd")
## One second of pictures at 120 a second, in whole ms: 40 times 8, 8, 9.
const SECOND_AT_120: Array[int] = [8, 8, 9]


## How many of one second's pictures may send.
func _sends(pictures: Array) -> int:
	var pace := SendPace.new()
	var count := 0
	for delta_ms: int in pictures:
		count += int(pace.due(delta_ms))
	return count


func test_at_120_a_second_60_pictures_send() -> void:
	var pictures := []
	for i in 40:
		pictures.append_array(SECOND_AT_120)
	eq(_sends(pictures), 60, "sends in 1000 ms")


func test_at_60_a_second_every_picture_sends() -> void:
	# 1000 / 60 in whole ms is 16, 17, 17.
	var pictures := []
	for i in 20:
		pictures.append_array([16, 17, 17])
	eq(_sends(pictures), 60, "sends in 1000 ms")


func test_one_slow_picture_is_not_made_up_in_a_burst() -> void:
	var pace := SendPace.new()
	pace.due(1000)
	var count := 0
	for i in 10:
		count += int(pace.due(1))
	# At most the one send carried over; 10 ms is less than one turn.
	check(count <= 1, "sends after a 1 s stall: %d" % count)


func test_both_pages_keep_to_60_at_120_pictures() -> void:
	await open_host()
	await open_join(server.port())
	seat_me()
	var sent_before := joiner.stats.run.sent
	var states_before := joiner.states_received
	# 1000 ms of pictures.
	for i in 40:
		for delta_ms: int in SECOND_AT_120:
			tick(delta_ms)
	var inputs := joiner.stats.run.sent - sent_before
	check(inputs <= 61 and inputs >= 55, "inputs sent in a second: %d" % inputs)
	# Let what is on the way arrive, with no time passing, so nothing more is sent.
	for i in 30:
		tick(0)
	var states := joiner.states_received - states_before
	check(states <= 61 and states >= 55, "states got in a second: %d" % states)
