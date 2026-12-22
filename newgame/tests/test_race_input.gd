## The race's inputs, turned into one steer. The screen here is 1000 wide, so its halves meet at 500.
extends "res://tests/case.gd"

const RaceInput := preload("res://scripts/race/race_input.gd")
const Steer := preload("res://scripts/rally/steer.gd")

const WIDTH := 1000.0


func _touch(input: RaceInput, finger: int, x: float, down: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.index = finger
	event.position = Vector2(x, 300.0)
	event.pressed = down
	input.take(event, WIDTH)


func _drag(input: RaceInput, finger: int, x: float) -> void:
	var event := InputEventScreenDrag.new()
	event.index = finger
	event.position = Vector2(x, 300.0)
	input.take(event, WIDTH)


func _key(input: RaceInput, code: Key, down: bool, echo := false) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.pressed = down
	event.echo = echo
	input.take(event, WIDTH)


func _button(input: RaceInput, button: JoyButton, down: bool, device := 0) -> void:
	var event := InputEventJoypadButton.new()
	event.button_index = button
	event.pressed = down
	event.device = device
	input.take(event, WIDTH)


func _stick(input: RaceInput, value: float, axis := JOY_AXIS_LEFT_X, device := 0) -> void:
	var event := InputEventJoypadMotion.new()
	event.axis = axis
	event.axis_value = value
	event.device = device
	input.take(event, WIDTH)


func _click(input: RaceInput, x: float, down: bool, button := MOUSE_BUTTON_LEFT, device := 0) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = button
	event.position = Vector2(x, 300.0)
	event.pressed = down
	event.device = device
	input.take(event, WIDTH)


func _move(input: RaceInput, x: float) -> void:
	var event := InputEventMouseMotion.new()
	event.position = Vector2(x, 300.0)
	input.take(event, WIDTH)


func _is(input: RaceInput, want: Steer.Kind, what: String) -> void:
	eq(input.steer(), want, what)


func test_nothing_held_is_straight() -> void:
	_is(RaceInput.new(), Steer.Kind.NONE, "new")


func test_a_finger_steers_to_the_side_of_the_screen_it_is_on() -> void:
	for at: Array in [[0.0, Steer.Kind.LEFT], [499.0, Steer.Kind.LEFT], [500.0, Steer.Kind.RIGHT],
			[999.0, Steer.Kind.RIGHT]]:
		var input := RaceInput.new()
		var x: float = at[0]
		var want: Steer.Kind = at[1]
		_touch(input, 0, x, true)
		_is(input, want, "finger at %s" % x)
		_touch(input, 0, x, false)
		_is(input, Steer.Kind.NONE, "lifted from %s" % x)


func test_both_halves_at_once_are_straight_and_lifting_one_leaves_the_other() -> void:
	var input := RaceInput.new()
	_touch(input, 0, 100.0, true)
	_touch(input, 1, 900.0, true)
	_is(input, Steer.Kind.NONE, "both")
	_touch(input, 0, 100.0, false)
	_is(input, Steer.Kind.RIGHT, "the right one stays")
	_touch(input, 0, 100.0, true)
	_touch(input, 1, 900.0, false)
	_is(input, Steer.Kind.LEFT, "the left one stays")


func test_two_fingers_on_one_half_are_one_until_both_lift() -> void:
	var input := RaceInput.new()
	_touch(input, 0, 100.0, true)
	_touch(input, 1, 200.0, true)
	_touch(input, 0, 100.0, false)
	_is(input, Steer.Kind.LEFT, "one still down")
	_touch(input, 1, 200.0, false)
	_is(input, Steer.Kind.NONE, "none down")


func test_a_finger_that_slides_across_takes_the_side_it_is_on() -> void:
	var input := RaceInput.new()
	_touch(input, 3, 100.0, true)
	_drag(input, 3, 700.0)
	_is(input, Steer.Kind.RIGHT, "slid to the right half")


func test_a_drag_of_a_finger_not_down_steers_nothing() -> void:
	var input := RaceInput.new()
	_touch(input, 0, 100.0, true)
	input.release_all()
	_drag(input, 0, 100.0)
	_is(input, Steer.Kind.NONE, "a drag after a release")


func test_the_left_mouse_button_steers_like_a_finger_while_it_is_down() -> void:
	var input := RaceInput.new()
	_move(input, 100.0)
	_is(input, Steer.Kind.NONE, "a move with no button")
	_click(input, 100.0, true)
	_is(input, Steer.Kind.LEFT, "down on the left half")
	_move(input, 700.0)
	_is(input, Steer.Kind.RIGHT, "slid to the right half")
	_click(input, 700.0, false)
	_is(input, Steer.Kind.NONE, "up")
	_move(input, 100.0)
	_is(input, Steer.Kind.NONE, "a move after letting go")


func test_other_mouse_buttons_and_the_mouse_made_from_a_touch_steer_nothing() -> void:
	var input := RaceInput.new()
	_click(input, 100.0, true, MOUSE_BUTTON_RIGHT)
	_click(input, 100.0, true, MOUSE_BUTTON_WHEEL_UP)
	_is(input, Steer.Kind.NONE, "right button and wheel")
	# The engine also sends a touch as a mouse click; counted, it would outlast a finger that slid to the other side.
	_click(input, 100.0, true, MOUSE_BUTTON_LEFT, InputEvent.DEVICE_ID_EMULATION)
	_is(input, Steer.Kind.NONE, "made from a touch")


func test_arrows_a_d_and_the_remote() -> void:
	for pair: Array in [[KEY_LEFT, Steer.Kind.LEFT], [KEY_A, Steer.Kind.LEFT], [KEY_RIGHT, Steer.Kind.RIGHT],
			[KEY_D, Steer.Kind.RIGHT], [KEY_W, Steer.Kind.NONE]]:
		var input := RaceInput.new()
		var code: Key = pair[0]
		var want: Steer.Kind = pair[1]
		_key(input, code, true)
		_is(input, want, "key %d down" % code)
		_key(input, code, false)
		_is(input, Steer.Kind.NONE, "key %d up" % code)


func test_a_repeated_key_does_not_press_again_after_a_release() -> void:
	var input := RaceInput.new()
	_key(input, KEY_LEFT, true)
	input.release_all()
	_key(input, KEY_LEFT, true, true)
	_is(input, Steer.Kind.NONE, "echo")


func test_the_pad_directions() -> void:
	for pair: Array in [[JOY_BUTTON_DPAD_LEFT, Steer.Kind.LEFT], [JOY_BUTTON_DPAD_RIGHT, Steer.Kind.RIGHT],
			[JOY_BUTTON_A, Steer.Kind.NONE]]:
		var input := RaceInput.new()
		var button: JoyButton = pair[0]
		var want: Steer.Kind = pair[1]
		_button(input, button, true)
		_is(input, want, "button %d down" % button)
		_button(input, button, false)
		_is(input, Steer.Kind.NONE, "button %d up" % button)


# The dead zone is 0.3 of the stick's travel, each way.
func test_the_left_stick_has_a_dead_zone() -> void:
	for pair: Array in [[-1.0, Steer.Kind.LEFT], [-0.31, Steer.Kind.LEFT], [-0.29, Steer.Kind.NONE],
			[0.0, Steer.Kind.NONE], [0.29, Steer.Kind.NONE], [0.31, Steer.Kind.RIGHT], [1.0, Steer.Kind.RIGHT]]:
		var input := RaceInput.new()
		var value: float = pair[0]
		var want: Steer.Kind = pair[1]
		_stick(input, value)
		_is(input, want, "stick at %s" % value)


func test_the_stick_back_in_the_middle_lets_go_and_other_axes_do_nothing() -> void:
	var input := RaceInput.new()
	_stick(input, 1.0, JOY_AXIS_RIGHT_X)
	_stick(input, 1.0, JOY_AXIS_LEFT_Y)
	_is(input, Steer.Kind.NONE, "other axes")
	_stick(input, 1.0)
	_stick(input, 0.05)
	_is(input, Steer.Kind.NONE, "back in the middle")


func test_opposite_sides_from_different_sources_are_straight() -> void:
	var input := RaceInput.new()
	_key(input, KEY_LEFT, true)
	_stick(input, 1.0)
	_is(input, Steer.Kind.NONE, "key left and stick right")


func test_a_lost_focus_or_a_reset_releases_everything() -> void:
	for what: int in [Node.NOTIFICATION_APPLICATION_FOCUS_OUT, Node.NOTIFICATION_WM_WINDOW_FOCUS_OUT,
			Node.NOTIFICATION_APPLICATION_PAUSED]:
		var input := _all_left()
		input.note(what)
		_is(input, Steer.Kind.NONE, "after notification %d" % what)
	var reset := _all_left()
	reset.release_all()
	_is(reset, Steer.Kind.NONE, "after a reset")


func test_another_notification_releases_nothing() -> void:
	var input := _all_left()
	input.note(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	_is(input, Steer.Kind.LEFT, "focus back")


func test_an_unplugged_pad_lets_go_and_the_rest_stays() -> void:
	var input := RaceInput.new()
	_button(input, JOY_BUTTON_DPAD_LEFT, true, 1)
	_stick(input, -1.0, JOY_AXIS_LEFT_X, 1)
	_key(input, KEY_RIGHT, true)
	input.drop_device(1)
	_is(input, Steer.Kind.RIGHT, "the key stays")


func _all_left() -> RaceInput:
	var input := RaceInput.new()
	_touch(input, 0, 100.0, true)
	_key(input, KEY_LEFT, true)
	_button(input, JOY_BUTTON_DPAD_LEFT, true)
	_stick(input, -1.0)
	return input
