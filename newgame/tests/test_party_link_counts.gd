## The party's host tells each phone how many of its inputs it heard, so the phone's LINK lines count, lose and time
## them as on the Join page, at two state messages a second beside the race's ten.
extends "res://tests/party_phone_case.gd"

const LinkStats := preload("res://scripts/join/link_stats.gd")

## One picture at 60 a second, so that a page's picture sends exactly one input.
const FRAME_MS := 17
## 680 ms of pictures: past the host's next state, so that everything sent is answered.
const ANSWER_PICTURES := 40


## The host and the wire only: the phone's page takes no picture, so it sends no input.
func _carry(client: JoinClient) -> void:
	for i in ANSWER_PICTURES:
		hosting.step(FRAME_MS)
		client.step(FRAME_MS)
		other.step(FRAME_MS)
		OS.delay_msec(1)


func test_the_phone_counts_every_one_of_100_inputs() -> void:
	await _in_lobby()
	var player := _phone().player
	_carry(player.client)
	eq(player.stats.flying(), 0, "nothing in flight before")
	var run := player.stats.run
	var before: Array[int] = [run.sent, run.received, run.lost]
	for i in 100:
		hosting.step(FRAME_MS)
		player.picture(FRAME_MS)
		OS.delay_msec(1)
	_carry(player.client)
	eq([run.sent - before[0], run.received - before[1], run.lost - before[2]], [100, 100, 0], "sent, counted, lost")


## One picture of a raw phone: the host steps and every state that came is noted. Returns how many came.
func _raw_picture(phone: Client, stats: LinkStats, now_ms: int, delta_ms: int) -> int:
	tick(delta_ms)
	var states := 0
	for text in phone.messages:
		var message := Codec.decode(text.to_utf8_buffer()).message
		if message.type == Message.STATE:
			states += 1
			stats.answered(message.ack, now_ms, message.got)
	phone.messages.clear()
	return states


func _say_input(phone: Client, number: int) -> void:
	phone.socket.send_text(Codec.encode(Message.input(number, 0.0, 0.0, 0)))


func test_with_every_fifth_input_dropped_the_loss_reads_a_fifth() -> void:
	open_room(0)
	var phone := arrive(join_text())
	var stats := LinkStats.new(1)
	var now_ms := 0
	for number in range(1, 101):
		now_ms += FRAME_MS
		stats.sent(number, now_ms)
		if number % 5 != 0:
			_say_input(phone, number)
		_raw_picture(phone, stats, now_ms, FRAME_MS)
	for i in ANSWER_PICTURES:
		now_ms += FRAME_MS
		_raw_picture(phone, stats, now_ms, FRAME_MS)
	# The last input was dropped and nothing newer answers it, so it is lost by its age.
	stats.step(now_ms + LinkStats.LinkTally.LOST_AFTER_MS + 1)
	eq([stats.run.sent, stats.run.received, stats.run.lost], [100, 80, 20], "sent, counted, lost")


func test_a_phone_that_drives_is_sent_two_states_a_second() -> void:
	open_room(0)
	var phone := arrive(join_text())
	var stats := LinkStats.new(1)
	var number := 0
	var first := 0
	while first == 0 and number < MOST_PICTURES:
		number += 1
		_say_input(phone, number)
		first = _raw_picture(phone, stats, number, 10)
	eq(first, 1, "a first state")
	# 2250 ms after it: states at 500, 1000, 1500 and 2000 ms, and 250 ms for the last to arrive.
	var states := 0
	for i in 225:
		number += 1
		_say_input(phone, number)
		states += _raw_picture(phone, stats, number, 10)
	eq(states, 4, "states in 2.25 s")


func test_a_phone_that_sends_no_input_is_sent_no_state() -> void:
	open_room(0)
	var phone := arrive(join_text())
	var states := 0
	for i in 100:
		states += _raw_picture(phone, LinkStats.new(1), 0, 10)
	eq(states, 0, "nothing to answer")
