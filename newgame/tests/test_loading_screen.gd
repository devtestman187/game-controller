## The loading screen at the app's start: one entry a picture under a cover, a bar that only shows when it takes a
## while, a time limit, and the title not reachable until it is done.
extends "res://tests/case.gd"

const Loading := preload("res://scripts/loading_screen.gd")
const Entry := preload("res://scripts/effect_entry.gd")
const Start := preload("res://scripts/start.gd")
const Style := preload("res://scripts/style.gd")
const SpeedResults := preload("res://scripts/speed_results.gd")
const FakeResults := preload("res://tests/fake_results_file.gd")

const SCREEN := Vector2i(956, 440)

var _made: Array[Node3D] = []
var _log: Array[String] = []
var _now := 0


func test_one_entry_a_picture_each_drawn_before_the_next_and_none_left() -> void:
	var page := await _loading(3)
	var finished := [false]
	page.done.connect(func() -> void: finished[0] = true)
	var most := 0
	var frames := 0
	while not finished[0] and frames < 20:
		await tree.process_frame
		frames += 1
		most = maxi(most, _alive())
	eq(_log, ["e0", "e1", "e2"] as Array[String], "made in order")
	eq(most, 1, "pieces at once")
	check(frames >= 3, "a picture each, took %d" % frames)
	eq(finished[0], true, "done")
	await tree.process_frame
	eq(_alive(), 0, "pieces left")


func test_the_cover_is_the_title_s_paper_over_the_whole_screen() -> void:
	var page := await _loading(30)
	var cover := page.get_node_or_null("Cover") as ColorRect
	check(cover != null, "a cover")
	if cover == null:
		return
	eq(cover.color, Style.PAPER, "color")
	eq(cover.get_global_rect(), Rect2(Vector2.ZERO, SCREEN), "covers all")
	check(cover.is_visible_in_tree() and cover.modulate.a == 1.0, "opaque")
	eq(page.find_children("*", "Label", true, false).size(), 0, "no words")


func test_the_bar_waits_300_ms_and_fills_by_finished_entries() -> void:
	var page := await _loading(1000)
	var bar := page.find_child("Bar", true, false) as Control
	check(bar != null, "a bar")
	if bar == null:
		return
	_now = 290
	await tree.process_frame
	eq(bar.visible, false, "at 290 ms")
	_now = 310
	await tree.process_frame
	eq(bar.visible, true, "at 310 ms")
	var fill := page.find_child("Fill", true, false) as Control
	var before := fill.size.x
	for i in 100:
		await tree.process_frame
	check(fill.size.x > before, "fills: %s after %s" % [fill.size.x, before])
	check(bar.get_global_rect().position.x >= 0 and bar.get_global_rect().end.x <= SCREEN.x, "on the screen")
	# 30 % of the width at least, and a finger high, so that it reads from the sofa.
	check(bar.size.x >= SCREEN.x * 0.3 and bar.size.y >= SCREEN.y * 0.05, "large: %s" % bar.size)


func test_a_quick_run_never_shows_the_bar() -> void:
	var page := await _loading(2)
	var bar := page.find_child("Bar", true, false) as Control
	var seen := false
	for i in 8:
		seen = seen or (bar != null and is_instance_valid(bar) and bar.visible)
		await tree.process_frame
	eq(seen, false, "bar seen")


func test_an_entry_that_fails_is_skipped() -> void:
	var page := await _loading(0)
	page.queue_free()
	var next := Loading.new()
	next.entries = [_entry(0), Entry.new("bad", func() -> Node3D: return null), _entry(1)] as Array[Entry]
	var finished := [false]
	next.done.connect(func() -> void: finished[0] = true)
	await mount(next, SCREEN)
	await settle()
	eq(_log, ["e0", "e1"] as Array[String], "the others ran")
	eq(finished[0], true, "done")


func test_it_gives_up_after_10_s() -> void:
	var page := await _loading(1000)
	var finished := [false]
	page.done.connect(func() -> void: finished[0] = true)
	_now = 9900
	await tree.process_frame
	eq(finished[0], false, "at 9.9 s")
	_now = 10100
	await tree.process_frame
	await tree.process_frame
	eq(finished[0], true, "at 10.1 s")
	check(_log.size() < 1000, "not all made: %d" % _log.size())


func _camera(page: Loading) -> Camera3D:
	var out := Camera3D.new()
	page.get_viewport().add_child(out)
	out.make_current()
	return out


func test_the_camera_that_saw_before_sees_again_after_it() -> void:
	var page := await _loading(3)
	var before := _camera(page)
	await tree.process_frame
	await tree.process_frame
	check(page.get_viewport().get_camera_3d() != before, "its own camera sees while it draws")
	await page.done
	check(page.get_viewport().get_camera_3d() == before, "and the one before it again")


func test_a_page_that_comes_while_it_draws_keeps_the_screen() -> void:
	var page := await _loading(6)
	_camera(page)
	await tree.process_frame
	await tree.process_frame
	var opened := _camera(page)
	await page.done
	check(page.get_viewport().get_camera_3d() == opened, "the new page's camera sees")


func test_the_start_page_opens_nothing_until_loading_is_done() -> void:
	var page: Start = (load("res://scenes/start.tscn") as PackedScene).instantiate()
	page.args = PackedStringArray(["--scene=speed"])
	page.results = SpeedResults.new(FakeResults.new())
	page.preloads = true
	var vp := SubViewport.new()
	vp.size = SCREEN
	tree.root.add_child(vp)
	_mounted.append(vp)
	vp.add_child(page)
	var loading := page.get_node_or_null("Loading")
	check(loading != null, "a loading screen")
	eq(page.current, null, "no scene yet")
	check(page.get_viewport().gui_get_focus_owner() == null, "nothing to press")
	check(not page.buttons[0].visible, "the page's buttons are away")
	var frames := 0
	while page.current == null and frames < 200:
		await tree.process_frame
		frames += 1
	check(page.current != null, "the scene opened after it")
	await settle()
	check(page.get_node_or_null("Loading") == null, "the loading screen is gone")


func test_a_page_that_is_not_the_app_s_main_scene_loads_nothing() -> void:
	var page: Start = (load("res://scenes/start.tscn") as PackedScene).instantiate()
	page.args = PackedStringArray(["--scene=speed"])
	page.results = SpeedResults.new(FakeResults.new())
	await mount(page, SCREEN)
	check(page.get_node_or_null("Loading") == null, "no loading screen")
	check(page.current != null, "the scene opened at once")


func _loading(count: int) -> Loading:
	_log.clear()
	_made.clear()
	_now = 0
	var page := Loading.new()
	for i in count:
		page.entries.append(_entry(i))
	page.clock = func() -> int: return _now
	var vp := SubViewport.new()
	vp.size = SCREEN
	vp.add_child(page)
	tree.root.add_child(vp)
	_mounted.append(vp)
	return page


func _entry(i: int) -> Entry:
	return Entry.new("e%d" % i, func() -> Node3D:
		_log.append("e%d" % i)
		var out := Node3D.new()
		_made.append(out)
		return out)


func _alive() -> int:
	return _made.filter(func(n: Variant) -> bool: return is_instance_valid(n)).size()
