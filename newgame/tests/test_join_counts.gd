## What the host could not carry: states skipped for a phone that is behind, packets too big to take, and a burst of
## inputs after a stall.
extends "res://tests/join_net_case.gd"

const LinkStats := preload("res://scripts/join/link_stats.gd")

## One second of inputs at 60 a second.
const BURST := 60

var skipped: Array[int] = []
var dropped: Array[int] = []


func _listen() -> void:
	start()
	server.state_skipped.connect(func(seat: int) -> void: skipped.append(seat))
	server.packet_dropped.connect(func(seat: int) -> void: dropped.append(seat))


## Each input is about 80 bytes, so 60 are far over the socket's 1024 bytes and 16 packets.
func test_60_inputs_at_once_all_arrive_and_the_player_stays() -> void:
	_listen()
	var client := player()
	for seq in range(1, BURST + 1):
		client.socket.send_text(Codec.encode(Message.input(seq, 0.123456, -0.654321, 255)))
	for i in 50:
		client.poll()
		OS.delay_msec(1)
	check(until(func() -> bool: return events.size() >= BURST + 1), "all arrive: %d events" % events.size())
	eq(events.size(), BURST + 1, "joined and 60 inputs, never gone")
	eq(events.back(), "input 1 seq 60", "the last one")
	eq(client.state(), WebSocketPeer.STATE_OPEN, "still connected")
	eq(dropped, [] as Array[int], "none dropped")


## 2000 bytes is over the socket's limit and 300 over the message limit of 256.
func test_a_packet_too_big_is_counted_for_its_seat() -> void:
	_listen()
	var first := player()
	var second := player()
	first.socket.send_text("x".repeat(2000))
	check(shut(first), "ended")
	eq(dropped, [1] as Array[int], "over the socket's limit")
	second.socket.send_text("x".repeat(300))
	check(shut(second), "ended")
	eq(dropped, [1, 2] as Array[int], "over the message limit")


func test_a_bad_message_of_a_good_size_is_not_a_drop() -> void:
	_listen()
	var client := player()
	client.socket.send_text("x".repeat(256))
	check(shut(client), "ended")
	eq(dropped, [] as Array[int], "not for its size")


## Nothing is polled, so what is sent stays in the host's buffer.
func test_a_state_held_back_is_counted_for_its_seat() -> void:
	_listen()
	player()
	var refused_sends := 0
	for i in 100000:
		if not server.send_state(1, i + 1, 0):
			refused_sends += 1
		if refused_sends == 3:
			break
	eq(refused_sends, 3, "the buffer filled")
	eq(skipped, [1, 1, 1] as Array[int], "each one counted")


func test_a_state_for_an_empty_seat_is_not_a_skip() -> void:
	_listen()
	check(not server.send_state(5, 1, 0), "nobody there")
	eq(skipped, [] as Array[int], "not counted")


func test_the_hosts_link_lines_count_skips_and_drops() -> void:
	var stats := LinkStats.new(3)
	stats.host_side = true
	stats.step(0)
	stats.skipped_state()
	stats.skipped_state()
	stats.dropped_packet()
	eq(stats.step(10000), "LINK side=host seat=3 seconds=10.0 skipped=2 dropped=1", "first 10 s")
	stats.skipped_state()
	eq(stats.step(20000), "LINK side=host seat=3 seconds=10.0 skipped=1 dropped=0", "next 10 s")
	eq(stats.finish(25000), "LINK-FINAL side=host seat=3 seconds=25.0 skipped=3 dropped=1", "whole run")
