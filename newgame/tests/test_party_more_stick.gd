## More worked with a gamepad's stick, sent through Input the way a real pad's is, since the engine's own move of the
## focus asks Input what was just pressed. One push moves one choice, also when the stick dithers where a push begins.
extends "res://tests/case.gd"

const More := preload("res://scripts/party/screens/more_page.gd")
const FakeRaceFile := preload("res://tests/fake_race_file.gd")

const SCREEN := Vector2i(1280, 800)

var _size_before := Vector2i.ZERO


func unmount() -> void:
	# Input is the whole process's: a stick left pushed stays pushed for every test file after this one.
	var rest := InputEventJoypadMotion.new()
	rest.axis = JOY_AXIS_LEFT_X
	Input.parse_input_event(rest)
	Input.flush_buffered_events()
	super()
	if _size_before != Vector2i.ZERO:
		tree.root.size = _size_before
		_size_before = Vector2i.ZERO


# In the window itself, with 3 laps saved: the focus starts on laps_0, and the row is laps_0 to laps_3.
func _open() -> void:
	_size_before = tree.root.size
	tree.root.size = SCREEN
	var more := More.new()
	# The stick is tried on the race's row alone, which then has the focus.
	more.phone_rows = false
	more.race_file = FakeRaceFile.new('{"laps": 3}')
	tree.root.add_child(more)
	_mounted.append(more)
	await settle()
	more.lay_out(Rect2(Vector2.ZERO, SCREEN))
	more.show_page()
	await settle()


func _send(event: InputEvent) -> void:
	Input.parse_input_event(event)
	Input.flush_buffered_events()
	await tree.process_frame


func _stick(value: float, device := 0) -> void:
	var event := InputEventJoypadMotion.new()
	event.device = device
	event.axis = JOY_AXIS_LEFT_X
	event.axis_value = value
	await _send(event)


# The focused button after each of these stick values.
func _seen(values: Array[float]) -> Array[String]:
	var out: Array[String] = []
	for value in values:
		await _stick(value)
		out.append(str(tree.root.gui_get_focus_owner().name))
	return out


func test_one_push_moves_one_choice_and_the_next_push_moves_again() -> void:
	await _open()
	eq(await _seen([0.6, 0.8, 1.0, 0.9, 0.0, 1.0, 0.0]),
		["laps_1", "laps_1", "laps_1", "laps_1", "laps_1", "laps_2", "laps_2"] as Array[String], "two pushes")


# 0.5 is where a push begins; 0.45 and 0.35 are under it but not at rest, 0.2 is at rest.
func test_a_stick_dithering_where_a_push_begins_moves_one_choice() -> void:
	await _open()
	eq(await _seen([0.55, 0.45, 0.55, 0.35, 0.55, 0.2, 0.55]),
		["laps_1", "laps_1", "laps_1", "laps_1", "laps_1", "laps_1", "laps_2"] as Array[String], "right")
	eq(await _seen([0.0, -0.55, -0.45, -0.55]),
		["laps_2", "laps_1", "laps_1", "laps_1"] as Array[String], "left")


func test_a_stick_thrown_the_other_way_moves_at_once() -> void:
	await _open()
	eq(await _seen([1.0, -1.0, 1.0]), ["laps_1", "laps_0", "laps_1"] as Array[String], "right, left, right")


func _push_down() -> String:
	var event := InputEventJoypadMotion.new()
	event.axis = JOY_AXIS_LEFT_Y
	event.axis_value = 1.0
	await _send(event)
	event = InputEventJoypadMotion.new()
	event.axis = JOY_AXIS_LEFT_Y
	await _send(event)
	return str(tree.root.gui_get_focus_owner().name)


# The page's four rows under one another, then "Defaults".
func test_pushing_the_stick_down_reaches_every_row() -> void:
	await _open()
	var seen: Array[String] = []
	for i in 4:
		seen.append(await _push_down())
	eq(seen, ["help_0", "car_speed_minus", "bump_strength_minus", "Normal"] as Array[String], "down the page")


func test_each_dpad_press_moves_one_choice() -> void:
	await _open()
	var seen: Array[String] = []
	for i in 2:
		for down: bool in [true, false]:
			var event := InputEventJoypadButton.new()
			event.button_index = JOY_BUTTON_DPAD_RIGHT
			event.pressed = down
			await _send(event)
		seen.append(str(tree.root.gui_get_focus_owner().name))
	eq(seen, ["laps_1", "laps_2"] as Array[String], "two presses")
