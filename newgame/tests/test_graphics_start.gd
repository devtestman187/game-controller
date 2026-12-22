## The frame rate toggle on the start page: shown only on a fast screen, worked by touch, keys and remote, readable.
extends "res://tests/case.gd"

const Graphics := preload("res://scripts/graphics.gd")
const FakeFile := preload("res://tests/fake_graphics_file.gd")
const Readability := preload("res://tests/readability.gd")
const Start := preload("res://scripts/start.gd")
const PAGE_SIZES: Array[Vector2i] = [Vector2i(844, 390), Vector2i(956, 440), Vector2i(1280, 800), Vector2i(1920, 1080)]

## The settings file of the last page started.
var _file: FakeFile


func _start(hz: float, size := Vector2i(1280, 800), extra_row := false) -> Start:
	var page: Start = (load("res://scenes/start.tscn") as PackedScene).instantiate()
	page.args = PackedStringArray()
	_file = FakeFile.new()
	page.graphics = Graphics.new(_file, func() -> float: return hz)
	if extra_row:
		page.scenes.append({"name": "extra", "title": "One more scene", "path": "res://scenes/speed.tscn"})
	await mount(page, size)
	return page


func _push(page: Control, event: InputEvent) -> void:
	page.get_viewport().push_input(event)


func _key(page: Control, code: Key) -> void:
	for down: bool in [true, false]:
		var e := InputEventKey.new()
		e.keycode = code
		e.physical_keycode = code
		e.pressed = down
		_push(page, e)
	await settle()


## The text on the toggle, "" when there is none or it is hidden.
func _shown(page: Start) -> String:
	return page.motion.text if page.motion != null and page.motion.visible else ""


func test_hidden_on_a_60_screen() -> void:
	for hz: float in [-1.0, 60.0, 65.0]:
		var page := await _start(hz)
		check(page.motion != null and not page.motion.visible, "a toggle that is hidden at %s" % hz)
		unmount()


func test_shown_off_at_first_on_a_fast_screen() -> void:
	var page := await _start(120.0)
	eq(_shown(page), "Smoother motion: Off", "text")


func test_it_stays_hidden_or_shown_after_a_scene() -> void:
	for pair: Array in [[60.0, ""], [120.0, "Smoother motion: Off"]]:
		var page := await _start(pair[0])
		page.open("speed")
		eq(_shown(page), "", "not over the scene")
		page.close()
		eq(_shown(page), pair[1], "back on the page at %s" % pair[0])
		unmount()


func test_touch_switches_and_saves() -> void:
	var page := await _start(120.0)
	if page.motion == null:
		check(false, "no toggle")
		return
	for want: String in ["Smoother motion: On", "Smoother motion: Off"]:
		# A touch reaches a button as the mouse press the engine makes from it.
		for down: bool in [true, false]:
			var e := InputEventMouseButton.new()
			e.button_index = MOUSE_BUTTON_LEFT
			e.position = page.motion.get_global_rect().get_center()
			e.global_position = e.position
			e.pressed = down
			_push(page, e)
		await settle()
		eq(_shown(page), want, "after a tap")
		eq(Graphics.new(_file).high_fps(), want.ends_with("On"), "saved")


func test_keys_and_remote_reach_and_switch_it() -> void:
	var page := await _start(120.0)
	await _key(page, KEY_DOWN)
	await _key(page, KEY_DOWN)
	await _key(page, KEY_DOWN)
	check(page.motion != null and page.motion.has_focus(), "three downs reach the toggle")
	await _key(page, KEY_ENTER)
	eq(_shown(page), "Smoother motion: On", "Enter")
	for down: bool in [true, false]:
		var e := InputEventJoypadButton.new()
		e.button_index = JOY_BUTTON_A
		e.pressed = down
		_push(page, e)
	await settle()
	eq(_shown(page), "Smoother motion: Off", "remote OK")
	eq(page.current, null, "no scene opened")


func test_the_page_is_readable_and_fits_with_an_extra_row() -> void:
	for extra: bool in [false, true]:
		for size: Vector2i in PAGE_SIZES:
			var page := await _start(120.0, size, extra)
			var what := "%s extra=%s" % [size, extra]
			var r: Dictionary = Readability.check(page, Vector2(size))
			eq(r.faults, [] as Array[String], "faults at " + what)
			eq(page.buttons.size(), 6 if extra else 5, "scene rows at " + what)
			var targets: Array[Control] = []
			targets.append_array(page.buttons)
			if _shown(page) == "":
				check(false, "no toggle at " + what)
				unmount()
				continue
			targets.append(page.motion)
			for target: Control in targets:
				check(target.size.y >= 48.0, "%s %.1f px high at %s" % [target.name, target.size.y, what])
			var all: Array[Control] = targets.duplicate()
			all.append(page.find_child("Hint", false, false) as Control)
			all.append(page.find_child("Title", false, false) as Control)
			for i in all.size():
				for j in range(i + 1, all.size()):
					check(not all[i].get_global_rect().intersects(all[j].get_global_rect()),
						"%s runs into %s at %s" % [all[i].name, all[j].name, what])
			unmount()
