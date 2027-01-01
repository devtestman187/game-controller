## The host's side of the play stats: kept per player only with their yes, through a reconnect, until a new party; a
## wrong, late, double or oversized message changes nothing and ends nothing. Over the real server and party host.
extends "res://tests/party_host_case.gd"

const Wire := preload("res://scripts/stats/stats_wire.gd")
const HostStats := preload("res://scripts/stats/host_stats.gd")

const INSTALL := "0123456789abcdef0123456789abcdef"
const NOTHING: Dictionary = {"share": false, "touch": {}}


func _facts() -> Wire.Facts:
	var facts := Wire.Facts.new()
	facts.share = true
	facts.touch["rally"] = {"t": 3, "pr": {"a": 2}, "hs": {"a": 0.5}, "hm": {"a": 0.5}, "em": {"5,1": 1},
		"nm": {}, "so": {}, "rp": {}, "ss": 1.5, "se": 0.25, "ps": 40.0}
	facts.device = {"kind": "phone", "model": "Pixel 7", "os": "Android 15", "screen": "2400x1080",
		"install": INSTALL, "camera": 1, "tilt": 40, "stick": 120, "floating": true}
	facts.join = {"tries": 2, "tookS": 3.5, "failed": {"full": 1}}
	facts.errors = 2
	facts.fun = 3
	facts.ping = {"median": 20, "p95": 45}
	return facts


## What the host hands out for _facts().
func _kept() -> Dictionary:
	return {"share": true,
		"touch": {"rally": {"t": 3, "pr": {"a": 2}, "hs": {"a": 0.5}, "hm": {"a": 0.5}, "em": {"5,1": 1},
			"nm": {}, "so": {}, "rp": {}, "ss": 1.5, "se": 0.25, "ps": 40.0}},
		"device": {"kind": "phone", "model": "Pixel 7", "os": "Android 15", "screen": "2400x1080"},
		"install": INSTALL,
		"settings": {"camera": 1, "tilt": 40, "stick": 120, "floating": true},
		"join": {"tries": 2, "tookS": 3.5, "failed": {"full": 1}},
		"errors": 2, "fun": 3, "ping": {"median": 20, "p95": 45}}


## A message as the host reads it off the wire.
func _read(message: Message) -> Message:
	return Codec.decode(Codec.encode(message).to_utf8_buffer()).message


func _give(stats: HostStats, player: int, facts: Wire.Facts, first_n := 1) -> void:
	for message in Wire.messages(facts, first_n):
		stats.take(player, _read(message))


func test_what_a_phone_with_a_yes_says_is_handed_out() -> void:
	var stats := HostStats.new()
	_give(stats, 1, _facts())
	eq(stats.of(1), _kept(), "player 1")
	eq(stats.of(2), NOTHING, "nobody else")


func test_nothing_is_kept_before_a_yes() -> void:
	var stats := HostStats.new()
	var messages := Wire.messages(_facts(), 1)
	for message: Message in messages.slice(1):
		stats.take(1, _read(message))
	eq(stats.of(1), NOTHING, "no share yet")
	stats.take(1, _read(messages[0]))
	eq(stats.of(1), {"share": true, "touch": {}}, "what came before the yes is gone")


func test_a_later_no_takes_back_what_was_sent() -> void:
	var stats := HostStats.new()
	_give(stats, 1, _facts())
	_give(stats, 2, _facts())
	stats.take(1, _read(Message.share(false)))
	eq(stats.of(1), NOTHING, "taken back")
	eq(stats.of(2), _kept(), "another player's stays")
	stats.take(1, _read(Message.share(true)))
	eq(stats.of(1), {"share": true, "touch": {}}, "a new yes starts empty")


func test_a_double_message_counts_once() -> void:
	var stats := HostStats.new()
	_give(stats, 1, _facts())
	_give(stats, 1, _facts())
	eq(stats.of(1), _kept(), "the same numbers twice")


## 3 + 4 touches, presses of a 2 + 1, holds of a 0.5 + 2 s with the longest 2 s, 40 + 30 s played.
func test_two_games_of_a_kind_add_up() -> void:
	var stats := HostStats.new()
	var facts := Wire.Facts.new()
	facts.share = true
	facts.touch["rally"] = {"t": 3, "pr": {"a": 2}, "hs": {"a": 0.5}, "hm": {"a": 0.5}, "ps": 40.0}
	_give(stats, 1, facts, 1)
	facts.touch["rally"] = {"t": 4, "pr": {"a": 1, "b": 1}, "hs": {"a": 2.0}, "hm": {"a": 2.0}, "ps": 30.0}
	_give(stats, 1, facts, 100)
	var rally: Dictionary = stats.of(1)["touch"]["rally"]
	eq(rally["t"], 7, "touches")
	eq(rally["pr"], {"a": 3, "b": 1}, "presses")
	eq(rally["hs"], {"a": 2.5}, "hold seconds")
	eq(rally["hm"], {"a": 2.0}, "longest hold")
	eq(rally["ps"], 70.0, "seconds played")


func test_what_is_handed_out_is_a_copy() -> void:
	var stats := HostStats.new()
	_give(stats, 1, _facts())
	stats.of(1)["touch"]["rally"]["pr"]["a"] = 99
	eq(stats.of(1), _kept(), "unchanged")


func test_a_new_party_is_empty_and_keeps_the_yes() -> void:
	var stats := HostStats.new()
	_give(stats, 1, _facts())
	stats.new_party()
	eq(stats.of(1), {"share": true, "touch": {}}, "counts gone")


func _send_all(client: Client, messages: Array[Message]) -> void:
	for message in messages:
		client.socket.send_text(Codec.encode(message))


## The host has read all that a client sent once it has answered a ping sent after it.
func _heard_all(client: Client) -> bool:
	var pong := Codec.encode(Message.ping(77, true))
	client.messages.erase(pong)
	client.socket.send_text(Codec.encode(Message.ping(77, false)))
	return until(func() -> bool: return client.messages.has(pong))


func test_a_players_stats_stay_through_a_reconnect() -> void:
	open_room(1)
	var secret := first_answer(clients[0]).secret
	_send_all(clients[0], Wire.messages(_facts(), 1))
	check(_heard_all(clients[0]), "heard")
	eq(server.stats.of(1), _kept(), "kept")
	drop(clients[0], 1)
	var back := arrive(Codec.encode(Message.join_with_secret(secret)))
	eq(server.stats.of(1), _kept(), "kept while back")
	back.socket.send_text(Codec.encode(Message.tally(50, "more", "", {"errors": 5})))
	check(_heard_all(back), "heard again")
	eq(server.stats.of(1)["errors"], 5, "the yes still holds")


## A phone's burst of every message at the largest numbers: all of it arrives.
func test_a_whole_batch_sent_at_once_arrives() -> void:
	open_room(1)
	var facts := Wire.Facts.new()
	facts.share = true
	for game: String in ["rally", "shape"]:
		var counts := {}
		for i in 12:
			counts["abcdefghijklm_%02d" % i] = 100000
		facts.touch[game] = {"t": 1, "pr": counts, "nm": counts, "so": counts, "rp": counts, "hs": counts, "hm": counts}
	facts.ping = {"median": 5, "p95": 6}
	_send_all(clients[0], Wire.messages(facts, 1))
	check(_heard_all(clients[0]), "heard")
	var kept: Dictionary = server.stats.of(1)
	eq(kept.get("ping"), {"median": 5, "p95": 6}, "the last message")
	var touch: Dictionary = kept["touch"]
	var shape: Dictionary = touch.get("shape", {})
	var longest: Dictionary = shape.get("hm", {})
	eq(longest.size(), 12, "every longest hold of the second game")


func test_a_wrong_or_oversized_message_changes_nothing_and_ends_nothing() -> void:
	open_room(1)
	_send_all(clients[0], Wire.messages(_facts(), 1))
	var head := '{"v":7,"t":"tally","n":90,"part":"more","mode":"",'
	for text: String in [
			head + '"data":{"fun":9}}',
			head + '"data":{"fun":1},"extra":1}',
			head + '"data":{"fun":1}}' + " ".repeat(300),
			head + '"data":{"fun":',
			'{"v":7,"t":"share","yes":"no"}',
	]:
		clients[0].socket.send_text(text)
	check(_heard_all(clients[0]), "the line is open")
	eq(server.stats.of(1), _kept(), "nothing changed")
	check(hosting.party.player(1).here, "still here")


func test_a_tally_before_a_seat_is_dropped_and_the_phone_may_still_join() -> void:
	open_room(0)
	var early := connect_client()
	early.socket.send_text(Codec.encode(Message.share(true)))
	early.socket.send_text(Codec.encode(Message.tally(1, "more", "", {"errors": 1})))
	early.socket.send_text(join_text())
	check(got(early, 1), "answered")
	eq(first_answer(early).type, Message.WELCOME, "welcomed")
	eq(server.stats.of(1), NOTHING, "nothing from before")


func test_play_again_and_new_party_start_empty_but_the_end_keeps() -> void:
	open_room(1)
	_send_all(clients[0], Wire.messages(_facts(), 1))
	check(_heard_all(clients[0]), "heard")
	start_to_card()
	picture()
	check(screen(Asks.What.END), "ended")
	picture()
	eq(server.stats.of(1), _kept(), "kept on the end page")
	check(screen(Asks.What.AGAIN), "again")
	picture()
	eq(server.stats.of(1), {"share": true, "touch": {}}, "play again starts empty")
	_send_all(clients[0], Wire.messages(_facts(), 100))
	check(_heard_all(clients[0]), "heard")
	check(screen(Asks.What.END), "ended")
	picture()
	check(screen(Asks.What.FRESH), "new party")
	picture()
	eq(server.stats.of(1), {"share": true, "touch": {}}, "new party starts empty")


func test_what_is_sent_in_the_lobby_is_in_the_first_party() -> void:
	open_room(1)
	_send_all(clients[0], Wire.messages(_facts(), 1))
	check(_heard_all(clients[0]), "heard")
	start_to_card()
	picture()
	eq(server.stats.of(1), _kept(), "a start is no new party")
