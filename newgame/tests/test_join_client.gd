## The join client against the real host: joining, input and states, staying connected, coming back, closing.
extends "res://tests/join_client_case.gd"


func test_joins_with_the_code_and_gets_a_seat() -> void:
	start()
	var player := seated()
	eq(player.seat(), 1, "seat")
	eq(player.problem(), "", "problem")
	eq(events, ["joined 1"] as Array[String], "host told")


func test_sends_inputs_and_receives_states() -> void:
	start()
	var player := seated()
	eq(player.send_input(0.5, -1.0, 3), 1, "first input sent")
	eq(player.send_input(0.0, 0.0, 0), 2, "second input sent")
	check(until(func() -> bool: return events.size() >= 3), "inputs arrive")
	eq(events.slice(1), ["input 1 seq 1", "input 1 seq 2"], "inputs at the host")
	check(server.send_state(1, 7, 2), "state sent")
	check(until(func() -> bool: return states.size() >= 1), "state arrives")
	eq(states, ["7/2"] as Array[String], "seq/ack")


## Out of range is pulled in and not-a-number is 0: the host would refuse the message and drop the player.
func test_an_impossible_input_does_not_get_the_player_dropped() -> void:
	start()
	var player := seated()
	eq(player.send_input(NAN, 5.0, 0), 1, "sent")
	check(until(func() -> bool: return events.size() >= 2), "input arrives")
	eq(events, ["joined 1", "input 1 seq 1"] as Array[String], "accepted")
	eq(player.state(), JoinClient.State.PLAYING, "still playing")


func test_without_a_code_it_asks_and_pings_while_the_player_types() -> void:
	start()
	var player := new_player()
	eq(player.start(LOOPBACK, server.port()), OK, "started")
	check(reaches(player, JoinClient.State.NEEDS_CODE), "asks for the code")
	# 12 s of typing, three times the host's 4 s silence limit.
	for i in 1200:
		tick(10)
	eq(player.state(), JoinClient.State.NEEDS_CODE, "still connected")
	check(player.submit_code(server.code()), "code taken")
	eq(player.state(), JoinClient.State.JOINING, "joins on the same connection")
	check(reaches(player, JoinClient.State.PLAYING), "seated")


func test_a_code_that_is_not_4_digits_is_not_sent() -> void:
	start()
	var player := new_player()
	player.start(LOOPBACK, server.port())
	check(reaches(player, JoinClient.State.NEEDS_CODE), "asks for the code")
	check(not player.submit_code("12a4"), "letters")
	check(not player.submit_code("12345"), "5 digits")
	eq(player.state(), JoinClient.State.NEEDS_CODE, "still asking")


## The host treats a second join on one connection as a bad message and drops the player.
func test_a_second_code_while_joining_is_not_sent() -> void:
	start()
	var player := new_player()
	player.start(LOOPBACK, server.port())
	check(reaches(player, JoinClient.State.NEEDS_CODE), "asks for the code")
	check(player.submit_code(server.code()), "first taken")
	check(not player.submit_code(server.code()), "second while the first is waiting")
	check(reaches(player, JoinClient.State.PLAYING), "seated")
	for i in 100:
		tick(5)
	eq(player.state(), JoinClient.State.PLAYING, "stays seated")


func test_a_wrong_code_is_reported_and_the_right_one_then_works() -> void:
	start()
	var player := new_player()
	player.start(LOOPBACK, server.port(), wrong_code())
	check(reaches(player, JoinClient.State.NEEDS_CODE), "asks again")
	eq(player.problem(), "wrong_code", "reason")
	check(player.submit_code(server.code()), "code taken")
	check(reaches(player, JoinClient.State.PLAYING), "seated")
	eq(player.problem(), "", "reason cleared")


func test_8_clients_each_get_their_own_seat() -> void:
	start()
	var seats: Array[int] = []
	for i in 8:
		seats.append(seated().seat())
	eq(seats, [1, 2, 3, 4, 5, 6, 7, 8] as Array[int], "seats")


func test_a_ninth_client_is_told_the_host_is_full() -> void:
	start()
	for i in 8:
		seated()
	var ninth := new_player()
	ninth.start(LOOPBACK, server.port(), server.code())
	check(reaches(ninth, JoinClient.State.FAILED), "gives up")
	eq(ninth.problem(), "full", "reason")


## The host steps past its 4 s limit while the client says nothing, so it drops them.
func test_a_dropped_client_comes_back_to_the_same_seat_with_its_secret() -> void:
	start()
	seated()
	var second := seated()
	server.step(4001)
	events.clear()
	check(until(func() -> bool: return second.state() == JoinClient.State.RECONNECTING), "notices the drop")
	for i in 100:
		tick(10)
	eq(second.state(), JoinClient.State.PLAYING, "back")
	eq(second.seat(), 2, "same seat")
	check(events.has("joined 2"), "host told: %s" % [events])


func test_an_unknown_secret_falls_back_to_asking_for_the_code() -> void:
	start()
	var player := seated()
	var port := server.port()
	server.close()
	eq(server.start(LOOPBACK, port), OK, "a new host on the same port")
	check(reaches(player, JoinClient.State.RECONNECTING), "notices")
	check(reaches(player, JoinClient.State.NEEDS_CODE), "asks for the code")
	eq(player.problem(), "unknown_secret", "reason")
	check(player.submit_code(server.code()), "code taken")
	check(reaches(player, JoinClient.State.PLAYING), "seated")


## Today's app waits 250, 500, 1000, 2000 and then 3000 ms; 30 s are the bound. The five tries of 4001 ms and their
## waits are 26755 ms, so the sixth try starts at 29755 ms and is the last.
func test_retries_back_off_and_end() -> void:
	start()
	var player := seated()
	server.close()
	check(reaches(player, JoinClient.State.RECONNECTING), "notices")
	var waits: Array[int] = [250, 500, 1000, 2000, 3000, 3000]
	for attempt in waits.size():
		player.step(waits[attempt] - 1)
		eq(player.state(), JoinClient.State.RECONNECTING, "attempt %d waits" % attempt)
		player.step(1)
		eq(player.state(), JoinClient.State.CONNECTING, "attempt %d after %d ms" % [attempt, waits[attempt]])
		# Past the 4 s an attempt may take.
		player.step(4001)
	eq(player.state(), JoinClient.State.FAILED, "gives up")
	eq(player.problem(), "lost", "reason")


func test_close_leaves_the_host_at_once() -> void:
	start()
	var player := seated()
	player.close()
	eq(player.state(), JoinClient.State.IDLE, "idle")
	check(until(func() -> bool: return events.has("gone 1")), "host told: %s" % [events])
	eq(player.send_input(0.0, 0.0, 0), 0, "nothing sent after")


## The client is stepped no further after it leaves the tree, so only _exit_tree can have closed the socket.
func test_leaving_the_tree_closes_the_socket() -> void:
	start()
	var player := seated()
	tree.root.add_child(player)
	tree.root.remove_child(player)
	players.erase(player)
	eq(player.state(), JoinClient.State.IDLE, "idle")
	check(until(func() -> bool: return events.has("gone 1")), "host told: %s" % [events])
	player.free()


func test_rejoining_the_same_host_after_close_keeps_the_seat() -> void:
	start()
	seated()
	var second := seated()
	second.close()
	check(until(func() -> bool: return events.has("gone 2")), "left")
	eq(second.start(LOOPBACK, server.port()), OK, "started without a code")
	check(reaches(second, JoinClient.State.PLAYING), "seated without a code")
	eq(second.seat(), 2, "same seat")


func test_a_bad_address_or_port_is_refused_at_once() -> void:
	var player := new_player()
	eq(player.start("example/path", 5000), ERR_INVALID_PARAMETER, "not an address")
	eq(player.start(LOOPBACK, 0), ERR_INVALID_PARAMETER, "port 0")
	eq(player.start(LOOPBACK, 65536), ERR_INVALID_PARAMETER, "port too high")
	eq(player.state(), JoinClient.State.IDLE, "idle")
