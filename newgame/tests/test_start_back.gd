## The way back on screen: the "Test scenes" page has a "Back" of its own, for a finger and a remote, and every page
## opened from it has one too.
extends "res://tests/case.gd"

const Start := preload("res://scripts/start.gd")
const SpeedResults := preload("res://scripts/speed_results.gd")
const SpeedResult := preload("res://scripts/speed_result.gd")
const FakeResults := preload("res://tests/fake_results_file.gd")

const PHONE := Vector2i(844, 390)
## The screens and their safe areas: the two iPhones with their insets, then tablet, TV and the large tablet.
const SCREENS: Array = [
	[Vector2i(844, 390), Rect2(47, 0, 750, 369)],
	[Vector2i(956, 440), Rect2(62, 0, 832, 419)],
	[Vector2i(1280, 800), Rect2(0, 0, 1280, 800)],
	[Vector2i(1920, 1080), Rect2(0, 0, 1920, 1080)],
	[Vector2i(2560, 1600), Rect2(0, 0, 2560, 1600)],
]
## The least a finger's Back may be high.
const BACK_HIGH_PX := 56.0


func _start(size: Vector2i = PHONE, safe: Rect2 = SCREENS[0][1], args: Array = []) -> Start:
	var page: Start = (load("res://scenes/start.tscn") as PackedScene).instantiate()
	page.args = PackedStringArray(args)
	page.set("safe", safe)
	var kept := SpeedResults.new(FakeResults.new())
	var run := SpeedResult.new()
	run.title = "Speed test"
	run.at = "2026-12-31 10:00"
	run.rows = ["avg 16 ms"] as Array[String]
	kept.add(run)
	page.results = kept
	await mount(page, size)
	return page


func _back(page: Start) -> Button:
	return page.find_child("BackToTitle", true, false) as Button


func test_the_test_page_has_a_back_at_the_top_left_inside_the_safe_area() -> void:
	for screen: Array in SCREENS:
		var safe: Rect2 = screen[1]
		var page := await _start(screen[0], safe)
		var back := _back(page)
		check(back != null and back.is_visible_in_tree(), "Back at %s" % [screen[0]])
		if back == null:
			return
		var box := back.get_global_rect()
		eq(back.text, "Back", "its word")
		check(box.size.y >= BACK_HIGH_PX, "%s Back %.0f px high" % [screen[0], box.size.y])
		check(safe.encloses(box), "%s Back %s outside %s" % [screen[0], box, safe])
		check(box.get_center().x < safe.position.x + safe.size.x * 0.25, "%s Back not left" % [screen[0]])
		for b in page.buttons:
			check(box.end.y < b.get_global_rect().position.y, "%s Back reaches %s" % [screen[0], b.name])
		var title := page.find_child("Title", true, false) as Label
		var words := title.get_minimum_size().x
		check(box.end.x < title.get_global_rect().get_center().x - words / 2.0, "%s Back on title" % [screen[0]])
		unmount()


func test_a_remote_reaches_back_and_the_first_focus_stays() -> void:
	var page := await _start()
	eq(page.get_viewport().gui_get_focus_owner(), page.buttons[0] as Control, "first focus")
	var back := _back(page)
	if back == null:
		check(false, "no Back")
		return
	for column in 2:
		eq(page.buttons[column].find_valid_focus_neighbor(SIDE_TOP), back as Control, "up %d" % column)
	eq(back.find_valid_focus_neighbor(SIDE_BOTTOM), page.buttons[0] as Control, "down")
	eq(page.buttons[0].find_prev_valid_focus(), back as Control, "shift tab")


func test_back_does_what_the_systems_back_does_on_the_test_page() -> void:
	var page := await _start()
	var back := _back(page)
	if back == null:
		check(false, "no Back")
		return
	var quits := [0]
	page.quit_app = func() -> void: quits[0] += 1
	back.pressed.emit()
	eq(quits[0], 1, "with no title behind, leaves as the system's Back")
	# As after the app opened on the party's title; only the app's main scene sets it.
	page.set("_title_behind", true)
	back.pressed.emit()
	eq(page.current.scene_file_path, Start.PARTY.path, "back to the party's title")
	check(not back.is_visible_in_tree(), "Back hides with the page")


func test_every_page_opened_from_here_has_its_own_back() -> void:
	for scene_name: String in ["speed", "rally", "join", "shape", "race", "results"]:
		var page := await _start()
		if scene_name == "results":
			(page.find_child("LastResults", true, false) as Button).pressed.emit()
		else:
			check(page.open(scene_name), "opens " + scene_name)
		await settle()
		var ways := page.current.find_children("*", "Button", true, false).filter(
			func(b: Button) -> bool: return b.text == "Back" and b.is_visible_in_tree())
		eq(ways.size(), 1, scene_name + " Back buttons")
		if ways.size() == 1:
			var way: Button = ways[0]
			way.pressed.emit()
			eq(page.current, null, scene_name + " Back returns to the test page")
		unmount()


func test_the_speed_tests_back_stays_inside_the_safe_area_while_it_runs() -> void:
	for screen: Array in SCREENS:
		var safe: Rect2 = screen[1]
		var page := await _start(screen[0], safe, ["--scene=speed"])
		var back := page.current.find_child("Back_touch", true, false) as Button
		check(back != null, "Back while running at %s" % [screen[0]])
		if back != null:
			check(safe.encloses(back.get_global_rect()), "%s outside" % back.get_global_rect())
			check(back.size.y >= BACK_HIGH_PX, "%.0f px high" % back.size.y)
		unmount()
