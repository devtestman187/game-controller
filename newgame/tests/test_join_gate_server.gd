## The limits of one address over real loopback sockets, where every phone has the same one.
extends "res://tests/join_net_case.gd"


func _guess() -> Client:
	var client := connect_client()
	var wrong := "%04d" % ((server.code().to_int() + 1) % 10000)
	client.socket.send_text(Codec.encode(Message.join_with_code(wrong)))
	check(shut(client), "guess closed")
	return client


func test_the_server_counts_wrong_codes_by_address() -> void:
	start()
	for i in 3:
		_guess()
	var client := player()
	eq(client.messages, refused("wait"), "the right code from the same address")


func test_a_3rd_silent_connection_of_one_address_is_shut() -> void:
	start()
	var first := connect_client()
	var second := connect_client()
	var third := connect_client()
	server.step(2001)
	check(shut(third), "3rd shut")
	eq(third.messages, refused("full"), "answer")
	eq([first.state(), second.state()], [WebSocketPeer.STATE_OPEN, WebSocketPeer.STATE_OPEN], "the first 2 stay")


## All 8 are connected before the first says anything, so 6 of them are over the limit.
func test_8_phones_of_one_address_that_arrive_together_are_all_seated() -> void:
	start()
	for i in 8:
		connect_client()
	for client in clients:
		client.socket.send_text(join_text())
	check(until(func() -> bool: return events.size() >= 8), "joined: got %d, want 8" % events.size())
	eq(events.size(), 8, "players told")
