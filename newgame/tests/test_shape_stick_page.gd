## Stick size and Floating stick on the Settings page and in the saved file.
extends "res://tests/case.gd"

const Scene := preload("res://scripts/shape/shape_scene.gd")
const Tuning := preload("res://scripts/shape/shape_tuning.gd")
const FakeFile := preload("res://tests/fake_graphics_file.gd")
const Readability := preload("res://tests/readability.gd")


func _scene(file: FakeFile, size := Vector2i(844, 390), safe: Variant = null) -> Scene:
	var scene: Scene = (load("res://scenes/shape.tscn") as PackedScene).instantiate()
	scene.tuning_file = file
	scene.safe = safe
	await mount(scene, size)
	scene.set_process(false)
	scene.choice.tune.pressed.emit()
	await settle()
	return scene


func test_a_file_with_no_size_gives_200_percent_and_on() -> void:
	var fresh := Tuning.from_text("")
	eq([fresh.stick_size, fresh.floating_stick], [2.0, true], "no file")
	var old := Tuning.from_text('{"clock_s": 300}')
	eq([old.stick_size, old.floating_stick, old.clock_s], [2.0, true, 300.0], "old file")
	var wrong := Tuning.from_text('{"stick_size": "big", "floating_stick": "no"}')
	eq([wrong.stick_size, wrong.floating_stick], [2.0, true], "wrong kinds")


func test_a_saved_100_percent_stays() -> void:
	eq(Tuning.from_text('{"stick_size": 1}').stick_size, 1.0, "saved")


func test_both_are_saved_and_come_back() -> void:
	var one := Tuning.new()
	one.stick_size = 1.7
	one.floating_stick = false
	var back := Tuning.from_text(one.to_text())
	check(absf(back.stick_size - 1.7) < 0.001, "size %s" % back.stick_size)
	eq(back.floating_stick, false, "floating")


func test_the_size_is_held_to_its_ends_and_steps() -> void:
	for pair: Array in [['{"stick_size": 0.5}', 1.0], ['{"stick_size": 9}', 2.5], ['{"stick_size": 1.34}', 1.3]]:
		var text: String = pair[0]
		var want: float = pair[1]
		var got := Tuning.from_text(text).stick_size
		check(absf(got - want) < 0.001, "%s gives %s" % [text, got])


func test_the_switch_turns_saves_and_reset_brings_both_back() -> void:
	var file := FakeFile.new()
	var scene := await _scene(file)
	var page := scene.tuning_page
	eq(page.floating.text, "Floating stick: On", "start")
	eq(page.sliders[5].shown_text(), "200%", "size")
	page.floating.pressed.emit()
	eq(page.floating.text, "Floating stick: Off", "pressed")
	check(file.text.contains('"floating_stick":false'), "saved: " + file.text)
	page.sliders[5].value = 150
	check(file.text.contains('"stick_size":1.5'), "saved: " + file.text)
	page.reset.pressed.emit()
	eq(page.floating.text, "Floating stick: On", "after Reset")
	eq(page.sliders[5].shown_text(), "200%", "after Reset")
	check(file.text.contains('"floating_stick":true'), "saved: " + file.text)


func test_a_saved_off_is_shown_and_a_press_turns_it_on() -> void:
	var scene := await _scene(FakeFile.new('{"floating_stick": false}'))
	eq(scene.tuning_page.floating.text, "Floating stick: Off", "saved")
	scene.tuning_page.floating.pressed.emit()
	eq(scene.tuning_page.floating.text, "Floating stick: On", "pressed")


## The longest texts at every size of the page's tests: the switch is whole, a finger's size, clear of the others and
## its text is not smaller than a slider's.
func test_the_switch_is_big_readable_and_clear_at_every_size() -> void:
	for view: Array in [[Vector2i(844, 390), Rect2(47, 0, 750, 369)], [Vector2i(956, 440), Rect2(62, 0, 832, 419)],
			[Vector2i(1280, 800), Rect2(0, 60, 1280, 700)], [Vector2i(1920, 1080), Rect2(80, 0, 1760, 1050)],
			[Vector2i(667, 375), Rect2(0, 0, 667, 375)]]:
		var size: Vector2i = view[0]
		var safe: Rect2 = view[1]
		var scene := await _scene(FakeFile.new('{"floating_stick": false, "clock_s": 600}'), size, safe)
		var page := scene.tuning_page
		var box := page.floating.get_global_rect()
		check(safe.grow(0.5).encloses(box), "switch %s outside %s" % [box, safe])
		check(minf(box.size.x, box.size.y) >= 48.0, "switch size %s" % box.size)
		var others: Array[Control] = [page.back, page.reset]
		others.append_array(page.sliders)
		for other in others:
			check(not box.intersects(other.get_global_rect()), "switch on %s at %s" % [other.name, size])
		var font := page.floating.get_theme_font_size("font_size")
		check(font >= page.sliders[0].word_label.get_theme_font_size("font_size"), "font %s at %s" % [font, size])
		eq(Readability.check(scene, Vector2(size)).faults, [] as Array[String], "faults at %s" % size)
		unmount()


func test_keys_reach_the_switch_between_the_sliders_and_reset() -> void:
	var scene := await _scene(FakeFile.new())
	var page := scene.tuning_page
	page.sliders[5].grab_focus()
	for step: Array in [[KEY_DOWN, page.floating], [KEY_DOWN, page.reset], [KEY_UP, page.floating],
			[KEY_UP, page.sliders[5]]]:
		var code: Key = step[0]
		for down: bool in [true, false]:
			var event := InputEventKey.new()
			event.keycode = code
			event.physical_keycode = code
			event.pressed = down
			scene.get_viewport().push_input(event)
		check(step[1] == scene.get_viewport().gui_get_focus_owner(), "focus after %s" % code)


func test_a_gamepad_turns_the_switch() -> void:
	var scene := await _scene(FakeFile.new())
	scene.tuning_page.floating.grab_focus()
	for down: bool in [true, false]:
		var event := InputEventJoypadButton.new()
		event.button_index = JOY_BUTTON_A
		event.pressed = down
		scene.get_viewport().push_input(event)
	eq(scene.tuning_page.floating.text, "Floating stick: Off", "OK on the pad")
