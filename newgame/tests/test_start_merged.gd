## The start page with every row and both toggles shown: it fits each screen, arrows and remote reach all of it,
## and Shape Race opens from it and Back returns.
extends "res://tests/case.gd"

const Graphics := preload("res://scripts/graphics.gd")
const FakeFile := preload("res://tests/fake_graphics_file.gd")
const FakeGpu := preload("res://tests/fake_gpu.gd")
const Readability := preload("res://tests/readability.gd")
const Start := preload("res://scripts/start.gd")
const PAGE_SIZES: Array[Vector2i] = [Vector2i(844, 390), Vector2i(956, 440), Vector2i(1280, 800), Vector2i(1920, 1080)]
const TARGETS: Array[String] = ["Pick_speed", "Pick_rally", "Pick_join", "Pick_shape", "Pick_race", "Motion",
	"Upscale"]


func _start(size := Vector2i(844, 390)) -> Start:
	var page: Start = (load("res://scenes/start.tscn") as PackedScene).instantiate()
	page.args = PackedStringArray()
	var screen := func() -> float: return 120.0
	page.graphics = Graphics.new(FakeFile.new(), screen, Graphics.Kind.COMPUTER, FakeGpu.new())
	await mount(page, size)
	return page


func _key(page: Control, code: Key) -> void:
	for down: bool in [true, false]:
		var e := InputEventKey.new()
		e.keycode = code
		e.physical_keycode = code
		e.pressed = down
		page.get_viewport().push_input(e)
	await settle()


func _pad(page: Control, button: JoyButton) -> void:
	for down: bool in [true, false]:
		var e := InputEventJoypadButton.new()
		e.button_index = button
		e.pressed = down
		page.get_viewport().push_input(e)
	await settle()


func _focused(page: Control) -> String:
	var held := page.get_viewport().gui_get_focus_owner()
	return str(held.name) if held != null else "(none)"


func test_every_row_and_both_toggles_fit_each_screen() -> void:
	for size in PAGE_SIZES:
		var page := await _start(size)
		var r: Dictionary = Readability.check(page, Vector2(size))
		eq(r.faults, [] as Array[String], "faults at %s" % size)
		var shown: Array[Control] = []
		for target in TARGETS:
			var node := page.find_child(target, false, false) as Button
			if node == null or not node.visible:
				check(false, "%s not shown at %s" % [target, size])
				continue
			check(node.size.y >= 48.0, "%s %.1f px high at %s" % [target, node.size.y, size])
			shown.append(node)
		for extra: String in ["Title", "Hint"]:
			shown.append(page.find_child(extra, false, false) as Control)
		var screen := Rect2(Vector2.ZERO, Vector2(size))
		for i in shown.size():
			check(screen.encloses(shown[i].get_global_rect()), "%s cut off at %s" % [shown[i].name, size])
			for j in range(i + 1, shown.size()):
				check(not shown[i].get_global_rect().intersects(shown[j].get_global_rect()),
					"%s runs into %s at %s" % [shown[i].name, shown[j].name, size])
		unmount()


func test_arrow_keys_reach_every_target() -> void:
	# Two columns: speed, race rules / join, Shape Race / Rally / smoother motion, super resolution.
	var page := await _start()
	eq(_focused(page), "Pick_speed", "first")
	for step: Array in [[KEY_RIGHT, "Pick_rally"], [KEY_DOWN, "Pick_shape"], [KEY_LEFT, "Pick_join"],
			[KEY_DOWN, "Pick_race"], [KEY_DOWN, "Motion"], [KEY_RIGHT, "Upscale"], [KEY_UP, "Pick_race"],
			[KEY_UP, "Pick_join"]]:
		await _key(page, step[0])
		eq(_focused(page), step[1], "after " + OS.get_keycode_string(step[0]))


func test_the_remote_reaches_every_target() -> void:
	var page := await _start()
	for step: Array in [[JOY_BUTTON_DPAD_RIGHT, "Pick_rally"], [JOY_BUTTON_DPAD_DOWN, "Pick_shape"],
			[JOY_BUTTON_DPAD_LEFT, "Pick_join"], [JOY_BUTTON_DPAD_DOWN, "Pick_race"],
			[JOY_BUTTON_DPAD_DOWN, "Motion"], [JOY_BUTTON_DPAD_RIGHT, "Upscale"], [JOY_BUTTON_DPAD_UP, "Pick_race"],
			[JOY_BUTTON_DPAD_UP, "Pick_join"]]:
		await _pad(page, step[0])
		eq(_focused(page), step[1], "after pad button %d" % step[0])


func test_shape_race_opens_and_back_returns_to_the_page() -> void:
	var page := await _start()
	await _key(page, KEY_DOWN)
	await _key(page, KEY_RIGHT)
	await _pad(page, JOY_BUTTON_A)
	check(page.current != null and page.current.name == "Shape", "Shape Race is open")
	await _key(page, KEY_ESCAPE)
	eq(page.current, null, "closed")
	check((page.find_child("Title", false, false) as Control).visible, "the page shows again")
	eq(_focused(page), "Pick_speed", "focus on the page")
