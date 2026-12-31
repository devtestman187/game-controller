## The start page as the whole trial's front: its frame rate choice holds everywhere, it has a row for the speed test
## with the race rules, and its rows and toggles are reached in order by arrow keys.
extends "res://tests/case.gd"

const Graphics := preload("res://scripts/graphics.gd")
const FakeFile := preload("res://tests/fake_graphics_file.gd")
const Start := preload("res://scripts/start.gd")
const SpeedResults := preload("res://scripts/speed_results.gd")
const FakeResults := preload("res://tests/fake_results_file.gd")


func _start(file := FakeFile.new()) -> Start:
	var page: Start = (load("res://scenes/start.tscn") as PackedScene).instantiate()
	page.args = PackedStringArray()
	page.graphics = Graphics.new(file, func() -> float: return 120.0)
	page.results = SpeedResults.new(FakeResults.new())
	await mount(page, Vector2i(844, 390))
	return page


func _key(page: Control, code: Key) -> void:
	for down: bool in [true, false]:
		var e := InputEventKey.new()
		e.keycode = code
		e.physical_keycode = code
		e.pressed = down
		page.get_viewport().push_input(e)
	await settle()


func _focused(page: Control) -> String:
	var owner := page.get_viewport().gui_get_focus_owner()
	return str(owner.name) if owner != null else "(none)"


func test_the_start_page_applies_the_saved_rate_and_puts_it_back() -> void:
	var old_cap := Engine.max_fps
	Engine.max_fps = 144
	var page := await _start(FakeFile.new('{"high_fps": true}'))
	eq(Engine.max_fps, 0, "saved on: no limit, vsync paces it")
	page.get_parent().remove_child(page)
	eq(Engine.max_fps, 144, "put back")
	page.free()
	Engine.max_fps = old_cap


func test_the_toggle_changes_the_rate_at_once_and_scenes_inherit_it() -> void:
	var page := await _start()
	eq(Engine.max_fps, 60, "off at first")
	page.motion.pressed.emit()
	eq(Engine.max_fps, 0, "on at once: no limit")
	for scene_name: String in ["join", "speed"]:
		check(page.open(scene_name), "opens " + scene_name)
		await settle()
		eq(Engine.max_fps, 0, "in " + scene_name)
		page.close()
		await settle()
		eq(Engine.max_fps, 0, "back from " + scene_name)


func test_the_race_rules_row_runs_the_speed_test_with_the_rules() -> void:
	var page := await _start()
	var row := page.find_child("Pick_rally", false, false) as Button
	if row == null:
		check(false, "no race rules row")
		return
	eq(row.text, "Speed test: race rules", "words")
	row.pressed.emit()
	await settle()
	check(page.current != null and page.current.get("rules") != null, "the rules run")
	page.close()
	eq(page.flags.rules, "", "the page's own flags are unchanged")
	page.open("speed")
	await settle()
	check(page.current != null and page.current.get("rules") == null, "the plain speed test has no rules")


func test_arrows_walk_the_grid_in_order() -> void:
	# Two columns: speed, race rules / join, Shape Race / Rally / extra smooth.
	var page := await _start()
	eq(_focused(page), "Pick_speed", "first")
	for step: Array in [[KEY_RIGHT, "Pick_rally"], [KEY_DOWN, "Pick_shape"], [KEY_LEFT, "Pick_join"],
			[KEY_DOWN, "Pick_race"], [KEY_DOWN, "Motion"], [KEY_DOWN, "Motion"], [KEY_UP, "Pick_race"],
			[KEY_UP, "Pick_join"], [KEY_UP, "Pick_speed"],
			[KEY_UP, "BackToTitle"], [KEY_UP, "BackToTitle"], [KEY_DOWN, "Pick_speed"], [KEY_LEFT, "Pick_speed"]]:
		await _key(page, step[0])
		eq(_focused(page), step[1], "after " + OS.get_keycode_string(step[0]))


func test_tab_visits_every_target_once() -> void:
	var page := await _start()
	var seen: Array[String] = [_focused(page)]
	for i in 6:
		await _key(page, KEY_TAB)
		seen.append(_focused(page))
	eq(seen, ["Pick_speed", "Pick_rally", "Pick_join", "Pick_shape", "Pick_race", "Motion",
		"BackToTitle"] as Array[String], "order")
