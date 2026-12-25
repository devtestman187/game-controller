## What a phone receives in the party race and when, against the recording in traces/race_messages.txt
## (make_race_messages.gd), and how often a race message is made into text: once each time it is sent.
extends "res://tests/join_net_case.gd"

const HostRace := preload("res://scripts/join/host_race.gd")
const Options := preload("res://scripts/race/race_options.gd")
const RaceMessages := preload("res://tests/traces/race_messages.gd")

## The messages the race handed to the link, each made into text there as host_server.gd send_race() does.
var sends := 0


func _take(_seat: int, message: Message) -> bool:
	Codec.encode(message)
	sends += 1
	return true


func test_the_phones_are_sent_the_recorded_messages_at_the_recorded_times() -> void:
	_compare_sent(RaceMessages.PATH, RaceMessages.record())


func test_through_a_pause_the_phones_are_sent_the_recorded_messages() -> void:
	_compare_sent(RaceMessages.PAUSE_PATH, RaceMessages.record_with_a_pause())


func _compare_sent(path: String, got_lines: PackedStringArray) -> void:
	var want := FileAccess.get_file_as_string(path).replace("\r", "").split("\n", false)
	check(want.size() > 100, "a recording: %d lines" % want.size())
	eq(got_lines.size(), want.size(), "how many")
	for i in mini(got_lines.size(), want.size()):
		if got_lines[i] != want[i]:
			eq(got_lines[i], want[i], "line %d, the first that differs" % (i + 1))
			return


# 200 pictures of 10 ms with nothing changing: sent at once and again 1000 ms later.
func test_an_unchanged_message_is_made_into_text_only_when_it_is_sent() -> void:
	var race := HostRace.new(_take)
	race.joined(1, 1)
	var before := Codec.encodings
	for i in 200:
		race.step(10)
	eq(sends, 2, "sends")
	eq(Codec.encodings - before, 2, "made into text")


# The bolts change in every one of 100 pictures of 10 ms: one message every 100 ms.
func test_a_changing_message_is_made_into_text_ten_times_a_second() -> void:
	var race := HostRace.new(_take)
	race.joined(1, 1)
	race.start(Options.new(), 3)
	var before := Codec.encodings
	for i in 100:
		race.session.sim.cars["s1"].bolts = i
		race.step(10)
	eq(sends, 10, "sends")
	eq(Codec.encodings - before, 10, "made into text")


func test_the_server_makes_a_race_message_into_text_once() -> void:
	start()
	player()
	var message := Message.new()
	message.type = Message.RACE
	message.phase = Message.PHASE_RACE
	var before := Codec.encodings
	check(server.send_race(1, message), "sent")
	eq(Codec.encodings - before, 1, "made into text")
	check(not server.send_race(2, message), "an empty seat takes nothing")
	eq(Codec.encodings - before, 1, "and costs nothing")
