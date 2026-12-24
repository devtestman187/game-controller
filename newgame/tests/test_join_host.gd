## What a connection may send, how long it may stay, and what closing does.
extends "res://tests/join_case.gd"

const NONE: Array[String] = []
const INPUT_1: Array[String] = ["input 1 seq 1"]
const LEFT: Array[String] = ["close 1", "gone 1 on 1"]


func test_a_second_join_on_a_joined_connection_is_bad() -> void:
	start()
	join(1)
	var want := turned_away(1, "bad_message")
	want.append("gone 1 on 1")
	eq(send(1, Message.join_with_code("1234")), want, "second join")


func test_messages_only_a_host_sends_are_bad() -> void:
	start()
	var from_host: Array[Message] = [
		Message.welcome(1, "01".repeat(16)), Message.refused("full"), Message.state(1, 0),
	]
	var connection := 0
	for message in from_host:
		connection += 1
		open(connection)
		eq(send(connection, message), turned_away(connection, "bad_message"), message.type)


func test_another_version_is_refused_as_such() -> void:
	start()
	open(1)
	eq(say(1, '{"v":4,"t":"join","code":"1234"}'), turned_away(1, "wrong_version"), "v4")


func test_a_packet_the_codec_refuses_is_bad() -> void:
	start()
	join(1)
	var want := turned_away(1, "bad_message")
	want.append("gone 1 on 1")
	eq(say(1, "{"), want, "broken")


func test_input_before_joining_is_ignored() -> void:
	start()
	open(1)
	eq(send(1, Message.input(1, 0, 0, 1)), NONE, "ignored")
	eq(send(1, Message.join_with_code("1234")), welcomed(1, 1, "01"), "still open")


func test_only_newer_input_counts() -> void:
	start()
	join(1)
	eq(send(1, Message.input(1, 0, 0, 1)), INPUT_1, "first")
	eq(send(1, Message.input(1, 0, 0, 1)), NONE, "same again")
	eq(send(1, Message.input(3, 0, 0, 0)), ["input 1 seq 3"] as Array[String], "newer")
	eq(send(1, Message.input(2, 0, 0, 1)), NONE, "older")


func test_input_counts_from_the_start_again_after_coming_back() -> void:
	start()
	join(1)
	send(1, Message.input(50, 0, 0, 0))
	host.closed(1)
	rejoin(2, "01".repeat(16))
	eq(send(2, Message.input(1, 0, 0, 0)), INPUT_1, "new connection")


func test_a_ping_is_answered_and_an_answer_is_not() -> void:
	start()
	open(1)
	eq(send(1, Message.ping(7, false)), ['send 1 {"v":3,"t":"ping","id":7,"reply":true}'] as Array[String], "ping")
	eq(send(1, Message.ping(7, true)), NONE, "answer")


func test_a_player_silent_for_over_4_s_is_gone() -> void:
	start()
	join(1)
	eq(pass_ms(4000), NONE, "4000 ms")
	eq(pass_ms(1), LEFT, "4001 ms")
	eq(pass_ms(4001), NONE, "only once")


func test_anything_heard_starts_the_silence_again() -> void:
	start()
	join(1)
	pass_ms(3000)
	send(1, Message.ping(1, true))
	eq(pass_ms(4000), NONE, "4000 ms after the ping")
	eq(pass_ms(1), LEFT, "4001 ms after the ping")


func test_a_silent_connection_that_never_joined_is_closed() -> void:
	start()
	open(1)
	eq(pass_ms(4001), ["close 1"] as Array[String], "silent")


func test_a_connection_that_has_not_joined_in_5_minutes_is_closed() -> void:
	start()
	open(1)
	wait_ms(300000, [1])
	eq(pass_ms(1), ["close 1"] as Array[String], "300001 ms")


func test_a_joined_player_has_no_join_deadline() -> void:
	start()
	join(1)
	wait_ms(300000, [1])
	eq(pass_ms(1), NONE, "300001 ms")


## The 9th has 2000 ms to say its join, so that a returning player is not shut out; it may not stay.
func test_8_connections_may_wait_to_join_and_the_9th_may_not() -> void:
	start()
	for connection in range(1, 9):
		eq(open(connection), NONE, "waiting %d" % connection)
	eq(open(9), NONE, "9th may say its join")
	eq(pass_ms(2001), turned_away(9, "full"), "9th, and only it")
	eq(send(9, Message.join_with_code("1234")), NONE, "not let in afterwards")


func test_a_joined_player_leaves_room_for_another_to_wait() -> void:
	start()
	for connection in range(1, 9):
		open(connection)
	send(1, Message.join_with_code("1234"))
	open(9)
	eq(pass_ms(2001), NONE, "the 9th stays")


func test_shutting_down_closes_every_connection() -> void:
	start()
	join(1)
	open(2)
	var want: Array[String] = ["close 1", "gone 1 on 1", "close 2"]
	eq(lines(host.shut_down()), want, "all closed")
	eq(lines(host.shut_down()), NONE, "nothing left")
