extends "res://tests/case.gd"
## The way out of a running Shape Race puzzle: its own Back, for a phone with no system Back.

const Readability := preload("res://tests/readability.gd")
const Scene := preload("res://scripts/shape/shape_scene.gd")
const Flow := preload("res://scripts/shape/shape_flow.gd")
const Lie := preload("res://scripts/shape/shape_lie.gd")
const FakeFile := preload("res://tests/fake_graphics_file.gd")

const PHONE := Vector2i(844, 390)
const SCREENS: Array[Vector2i] = [Vector2i(640, 356), Vector2i(844, 390), Vector2i(956, 440), Vector2i(1280, 800),
	Vector2i(1920, 1080)]
## A notch at each side and a home bar below.
const NOTCH_PX := 47.0
const BAR_PX := 21.0
## The least a child's finger hits.
const FINGER_PX := 48.0
## One step of the scene, exact in binary: 48 of them are the 3 s count.
const STEP_S := 0.0625
const COUNT_STEPS := 48


func _scene(size := PHONE, safe: Variant = null, phone := true) -> Scene:
	var scene: Scene = (load("res://scenes/shape.tscn") as PackedScene).instantiate()
	scene.safe = safe
	scene.phone = phone
	scene.tuning_file = FakeFile.new()
	await mount(scene, size)
	scene.set_process(false)
	return scene


## A new puzzle, run this many steps: 0 is in the count, COUNT_STEPS and more is in play.
func _run(scene: Scene, steps: int) -> void:
	scene.pick("house")
	for i in steps:
		scene._process(STEP_S)
	await settle()


func _take_a_piece(scene: Scene) -> void:
	scene.game.board.lies[0].state = Lie.State.HELD
	scene.game.board.held = 0
	scene.show_state()


func _mouse(scene: Scene, at: Vector2, down: bool, device := 0) -> void:
	var click := InputEventMouseButton.new()
	click.device = device
	click.button_index = MOUSE_BUTTON_LEFT
	click.position = at
	click.pressed = down
	scene.get_viewport().push_input(click)


## A finger as the engine reports it: the touch, and for the first finger the mouse event made from it.
func _finger(scene: Scene, index: int, at: Vector2, down: bool) -> void:
	var touch := InputEventScreenTouch.new()
	touch.index = index
	touch.position = at
	touch.pressed = down
	scene.get_viewport().push_input(touch)
	if index == 0:
		_mouse(scene, at, down, InputEvent.DEVICE_ID_EMULATION)


func _drag(scene: Scene, index: int, at: Vector2) -> void:
	var drag := InputEventScreenDrag.new()
	drag.index = index
	drag.position = at
	scene.get_viewport().push_input(drag)


func _key(scene: Scene, code: Key) -> void:
	for down: bool in [true, false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.physical_keycode = code
		event.pressed = down
		scene.get_viewport().push_input(event)


func _center_of_back(scene: Scene) -> Vector2:
	return scene.back.get_global_rect().get_center()


func _click_back(scene: Scene) -> void:
	_mouse(scene, _center_of_back(scene), true)
	_mouse(scene, _center_of_back(scene), false)
	await settle()


func _on_the_choice(scene: Scene, what: String) -> void:
	eq(scene.flow.screen, Flow.Screen.CHOOSE, what + ": the choice")
	check(scene.choice.visible and not scene.back.visible, what + ": the choice, with no second Back")
	check(not scene.pad.visible and not scene.clock.visible and not scene.count.visible
		and not scene.view.visible and not scene.marks.visible, what + ": nothing of the round shows")


func test_back_shows_in_the_count_and_the_play_only() -> void:
	var scene := await _scene()
	check(not scene.back.visible, "not on the choice")
	scene.choice.tune.pressed.emit()
	check(not scene.back.visible, "not in Settings")
	await _run(scene, 0)
	check(scene.back.is_visible_in_tree(), "in the count")
	eq(scene.back.text, "Back", "word")
	eq(scene.back.focus_mode, Control.FOCUS_NONE, "no focus")
	await _run(scene, COUNT_STEPS)
	check(scene.back.is_visible_in_tree(), "in the play")
	scene.game.time_left_s = 0.01
	scene._process(STEP_S)
	eq(scene.flow.screen, Flow.Screen.END, "the time is up")
	check(not scene.back.visible, "not on the end card, which has its own")


func test_a_click_on_back_leaves_the_count_and_the_play_and_the_clock_stops() -> void:
	var scene := await _scene()
	for steps: int in [0, COUNT_STEPS + 16]:
		await _run(scene, steps)
		var left := scene.game.time_left_s
		await _click_back(scene)
		_on_the_choice(scene, "after %d steps" % steps)
		scene._process(1.0)
		eq(scene.game.time_left_s, left, "the clock stands")
		eq(scene.flow.screen, Flow.Screen.CHOOSE, "no count goes on")


func test_a_finger_on_back_does_not_move_the_stick_or_grab() -> void:
	var scene := await _scene()
	await _run(scene, COUNT_STEPS)
	var at := _center_of_back(scene)
	_finger(scene, 0, at, true)
	_drag(scene, 0, at + Vector2(30, 30))
	check(not scene.pad.touch.stick_held(), "no stick under Back")
	var controls := scene.pad.read()
	eq(controls.move, Vector2.ZERO, "no push")
	eq(controls.grab, false, "no grab")
	_finger(scene, 0, at + Vector2(30, 30), false)
	_mouse(scene, at, true)
	check(not scene.pad.touch.stick_held(), "no stick under the mouse on Back")
	_mouse(scene, at, false)


## The first finger pushes the stick with a piece in hand; a second one taps Back.
func test_a_second_finger_on_back_leaves_and_the_next_puzzle_starts_clean() -> void:
	var scene := await _scene()
	await _run(scene, COUNT_STEPS + 16)
	_take_a_piece(scene)
	var thumb := Vector2(PHONE.x * 0.05, PHONE.y * 0.7)
	_finger(scene, 0, thumb, true)
	_drag(scene, 0, thumb + Vector2(60, 0))
	check(scene.pad.touch.stick_value.x > 0.5, "the stick is pushed: %s" % scene.pad.touch.stick_value)
	var old := scene.game
	_finger(scene, 1, _center_of_back(scene), true)
	_finger(scene, 1, _center_of_back(scene), false)
	await settle()
	_on_the_choice(scene, "a second finger")
	check(not scene.pad.touch.stick_held(), "the stick is let go")
	_finger(scene, 0, thumb, false)
	await _run(scene, 0)
	check(scene.game != old, "a new round")
	eq(scene.count.label.text, "3", "counting from the start")
	eq(scene.game.board.held, -1, "empty hands")
	eq(scene.pad.grab.label.text, "Grab", "Grab, not Drop")
	check(not scene.pad.turn_cw.visible, "no Turn buttons")
	eq(scene.game.time_left_s, scene.game.limit_s, "a full clock")
	for i in COUNT_STEPS:
		scene._process(STEP_S)
	eq(scene.pad.read().move, Vector2.ZERO, "nothing pushes")


func test_ok_does_not_press_back() -> void:
	var scene := await _scene()
	await _run(scene, COUNT_STEPS)
	for code: Key in [KEY_UP, KEY_TAB, KEY_ENTER, KEY_SPACE]:
		_key(scene, code)
	await settle()
	check(scene.get_viewport().gui_get_focus_owner() == null, "nothing takes the focus")
	eq(scene.flow.screen, Flow.Screen.PLAY, "still playing")


func _check_place(scene: Scene, safe: Rect2, what: String) -> void:
	var box := scene.back.get_global_rect()
	check(scene.back.is_visible_in_tree(), what + " not shown")
	check(box.size.x >= FINGER_PX and box.size.y >= FINGER_PX, "%s too small %s" % [what, box])
	check(safe.grow(0.5).encloses(box), "%s %s outside the safe area" % [what, box])
	var layout: RefCounted = scene.fit.layout
	for part: String in ["board", "tray", "clock", "grab", "turn_ccw", "turn_cw"]:
		var other: Rect2 = layout.get(part)
		check(other.has_area() and not box.intersects(other), "%s %s meets %s %s" % [what, box, part, other])
	# The stick as drawn at rest; where a finger may put it down takes in Back, which keeps its own presses.
	var ring := Rect2(scene.pad.idle_at, Vector2.ZERO).grow(scene.pad.touch.stick_radius_px)
	check(not box.intersects(ring), "%s %s meets the stick %s" % [what, box, ring])


func _check_size(size: Vector2i, safe: Rect2, phone: bool) -> void:
	var what := "%s safe %s phone %s" % [size, safe, phone]
	var scene := await _scene(size, safe, phone)
	await _run(scene, 0)
	_check_place(scene, safe, "count " + what)
	var report := Readability.check(scene, Vector2(size))
	eq(report.faults, [] as Array[String], "count faults " + what)
	# The number and Back.
	eq(report.seen, 2, "count texts " + what)
	await _run(scene, COUNT_STEPS)
	_take_a_piece(scene)
	await settle()
	_check_place(scene, safe, "play " + what)
	report = Readability.check(scene, Vector2(size))
	eq(report.faults, [] as Array[String], "play faults " + what)
	# The clock, Drop and Back.
	eq(report.seen, 3, "play texts " + what)
	unmount()


func test_back_is_readable_big_and_clear_of_everything_on_a_phone_and_a_tablet() -> void:
	for size in SCREENS:
		for safe: Rect2 in [Rect2(Vector2.ZERO, size),
				Rect2(NOTCH_PX, 0, size.x - 2.0 * NOTCH_PX, size.y - BAR_PX)]:
			for phone: bool in [true, false]:
				await _check_size(size, safe, phone)
