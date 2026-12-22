## The sliders page: reached from the choice, readable for a child of 6, worked by a finger, arrow keys or a remote.
extends "res://tests/case.gd"

const Scene := preload("res://scripts/shape/shape_scene.gd")
const BigSlider := preload("res://scripts/big_slider.gd")
const FakeFile := preload("res://tests/fake_graphics_file.gd")
const Readability := preload("res://tests/readability.gd")
## The height a child's finger needs.
const FINGER_PX := 64.0
## Each screen size, then the part of it clear of the notch and the home bar.
const VIEWS: Array[Array] = [
	[Vector2i(844, 390), Rect2(47, 0, 750, 369)], [Vector2i(956, 440), Rect2(62, 0, 832, 419)],
	[Vector2i(1280, 800), Rect2(0, 60, 1280, 700)], [Vector2i(1920, 1080), Rect2(80, 0, 1760, 1050)],
	[Vector2i(844, 390), Rect2(0, 0, 844, 390)]]


func _scene(file: FakeFile, size := Vector2i(844, 390), safe: Variant = null) -> Scene:
	var scene: Scene = (load("res://scenes/shape.tscn") as PackedScene).instantiate()
	scene.tuning_file = file
	scene.safe = safe
	await mount(scene, size)
	scene.set_process(false)
	return scene


func _open(scene: Scene) -> void:
	scene.choice.tune.pressed.emit()
	await settle()


func _key(scene: Scene, code: Key) -> void:
	for down: bool in [true, false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.physical_keycode = code
		event.pressed = down
		scene.get_viewport().push_input(event)


func _pad(scene: Scene, button: JoyButton) -> void:
	for down: bool in [true, false]:
		var event := InputEventJoypadButton.new()
		event.button_index = button
		event.pressed = down
		scene.get_viewport().push_input(event)


func _finger(scene: Scene, at: Vector2, pressed: bool) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.position = at
	event.pressed = pressed
	scene.get_viewport().push_input(event)


func _drag(scene: Scene, at: Vector2) -> void:
	var event := InputEventMouseMotion.new()
	event.position = at
	event.button_mask = MOUSE_BUTTON_MASK_LEFT
	scene.get_viewport().push_input(event)


func _shown(scene: Scene) -> Array[String]:
	var out: Array[String] = []
	for slider in scene.tuning_page.sliders:
		out.append(slider.shown_text())
	return out


func test_settings_on_the_choice_opens_the_page_and_back_returns() -> void:
	var scene := await _scene(FakeFile.new())
	eq(scene.choice.tune.text, "Settings", "button word")
	check(scene.choice.tune.is_visible_in_tree(), "button shown")
	await _open(scene)
	check(scene.tuning_page.visible, "page shown")
	check(not scene.choice.visible, "choice hidden")
	scene.tuning_page.back.pressed.emit()
	check(scene.choice.visible and not scene.tuning_page.visible, "back on the choice")
	check(scene.choice.tune.has_focus(), "focus where it left")


func test_the_page_shows_the_defaults_in_plain_numbers() -> void:
	var scene := await _scene(FakeFile.new())
	await _open(scene)
	eq(_shown(scene), ["48", "100%", "25%", "15°", "120 s", "100%"] as Array[String], "values")


func test_arrow_keys_and_a_remote_change_a_value_and_save_it() -> void:
	var file := FakeFile.new()
	var scene := await _scene(file)
	await _open(scene)
	check(scene.tuning_page.sliders[0].has_focus(), "the first slider has the focus")
	_key(scene, KEY_RIGHT)
	eq(_shown(scene)[0], "52", "one step right")
	_key(scene, KEY_DOWN)
	check(not scene.tuning_page.sliders[0].has_focus(), "down leaves the slider")
	scene.tuning_page.sliders[4].grab_focus()
	_pad(scene, JOY_BUTTON_DPAD_LEFT)
	eq(_shown(scene)[4], "90 s", "one step left")
	check(file.text.contains('"clock_s":90'), "saved: " + file.text)
	check(file.text.contains('"stick_speed_per_s":52'), "saved: " + file.text)


func test_a_finger_drags_to_either_end() -> void:
	var file := FakeFile.new()
	var scene := await _scene(file)
	await _open(scene)
	var box := scene.tuning_page.sliders[3].get_global_rect()
	var low := Vector2(box.position.x + 1, box.end.y - 8)
	_finger(scene, Vector2(box.get_center().x, low.y), true)
	_drag(scene, Vector2(box.end.x - 1, low.y))
	eq(_shown(scene)[3], "45°", "dragged to the right end")
	_drag(scene, low)
	_finger(scene, low, false)
	eq(_shown(scene)[3], "5°", "dragged to the left end")
	check(file.text.contains('"fit_angle_deg":5'), "saved: " + file.text)


func test_reset_puts_all_back() -> void:
	var file := FakeFile.new('{"stick_speed_per_s": 96, "clock_s": 600, "fit_distance": 0.5}')
	var scene := await _scene(file)
	await _open(scene)
	eq(_shown(scene), ["96", "100%", "50%", "15°", "600 s", "100%"] as Array[String], "saved values shown")
	scene.tuning_page.reset.pressed.emit()
	eq(_shown(scene), ["48", "100%", "25%", "15°", "120 s", "100%"] as Array[String], "after Reset")
	check(file.text.contains('"clock_s":120'), "saved: " + file.text)


func _inside(control: Control, safe: Rect2, what: String) -> void:
	var box := control.get_global_rect()
	check(safe.grow(0.5).encloses(box), "%s %s outside %s" % [what, box, safe])
	check(box.size.y >= FINGER_PX and box.size.x >= FINGER_PX, "%s too small: %s" % [what, box.size])


func test_the_page_is_readable_and_big_at_every_size() -> void:
	for view: Array in VIEWS:
		var size: Vector2i = view[0]
		var safe: Rect2 = view[1]
		# The widest values: the longest texts.
		var scene := await _scene(FakeFile.new('{"clock_s": 600, "grab_range": 2.5}'), size, safe)
		await _open(scene)
		var parts: Array[Control] = [scene.tuning_page.back, scene.tuning_page.reset]
		parts.append_array(scene.tuning_page.sliders)
		parts.append(scene.tuning_page.floating)
		eq(parts.size(), 9, "parts")
		for i in parts.size():
			_inside(parts[i], safe, "part %d at %s" % [i, size])
			for j in i:
				check(not parts[i].get_global_rect().intersects(parts[j].get_global_rect()),
					"parts %d and %d overlap at %s" % [i, j, size])
		var result := Readability.check(scene, Vector2(size))
		eq(result.faults, [] as Array[String], "page faults at %s" % size)
		# The title, six names, six values, Back, Reset and the switch.
		eq(result.seen, 16, "page texts at %s" % size)
		unmount()


func test_the_choice_with_settings_is_readable_and_clear_of_the_notch() -> void:
	for view: Array in VIEWS:
		var size: Vector2i = view[0]
		var safe: Rect2 = view[1]
		var scene := await _scene(FakeFile.new(), size, safe)
		await settle()
		var tune := scene.choice.tune
		_inside(tune, safe, "Settings at %s" % size)
		check(not tune.get_global_rect().intersects(scene.choice.back.get_global_rect()), "on Back %s" % size)
		for button in scene.choice.buttons:
			check(not tune.get_global_rect().intersects(button.get_global_rect()), "on a picture %s" % size)
		var result := Readability.check(scene, Vector2(size))
		eq(result.faults, [] as Array[String], "choice faults at %s" % size)
		# The title, three level words, Back and Settings.
		eq(result.seen, 6, "choice texts at %s" % size)
		unmount()


## Left and right move a slider, so up and down alone must reach everything, in both columns.
func test_down_and_up_reach_every_slider_reset_and_back() -> void:
	var scene := await _scene(FakeFile.new())
	await _open(scene)
	var page := scene.tuning_page
	var order: Array[Control] = [page.back]
	order.append_array(page.sliders)
	order.append(page.floating)
	order.append(page.reset)
	for i in range(2, order.size()):
		_key(scene, KEY_DOWN)
		check(order[i].has_focus(), "down to part %d" % i)
	for i in range(order.size() - 2, -1, -1):
		_key(scene, KEY_UP)
		check(order[i].has_focus(), "up to part %d" % i)


## Ten minutes is the longest clock text.
func test_the_longest_clock_is_readable_in_play() -> void:
	for view: Array in VIEWS:
		var size: Vector2i = view[0]
		var scene := await _scene(FakeFile.new('{"clock_s": 600}'), size, view[1])
		scene.pick("house")
		for i in 48:
			scene._process(0.0625)
		await settle()
		eq(scene.clock.label.text, "10:00", "clock")
		var result := Readability.check(scene, Vector2(size))
		eq(result.faults, [] as Array[String], "play faults at %s" % size)
		unmount()


func test_right_from_back_reaches_settings() -> void:
	var scene := await _scene(FakeFile.new())
	scene.choice.back.grab_focus()
	_key(scene, KEY_RIGHT)
	check(scene.choice.tune.has_focus(), "right from Back")
	_key(scene, KEY_LEFT)
	check(scene.choice.back.has_focus(), "left again")
