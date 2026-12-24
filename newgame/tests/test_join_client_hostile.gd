## The join client against a silent or hostile host: whatever arrives is from another device.
extends "res://tests/join_client_case.gd"


func _ends_as_bad(player: JoinClient) -> void:
	check(reaches(player, JoinClient.State.FAILED), "gives up: state %d" % player.state())
	eq(player.problem(), "bad_message", "reason")
	eq(player.seat(), 0, "no seat")


func _welcomed() -> JoinClient:
	var player := facing_fake()
	fake.say(Message.welcome(3, secret_text()))
	check(reaches(player, JoinClient.State.PLAYING), "welcomed")
	return player


func test_bad_text_is_refused() -> void:
	var player := facing_fake()
	fake.socket.send_text("hello")
	_ends_as_bad(player)


func test_a_binary_frame_is_refused_even_when_it_holds_a_good_welcome() -> void:
	var player := facing_fake()
	var text := Codec.encode(Message.welcome(1, secret_text()))
	fake.socket.send(text.to_utf8_buffer(), WebSocketPeer.WRITE_MODE_BINARY)
	_ends_as_bad(player)


## 300 bytes is over the codec's 256.
func test_a_message_over_the_codec_limit_is_refused() -> void:
	var player := facing_fake()
	fake.socket.send_text(Codec.encode(Message.welcome(1, secret_text())) + " ".repeat(300))
	_ends_as_bad(player)


## 5000 bytes is over the socket's own 4096, so it ends the connection before anything reads it.
func test_a_message_over_the_socket_limit_ends_the_connection() -> void:
	var player := _welcomed()
	fake.socket.send_text("x".repeat(5000))
	check(reaches(player, JoinClient.State.RECONNECTING), "dropped: state %d" % player.state())
	eq(states, [] as Array[String], "nothing passed on")


func test_an_encoded_object_is_refused() -> void:
	var player := facing_fake()
	fake.socket.send_text('{"v":3,"t":"welcome","seat":Object(Node),"secret":"%s"}' % secret_text())
	_ends_as_bad(player)


func test_a_message_only_a_player_sends_is_refused() -> void:
	var player := _welcomed()
	fake.say(Message.input(1, 0.0, 0.0, 0))
	_ends_as_bad(player)


func test_a_welcome_nobody_asked_for_is_refused() -> void:
	var player := facing_fake("")
	fake.say(Message.welcome(1, secret_text()))
	_ends_as_bad(player)


func test_a_state_before_the_welcome_is_refused() -> void:
	var player := facing_fake()
	fake.say(Message.state(1, 0))
	_ends_as_bad(player)
	eq(states, [] as Array[String], "nothing passed on")


func test_states_no_newer_than_the_last_are_dropped() -> void:
	_welcomed()
	for seq: int in [5, 3, 5, 6]:
		fake.say(Message.state(seq, 0))
	check(until(func() -> bool: return states.has("6/0")), "last state arrives")
	eq(states, ["5/0", "6/0"] as Array[String], "passed on")


func test_another_version_is_reported_as_such() -> void:
	var player := facing_fake()
	fake.socket.send_text(Codec.encode(Message.welcome(1, secret_text())).replace('"v":3', '"v":4'))
	check(reaches(player, JoinClient.State.FAILED), "gives up")
	eq(player.problem(), "wrong_version", "reason")


func test_a_reason_that_only_comes_with_the_close_is_read() -> void:
	var player := facing_fake()
	fake.socket.close(1000, "full")
	check(reaches(player, JoinClient.State.FAILED), "gives up")
	eq(player.problem(), "full", "reason")


func test_a_close_reason_that_is_no_reason_is_a_drop() -> void:
	var player := facing_fake()
	fake.socket.close(1000, "made up")
	check(reaches(player, JoinClient.State.RECONNECTING), "retries: state %d" % player.state())
	eq(player.problem(), "", "text not passed on")


## The host answers each ping, so 4 s without a word means it is gone. 4000 ms is still within the limit.
func test_a_silent_host_is_noticed_after_4_s() -> void:
	var player := _welcomed()
	player.step(4000)
	eq(player.state(), JoinClient.State.PLAYING, "at the limit")
	player.step(1)
	eq(player.state(), JoinClient.State.RECONNECTING, "past it")


## What the client sent since the last call.
func _fake_hears() -> Array[String]:
	for i in 20:
		fake.poll()
		OS.delay_msec(1)
	var heard := fake.heard.duplicate()
	fake.heard.clear()
	return heard


## The first ping, after 1000 ms, puts the count at a known point; the next is due exactly 1000 ms later.
func test_pings_about_once_a_second() -> void:
	var player := _welcomed()
	player.step(1000)
	_fake_hears()
	player.step(999)
	eq(_fake_hears(), [] as Array[String], "none before 1 s")
	player.step(1)
	eq(_fake_hears(), ['{"v":3,"t":"ping","id":2,"reply":false}'] as Array[String], "one at 1 s")
