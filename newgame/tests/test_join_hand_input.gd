## A hand's input on the wire: 3 bits held and 5 bits counting taps of Grab in the buttons byte, the host's reading of
## them, and the phone's pace: at most 30 stick messages a second, a button at once.
extends "res://tests/case.gd"

const HandInput := preload("res://scripts/join/hand_input.gd")
const HandPace := preload("res://scripts/join/hand_pace.gd")
const Message := preload("res://scripts/join/message.gd")
const Codec := preload("res://scripts/join/codec.gd")

## Bits by hand: Grab 1, Turn left 2, Turn right 4; the tap count starts at bit 3, so one tap is 8.
const GRAB := 1
const TURN_LEFT := 2
const TURN_RIGHT := 4


func _heard(all_buttons: Array[int]) -> HandInput:
	var heard := HandInput.new()
	for buttons in all_buttons:
		heard.hear(0.0, 0.0, buttons)
	return heard


## A pace whose first message, of a resting stick, has gone.
func _resting() -> HandPace:
	var pace := HandPace.new()
	check(pace.wants(16, 0.0, 0.0), "the first picture sends")
	pace.sent(0.0, 0.0)
	return pace


## Sends in `pictures` of these lengths, over and over, with a stick that moves in every one.
func _sends_in(pictures: Array[int], times: int) -> int:
	var pace := HandPace.new()
	var sends := 0
	var x := 0.0
	for i in times:
		for delta_ms in pictures:
			x += 0.001
			if pace.wants(delta_ms, x, -x):
				pace.sent(x, -x)
				sends += 1
	return sends


func test_the_buttons_byte_holds_what_is_held_and_how_many_taps() -> void:
	eq(HandInput.pack(GRAB, 0), 1, "Grab held")
	eq(HandInput.pack(0, 2), 16, "two taps: 2 x 8")
	eq(HandInput.pack(TURN_RIGHT, 1), 12, "4 + 8")
	eq(HandInput.pack(7, 31), 255, "the most: 7 + 31 x 8")
	eq(HandInput.pack(GRAB, 32), 1, "the count starts over after 31")
	eq([HandInput.held_in(255), HandInput.taps_in(255)], [7, 31], "and back")
	eq([HandInput.held_in(12), HandInput.taps_in(12)], [4, 1], "12")


func test_two_quick_taps_between_two_pictures_count_as_two() -> void:
	var pace := _resting()
	var heard := _heard([pace.buttons()])
	for i in 2:
		pace.press(GRAB)
		pace.release(GRAB)
	check(pace.wants(16, 0.0, 0.0), "something to send")
	eq(pace.buttons(), 16, "nothing held, two taps")
	heard.hear(0.0, 0.0, pace.buttons())
	eq(heard.take_taps(), 2, "both")
	eq(heard.take_taps(), 0, "once")


func test_a_button_held_down_is_one_tap_however_often_it_is_said() -> void:
	var pace := _resting()
	pace.press(GRAB)
	pace.press(GRAB)
	eq(pace.buttons(), 9, "held, one tap")
	eq(_heard([0, 9, 9, 9]).take_taps(), 1, "one")


func test_only_grab_counts_taps() -> void:
	var pace := _resting()
	pace.press(TURN_LEFT)
	pace.press(TURN_RIGHT)
	eq(pace.buttons(), 6, "both held, no tap")


func test_taps_over_the_end_of_the_count_still_count() -> void:
	# 30, then 1: 31, 0, 1 are three taps.
	eq(_heard([HandInput.pack(0, 30), HandInput.pack(0, 1)]).take_taps(), 3, "three")


func test_the_first_message_a_host_hears_is_where_the_count_starts() -> void:
	eq(_heard([HandInput.pack(0, 17)]).take_taps(), 0, "old taps are not taps now")
	eq(_heard([HandInput.pack(GRAB, 17)]).take_taps(), 1, "Grab held in it is one")
	eq(_heard([HandInput.pack(0, 17), HandInput.pack(0, 19)]).take_taps(), 2, "two since")


func test_a_quick_turn_between_two_steps_is_not_lost() -> void:
	var heard := _heard([TURN_LEFT, 0])
	eq(heard.take_held(), TURN_LEFT, "held at some time since the last step")
	eq(heard.take_held(), 0, "let go")


func test_a_button_that_stays_down_stays_held() -> void:
	var heard := _heard([TURN_RIGHT])
	eq([heard.take_held(), heard.take_held()], [4, 4], "both steps")


func test_stick_and_buttons_come_back_whole_over_the_wire() -> void:
	var pace := _resting()
	var heard := _heard([pace.buttons()])
	pace.press(GRAB)
	pace.press(TURN_RIGHT)
	# 1 + 4 held, one tap.
	eq(pace.buttons(), 13, "packed")
	var packet := Codec.encode(Message.input(5, -0.5, 0.75, pace.buttons())).to_utf8_buffer()
	var read := Codec.decode(packet).message
	heard.hear(read.x, read.y, read.buttons)
	eq([heard.x, heard.y], [-0.5, 0.75], "stick")
	eq([heard.take_held(), heard.take_taps()], [5, 1], "buttons")


func test_at_most_30_stick_messages_a_second() -> void:
	# 20 x (16 + 17 + 17) = 1000 ms at 60 pictures a second.
	eq(_sends_in([16, 17, 17], 20), 30, "60 pictures a second")
	# 40 x (8 + 8 + 9) = 1000 ms at 120 pictures a second.
	eq(_sends_in([8, 8, 9], 40), 30, "120 pictures a second")


func test_a_new_stick_goes_within_two_pictures() -> void:
	var pace := _resting()
	var first := pace.wants(17, 1.0, 0.0)
	check(first or pace.wants(17, 1.0, 0.0), "by the second")


func test_a_button_goes_at_once() -> void:
	var pace := _resting()
	check(not pace.wants(0, 0.0, 0.0), "control: nothing new")
	pace.press(GRAB)
	check(pace.wants(0, 0.0, 0.0), "the press")
	pace.sent(0.0, 0.0)
	check(not pace.wants(0, 0.0, 0.0), "once")
	pace.release(GRAB)
	check(pace.wants(0, 0.0, 0.0), "the release")


func test_a_stick_that_stays_is_said_again_every_100_ms() -> void:
	var pace := _resting()
	for i in 9:
		check(not pace.wants(10, 0.0, 0.0), "quiet at %d ms" % (10 * (i + 1)))
	check(pace.wants(10, 0.0, 0.0), "at 100 ms")
