## The host over real loopback sockets. Who gets a seat is proven in the rules' tests; here, that the sockets carry it.
extends "res://tests/join_net_case.gd"


func test_listens_on_the_free_port_it_reports() -> void:
	start()
	check(server.port() > 0, "port read back: got %d, want above 0" % server.port())
	eq(server.code().length(), 4, "code digits")
	check(not port_is_free(server.port()), "the port is taken while hosting")


func test_the_code_on_screen_gives_a_seat() -> void:
	start()
	var client := player()
	eq(client.messages.size(), 1, "answers")
	var welcome := Codec.decode("".join(PackedStringArray(client.messages)).to_utf8_buffer()).message
	check(welcome != null and welcome.type == Message.WELCOME and welcome.seat == 1, "welcome to seat 1")
	eq(events, ["joined 1"] as Array[String], "told")


func test_a_wrong_code_is_answered_and_then_closed_with_the_reason() -> void:
	start()
	var client := connect_client()
	var wrong := "%04d" % ((server.code().to_int() + 1) % 10000)
	client.socket.send_text(Codec.encode(Message.join_with_code(wrong)))
	check(shut(client), "closed")
	eq(client.messages, refused("wrong_code"), "refusal read before the close")
	eq(client.socket.get_close_reason(), "wrong_code", "close reason")
	eq(events, [] as Array[String], "nothing told")


## A phone busy for 200 ms must still find the refusal ahead of the close: the engine drops a message that it reads
## together with the close.
func test_a_refusal_waits_for_a_phone_that_reads_200_ms_late() -> void:
	start()
	var client := connect_client()
	client.socket.send_text(join_text().replace('"v":4', '"v":3'))
	for i in 20:
		server.step(10)
		OS.delay_msec(1)
	client.poll()
	eq(client.messages, refused("wrong_version"), "refusal")
	check(shut(client), "closed")


func test_the_ninth_player_is_refused() -> void:
	start()
	for i in 8:
		player()
	var ninth := player()
	check(shut(ninth), "closed")
	eq(ninth.messages, refused("full"), "answer")
	eq(events.size(), 8, "players told")


func test_another_version_is_refused() -> void:
	start()
	var client := connect_client()
	client.socket.send_text(join_text().replace('"v":4', '"v":3'))
	check(shut(client), "closed")
	eq(client.messages, refused("wrong_version"), "answer")


func test_a_binary_frame_is_refused_even_when_it_holds_a_good_join() -> void:
	start()
	var client := connect_client()
	client.socket.send(join_text().to_utf8_buffer(), WebSocketPeer.WRITE_MODE_BINARY)
	check(shut(client), "closed")
	eq(client.messages, refused("bad_message"), "answer")
	eq(events, [] as Array[String], "no seat")


## 300 bytes is over the codec's 256 and under the socket's buffer: the rules see it and refuse its size.
func test_a_message_over_the_codec_limit_is_refused() -> void:
	start()
	var client := connect_client()
	client.socket.send_text(join_text() + " ".repeat(300))
	check(shut(client), "closed")
	eq(client.messages, refused("bad_message"), "answer")
	eq(events, [] as Array[String], "no seat")


## Over the socket's own buffer the connection ends with no answer: it never reaches the codec.
func test_a_frame_over_the_inbound_buffer_ends_the_connection_unread() -> void:
	start()
	var client := connect_client()
	client.socket.send_text(join_text() + " ".repeat(HostServer.INBOUND_BYTES * 2))
	check(shut(client), "closed")
	eq(client.messages, [] as Array[String], "no answer")
	eq(events, [] as Array[String], "no seat")


## The limit is 4 s: there after 3 s without a word, gone 1.5 s later.
func test_a_silent_player_is_noticed() -> void:
	start()
	var client := player()
	server.step(3000)
	eq(events, ["joined 1"] as Array[String], "still there at 3 s")
	server.step(1500)
	eq(events, ["joined 1", "gone 1"] as Array[String], "gone after 4.5 s")
	check(shut(client), "closed")


## Noticed within a wait, which is 2 s of host time: well before the silence limit.
func test_a_dropped_client_is_noticed() -> void:
	start()
	var client := player()
	client.socket.close(-1)
	check(until(func() -> bool: return events.has("gone 1")), "gone")


func test_one_step_handles_a_bounded_number_of_packets_of_one_player() -> void:
	start()
	var client := player()
	for seq in range(1, 13):
		client.socket.send_text(Codec.encode(Message.input(seq, 0, 0, 0)))
	OS.delay_msec(50)
	events.clear()
	server.step(0)
	eq(events.size(), 8, "inputs in the first step")
	check(until(func() -> bool: return events.size() == 12), "the rest follow")
	eq(events.back() if not events.is_empty() else "", "input 1 seq 12", "in order")


func test_a_connection_that_never_shakes_hands_is_dropped() -> void:
	start()
	var raw := raw_connect()
	check(until(func() -> bool: return raw_status(raw) == StreamPeerTCP.STATUS_CONNECTED and server.pending() == 1),
		"waiting")
	server.step(2000)
	eq(server.pending(), 1, "still waiting at 2 s")
	server.step(HostServer.HANDSHAKE_MS - 2000)
	eq(server.pending(), 0, "forgotten at the deadline")
	check(until(func() -> bool: return raw_status(raw) != StreamPeerTCP.STATUS_CONNECTED), "disconnected")


func test_connections_still_shaking_hands_are_capped() -> void:
	start()
	var raws: Array[StreamPeerTCP] = []
	for i in 9:
		raws.append(raw_connect())
	var open := func() -> int:
		return raws.filter(func(r: StreamPeerTCP) -> bool: return raw_status(r) == StreamPeerTCP.STATUS_CONNECTED).size()
	check(until(func() -> bool: return server.pending() == 8 and open.call() == 8), "8 wait, the 9th is shut")
	eq(server.pending(), 8, "waiting")


func test_state_goes_to_the_seat_asked_for() -> void:
	start()
	var first := player()
	var second := player()
	check(server.send_state(2, 7, 3), "sent")
	check(got(second, 2), "arrived")
	eq(second.messages.slice(1), ['{"v":4,"t":"state","seq":7,"ack":3,"got":0}'] as Array[String], "seat 2")
	eq(first.messages.size(), 1, "seat 1 got only its welcome")
	check(not server.send_state(3, 1, 0), "an empty seat takes nothing")


func test_a_connection_number_is_never_used_again() -> void:
	start()
	var client := player()
	var first := server.connection_of(1)
	client.socket.close(-1)
	check(until(func() -> bool: return events.has("gone 1")), "gone")
	eq(server.connection_of(1), -1, "nobody on the seat")
	player()
	check(server.connection_of(2) > first, "got %d, want above %d" % [server.connection_of(2), first])


func test_close_ends_every_connection_and_frees_the_port() -> void:
	start()
	var joined := player()
	var waiting := connect_client()
	var raw := raw_connect()
	check(until(func() -> bool: return server.pending() == 1), "one half open")
	var port := server.port()
	server.close()
	check(shut(joined), "player sees the close")
	check(shut(waiting), "waiting client sees the close")
	check(until(func() -> bool: return raw_status(raw) != StreamPeerTCP.STATUS_CONNECTED), "half open one is cut")
	eq(events, ["joined 1", "gone 1"] as Array[String], "told")
	check(port_is_free(port), "port free")


func test_leaving_the_tree_closes_everything() -> void:
	start()
	tree.root.add_child(server)
	var client := player()
	var port := server.port()
	tree.root.remove_child(server)
	check(shut(client), "player sees the close")
	check(port > 0 and port_is_free(port), "port free")
