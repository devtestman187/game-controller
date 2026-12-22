## Keys, a TV remote and a gamepad on the Shape Race screen, fed as real input events. The round has three 10 x 10
## squares. One step of 1/16 s moves the pointer 48 / 16 = 3 units and turns a piece 180 / 16 = 11.25 degrees.
## OK held on a piece turns it from 0.4 s on: 6 steps are 0.375 s (not yet), the 7th is 0.4375 s (turning).
extends "res://tests/case.gd"

const Scene := preload("res://scripts/shape/shape_scene.gd")
const Lie := preload("res://scripts/shape/shape_lie.gd")
const Loader := preload("res://scripts/shape/shape_loader.gd")
const Layout := preload("res://scripts/shape/shape_layout.gd")

const PHONE := Vector2i(844, 390)
const STEP_S := 0.0625
const START := Vector2(40, 60)

var scene: Scene
var spots: Layout


## Piece 0 lies loose under the pointer, far from every target; the others are out of reach.
func _start() -> void:
	scene = (load("res://scenes/shape.tscn") as PackedScene).instantiate()
	await mount(scene, PHONE)
	scene.set_process(false)
	var piece := '{"id": "p%d", "shape": {"rect": [10, 10]}, "color": "sky", "at": [%d, %d]}'
	scene.start(Loader.new().parse('{"id": "t", "name": "t", "level": "easy", "pieces": [%s, %s, %s]}'
		% [piece % [0, 20, 20], piece % [1, 50, 20], piece % [2, 20, 50]], "t"))
	spots = Layout.of(Vector2(PHONE), Rect2(Vector2.ZERO, Vector2(PHONE)))
	for i in 3:
		var lie: Lie = scene.game.board.lies[i]
		lie.state = Lie.State.LOOSE
		lie.pos = START if i == 0 else Vector2(140, 20 + 20 * i)
		lie.angle_deg = 0.0
	scene.game.board.pointer = START


func _push(event: InputEvent) -> void:
	scene.get_viewport().push_input(event, true)


func _key(code: Key, down: bool, echo := false) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.pressed = down
	event.echo = echo
	_push(event)


func _button(button: JoyButton, down: bool, device := 0) -> void:
	var event := InputEventJoypadButton.new()
	event.device = device
	event.button_index = button
	event.pressed = down
	_push(event)


func _axis(axis: JoyAxis, value: float, device := 0) -> void:
	var event := InputEventJoypadMotion.new()
	event.device = device
	event.axis = axis
	event.axis_value = value
	_push(event)


func _finger(at: Vector2, down: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.index = 1
	event.position = at
	event.pressed = down
	_push(event)


func _steps(count: int) -> void:
	for i in count:
		scene._process(STEP_S)


func _tap_ok() -> void:
	_key(KEY_ENTER, true)
	_steps(1)
	_key(KEY_ENTER, false)
	_steps(1)


func _held() -> int:
	return scene.game.board.held


func _angle() -> float:
	return scene.game.board.lies[0].angle_deg


func _near(got: Vector2, want: Vector2, what: String) -> void:
	check(got.distance_to(want) < 0.002, "%s: got %s, want %s" % [what, got, want])


func _turned(want_deg: float, what: String) -> void:
	check(absf(_angle() - want_deg) < 0.001, "%s: got %s deg, want %s" % [what, _angle(), want_deg])


func _quiet(what: String) -> void:
	var controls := scene.pad.read()
	_near(controls.move, Vector2.ZERO, what + " move")
	eq(controls.grab, false, what + " grab")
	eq(controls.turn_buttons, 0, what + " turn")
	eq(controls.turn_stick, 0.0, what + " turn stick")


func test_arrow_keys_move_and_stop() -> void:
	await _start()
	_key(KEY_LEFT, true)
	_near(scene.pad.read().move, Vector2(-1, 0), "left")
	_key(KEY_UP, true)
	# Two arrows are no faster than one: (-1, -1) / sqrt 2.
	_near(scene.pad.read().move, Vector2(-0.707107, -0.707107), "diagonal")
	_key(KEY_LEFT, false)
	_key(KEY_UP, false)
	_key(KEY_RIGHT, true)
	_key(KEY_DOWN, true)
	_near(scene.pad.read().move, Vector2(0.707107, 0.707107), "other diagonal")
	_key(KEY_RIGHT, false)
	_key(KEY_DOWN, false)
	_quiet("after the lifts")


func test_every_ok_key_picks_up_once_however_long_it_is_held() -> void:
	for code: Key in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]:
		await _start()
		_key(code, true)
		for i in 12:
			_key(code, true, true)
			_steps(1)
			eq(_held(), 0, "%d in hand at step %d" % [code, i])
		# The press that picked up never turns the piece.
		_turned(0.0, "no turn")
		_key(code, false)
		_steps(1)
		eq(_held(), 0, "%d still in hand after the lift" % code)
		unmount()


func test_a_short_ok_drops_when_it_is_let_go() -> void:
	await _start()
	_tap_ok()
	_key(KEY_ENTER, true)
	_steps(2)
	eq(_held(), 0, "not yet dropped")
	_key(KEY_ENTER, false)
	_steps(1)
	eq(_held(), -1, "dropped")


func test_a_short_ok_between_two_steps_still_drops() -> void:
	await _start()
	_tap_ok()
	eq(_held(), 0, "picked up")
	_key(KEY_SPACE, true)
	_key(KEY_SPACE, false)
	_steps(1)
	eq(_held(), -1, "dropped")


func test_a_long_ok_turns_the_held_piece_and_does_not_drop_it() -> void:
	await _start()
	_tap_ok()
	_key(KEY_ENTER, true)
	_steps(6)
	_turned(0.0, "not before 0.4 s")
	_steps(4)
	# 4 * 11.25
	_turned(45.0, "turning")
	_key(KEY_ENTER, false)
	_steps(3)
	_turned(45.0, "stopped")
	eq(_held(), 0, "still in hand")


## A finger drops the piece while OK is down: letting OK go must not pick it up again.
func test_a_waiting_ok_is_forgotten_when_the_piece_goes() -> void:
	await _start()
	_tap_ok()
	_key(KEY_ENTER, true)
	_steps(1)
	_finger(spots.grab.get_center(), true)
	_steps(1)
	_finger(spots.grab.get_center(), false)
	# The board must see the finger up, or a second grab could not show.
	_steps(1)
	eq(_held(), -1, "dropped by the finger")
	_key(KEY_ENTER, false)
	_steps(1)
	eq(_held(), -1, "not picked up again")


func test_the_d_pad_moves() -> void:
	await _start()
	var wants: Dictionary[JoyButton, Vector2] = {JOY_BUTTON_DPAD_LEFT: Vector2(-1, 0),
		JOY_BUTTON_DPAD_RIGHT: Vector2(1, 0), JOY_BUTTON_DPAD_UP: Vector2(0, -1), JOY_BUTTON_DPAD_DOWN: Vector2(0, 1)}
	for button: JoyButton in wants:
		_button(button, true)
		_near(scene.pad.read().move, wants[button], "button %d" % button)
		_button(button, false)
	_quiet("after the d-pad")


## The same dead zone as the touch stick: (0.55 - 0.1) / 0.9 = 0.5.
func test_the_left_stick_moves_past_its_dead_zone() -> void:
	await _start()
	_axis(JOY_AXIS_LEFT_X, 0.099)
	_near(scene.pad.read().move, Vector2.ZERO, "inside")
	_axis(JOY_AXIS_LEFT_X, 0.55)
	_near(scene.pad.read().move, Vector2(0.5, 0), "half")
	_axis(JOY_AXIS_LEFT_X, 0.0)
	_axis(JOY_AXIS_LEFT_Y, -1.0)
	_near(scene.pad.read().move, Vector2(0, -1), "up")


func test_shoulders_and_triggers_turn() -> void:
	await _start()
	for pair: Array in [[JOY_BUTTON_LEFT_SHOULDER, -1], [JOY_BUTTON_RIGHT_SHOULDER, 1]]:
		_button(pair[0], true)
		eq(scene.pad.read().turn_buttons, pair[1], "shoulder %d" % pair[0])
		_button(pair[0], false)
	for pair: Array in [[JOY_AXIS_TRIGGER_LEFT, -1], [JOY_AXIS_TRIGGER_RIGHT, 1]]:
		_axis(pair[0], 0.4)
		eq(scene.pad.read().turn_buttons, 0, "a light touch on trigger %d" % pair[0])
		_axis(pair[0], 0.8)
		eq(scene.pad.read().turn_buttons, pair[1], "trigger %d" % pair[0])
		_axis(pair[0], 0.0)
	_quiet("after all")


func test_the_right_stick_turns_with_todays_dead_zone() -> void:
	await _start()
	_button(JOY_BUTTON_A, true)
	_steps(1)
	_button(JOY_BUTTON_A, false)
	_axis(JOY_AXIS_RIGHT_X, 0.14)
	_steps(1)
	_turned(0.0, "inside 0.15")
	_axis(JOY_AXIS_RIGHT_X, 1.0)
	_steps(1)
	# 1.5 * 11.25
	_turned(16.875, "full push")


func test_keys_and_touch_together_act_once() -> void:
	await _start()
	_finger(spots.grab.get_center(), true)
	_steps(1)
	eq(_held(), 0, "picked up by the finger")
	_key(KEY_ENTER, true)
	_key(KEY_ENTER, false)
	_steps(1)
	eq(_held(), 0, "an OK while the finger is still down is the same press")
	_finger(spots.grab.get_center(), false)
	_finger(spots.turn_cw.get_center(), true)
	_button(JOY_BUTTON_RIGHT_SHOULDER, true)
	_steps(1)
	_turned(11.25, "two clockwise turns are one speed")
	_finger(spots.turn_cw.get_center(), false)
	_button(JOY_BUTTON_RIGHT_SHOULDER, false)
	_key(KEY_RIGHT, true)
	_axis(JOY_AXIS_LEFT_X, 1.0)
	_near(scene.pad.read().move, Vector2(1, 0), "two pushes are one")


## Every key, button and stick down, with an OK waiting on a held piece.
func _hold_all() -> void:
	_tap_ok()
	_key(KEY_LEFT, true)
	_key(KEY_ENTER, true)
	_button(JOY_BUTTON_DPAD_UP, true)
	_button(JOY_BUTTON_RIGHT_SHOULDER, true)
	_axis(JOY_AXIS_LEFT_X, 1.0)
	_axis(JOY_AXIS_RIGHT_X, 1.0)


func test_losing_focus_lets_every_key_and_button_go() -> void:
	for what: int in [Node.NOTIFICATION_APPLICATION_FOCUS_OUT, Node.NOTIFICATION_WM_WINDOW_FOCUS_OUT,
			Node.NOTIFICATION_APPLICATION_PAUSED]:
		await _start()
		_hold_all()
		scene.pad.notification(what)
		_quiet("after %d" % what)
		# The late lift of the OK must not drop.
		_key(KEY_ENTER, false)
		_steps(10)
		eq(_held(), 0, "kept after %d" % what)
		_turned(0.0, "no turn after %d" % what)
		unmount()


func test_an_unplugged_pad_lets_go_of_its_own_controls_only() -> void:
	await _start()
	_key(KEY_LEFT, true)
	_button(JOY_BUTTON_DPAD_UP, true)
	_button(JOY_BUTTON_RIGHT_SHOULDER, true)
	_axis(JOY_AXIS_RIGHT_X, 1.0)
	_axis(JOY_AXIS_LEFT_X, 1.0, 1)
	Input.joy_connection_changed.emit(0, false)
	var controls := scene.pad.read()
	# Left from the keys and right from pad 1 are left over.
	_near(controls.move, Vector2.ZERO, "keys and pad 1")
	eq(controls.turn_buttons, 0, "shoulder")
	eq(controls.turn_stick, 0.0, "right stick")
	_key(KEY_LEFT, false)
	_near(scene.pad.read().move, Vector2(1, 0), "pad 1 stays")


func test_an_unplugged_pad_does_not_drop_the_piece() -> void:
	await _start()
	_tap_ok()
	_button(JOY_BUTTON_A, true)
	Input.joy_connection_changed.emit(0, false)
	_steps(10)
	eq(_held(), 0, "kept")
	_turned(0.0, "not turning")


func test_leaving_the_tree_stops_listening_for_pads() -> void:
	# The screen of the test before is freed a frame later.
	await settle()
	var before := Input.joy_connection_changed.get_connections().size()
	await _start()
	eq(Input.joy_connection_changed.get_connections().size(), before + 1, "listening")
	unmount()
	await settle()
	eq(Input.joy_connection_changed.get_connections().size(), before, "closed")


## Piece 0 is picked up, turned by a long OK (10 steps, 4 of them turning), carried 8 steps of 3 units and dropped.
func test_scripted_remote_picks_up_turns_carries_and_drops() -> void:
	await _start()
	_tap_ok()
	eq(_held(), 0, "picked up")
	_key(KEY_ENTER, true)
	_steps(10)
	_key(KEY_ENTER, false)
	_key(KEY_RIGHT, true)
	_steps(8)
	_key(KEY_RIGHT, false)
	_tap_ok()
	_near(scene.game.board.lies[0].pos, Vector2(64, 60), "carried")
	_turned(45.0, "turned")
	eq(_held(), -1, "dropped")


func test_scripted_gamepad_picks_up_turns_carries_and_drops() -> void:
	await _start()
	_button(JOY_BUTTON_A, true)
	_steps(3)
	_button(JOY_BUTTON_A, false)
	eq(_held(), 0, "picked up")
	_button(JOY_BUTTON_RIGHT_SHOULDER, true)
	_steps(2)
	_button(JOY_BUTTON_RIGHT_SHOULDER, false)
	_axis(JOY_AXIS_LEFT_X, 1.0)
	_steps(8)
	_axis(JOY_AXIS_LEFT_X, 0.0)
	_button(JOY_BUTTON_A, true)
	_button(JOY_BUTTON_A, false)
	_steps(1)
	_near(scene.game.board.lies[0].pos, Vector2(64, 60), "carried")
	_turned(22.5, "turned")
	eq(_held(), -1, "dropped")
