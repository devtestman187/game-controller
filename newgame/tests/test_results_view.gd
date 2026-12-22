## "Last results" on the start page: shown only with a result, opens the newest in the end panel with Back and Older,
## works by touch, keys and remote, and fits the phone, the tablet and the TV.
extends "res://tests/case.gd"

const Graphics := preload("res://scripts/graphics.gd")
const Start := preload("res://scripts/start.gd")
const Speed := preload("res://scripts/speed.gd")
const SpeedResults := preload("res://scripts/speed_results.gd")
const ResultsView := preload("res://scripts/results_view.gd")
const Readability := preload("res://tests/readability.gd")
const FakeResults := preload("res://tests/fake_results_file.gd")
const FakeFile := preload("res://tests/fake_graphics_file.gd")
const FakeGpu := preload("res://tests/fake_gpu.gd")
const PAGE_SIZES: Array[Vector2i] = [Vector2i(956, 440), Vector2i(1280, 800), Vector2i(1920, 1080)]
## The widest rows a race rules run gives: 8 of numbers, the rules row, sent, upscale, MetalFX and pacing.
const LONG_ROWS: Array[String] = ["speed: 35999 frames, 300 s, 119.9 a second", "avg 16.67 ms   p95 33.33 ms",
	"slowest 999.99 ms", "over 20 ms: 35999   over 33 ms: 35999", "gpu 16.67 ms   cpu 16.67 ms",
	"draws 999   triangles 999999   memory 999.9 MB", "2868x1320  scale 0.67  msaa 2", "forward_plus/metal",
	"rules 99.99  p95 99.99  max 999.99 ms", "sent 144000  received 144000  trip 99.99 ms",
	"upscale MetalFX Spatial (asked), drawn 1921x884", "MetalFX: vulkan, forward_plus, feature yes",
	"host paces yes, asked 60, applied 60, max_fps 0"]


## A file holding `count` results, the newest first: rows "run 1", "run 2", and so on.
func _file(count: int, rows: Array[String] = []) -> FakeResults:
	var all: Array[Dictionary] = []
	for i in count:
		all.append({"title": "Speed test: race rules", "smoother_motion": false, "super_resolution": false,
			"at": "2026-12-21 10:0%d" % (9 - i), "rows": rows if not rows.is_empty() else ["run %d" % (i + 1)]})
	return FakeResults.new(JSON.stringify(all))


func _page(file: FakeResults, size := Vector2i(956, 440)) -> Start:
	var page: Start = (load("res://scenes/start.tscn") as PackedScene).instantiate()
	page.args = PackedStringArray(["--seconds=2"])
	page.graphics = Graphics.new(FakeFile.new(), func() -> float: return 120.0, Graphics.Kind.MOBILE, FakeGpu.new())
	page.results = SpeedResults.new(file)
	await mount(page, size)
	return page


func _button(page: Start, name: String) -> Button:
	var found := page.find_child(name, true, false) as Button
	return found if found != null and found.is_visible_in_tree() else null


## Presses a button by name, as a finger does; fails the test when it is not there.
func _press(page: Start, name: String) -> void:
	var b := _button(page, name)
	check(b != null, "no button " + name)
	if b != null:
		b.pressed.emit()
		await settle()


func _texts(page: Start) -> Array[String]:
	var texts: Array[String] = []
	var panel := page.find_child("SpeedPanel", true, false)
	for label: Node in panel.get_children() if panel != null else ([] as Array[Node]):
		texts.append((label as Label).text)
	return texts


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


func test_the_button_is_shown_only_when_there_is_a_result() -> void:
	var none := await _page(FakeResults.new("broken"))
	eq(_button(none, "LastResults"), null, "no results, no button")
	unmount()
	var one := await _page(_file(1))
	var b := _button(one, "LastResults")
	eq(b.text if b != null else "(none)", "Last results", "with one")


func test_the_button_appears_after_the_first_run() -> void:
	var page := await _page(FakeResults.new())
	page.open("speed")
	var scene: Speed = page.current
	scene.set_process(false)
	scene.advance(2.1)
	eq(_button(page, "LastResults"), null, "not over the scene")
	page.go_back()
	await settle()
	check(_button(page, "LastResults") != null, "on the page after the run")


func test_it_opens_the_newest_and_older_goes_back_in_time() -> void:
	var page := await _page(_file(3))
	await _press(page, "LastResults")
	check(_texts(page).has("run 1"), "newest first: %s" % [_texts(page)])
	await _press(page, "Older")
	check(_texts(page).has("run 2") and not _texts(page).has("run 1"), "then: %s" % [_texts(page)])
	await _press(page, "Older")
	check(_texts(page).has("run 3"), "the oldest: %s" % [_texts(page)])
	eq(_button(page, "Older"), null, "nothing older")
	await _press(page, "Back_touch")
	eq(_texts(page), [] as Array[String], "panel gone")
	check(_button(page, "LastResults") != null, "the page is back")


func test_one_result_has_no_older_and_the_panel_says_what_it_was() -> void:
	var page := await _page(_file(1))
	await _press(page, "LastResults")
	eq(_button(page, "Older"), null, "no Older")
	eq(_texts(page), ["Speed test: race rules, 2026-12-21 10:09", "Smoother motion: Off, Super resolution: Off",
		"run 1"] as Array[String], "rows")


func test_keys_and_the_remote_reach_it_and_back_closes_it() -> void:
	# Rows: speed, race rules / join, Shape Race / Rally, Last results / both toggles.
	var page := await _page(_file(2))
	for code: Key in [KEY_DOWN, KEY_DOWN, KEY_RIGHT]:
		await _key(page, code)
	eq(_focused(page), "LastResults", "two downs and right")
	await _key(page, KEY_ENTER)
	eq(_focused(page), "Back_touch", "Back first")
	await _key(page, KEY_DOWN)
	eq(_focused(page), "Older", "down")
	await _key(page, KEY_UP)
	eq(_focused(page), "Back_touch", "up")
	await _key(page, KEY_TAB)
	eq(_focused(page), "Older", "tab")
	await _key(page, KEY_ENTER)
	check(_texts(page).has("run 2"), "OK showed the older: %s" % [_texts(page)])
	eq(_focused(page), "Back_touch", "Older is gone, so Back")
	await _key(page, KEY_ESCAPE)
	eq(_texts(page), [] as Array[String], "Escape closed it")
	eq(_focused(page), "Pick_speed", "page focus")


## Removed but not freed: freeing would drop the connection by itself and hide a missing disconnect.
func test_leaving_the_tree_stops_listening_for_size_changes() -> void:
	var view := ResultsView.new(SpeedResults.new(_file(1)).list(), Rect2(0, 0, 956, 440))
	var vp := await mount(view, Vector2i(956, 440))
	var listener := Callable(view, "_show")
	check(vp.size_changed.is_connected(listener), "listens while shown")
	vp.remove_child(view)
	check(not vp.size_changed.is_connected(listener), "still listens after leaving the tree")
	view.free()


func _no_overlap(all: Array[Control], what: String) -> void:
	for i in all.size():
		for j in range(i + 1, all.size()):
			check(not all[i].get_global_rect().intersects(all[j].get_global_rect()),
				"%s runs into %s at %s" % [all[i].name, all[j].name, what])


func test_the_page_fits_with_the_button_at_three_sizes() -> void:
	for size: Vector2i in PAGE_SIZES:
		var page := await _page(_file(1), size)
		var r: Dictionary = Readability.check(page, Vector2(size))
		eq(r.faults, [] as Array[String], "faults at %s" % size)
		var all: Array[Control] = []
		all.append_array(page.buttons)
		var last := _button(page, "LastResults")
		check(last != null, "the button at %s" % size)
		if last != null:
			all.append_array([page.motion, page.upscale, last])
		for target in all:
			check(target.size.y >= 48.0, "%s %.1f px high at %s" % [target.name, target.size.y, size])
		all.append(page.find_child("Hint", false, false) as Control)
		all.append(page.find_child("Title", false, false) as Control)
		_no_overlap(all, str(size))
		unmount()


## Too long for one line at the smallest readable text at every page size, short enough for two.
const WRAPPING_ROW := ("host paces yes, asked 60, applied 60, max_fps 0, upscale MetalFX Spatial (asked), drawn 1921x884, "
	+ "vulkan, forward_plus, feature yes")


## The panel's rows are all there, readable, clear of each other and of the buttons.
func _panel_reads(page: Start, size: Vector2i, buttons: Array[String]) -> void:
	var panel := page.find_child("SpeedPanel", true, false)
	check(panel != null, "no panel at %s" % size)
	if panel == null:
		return
	var r: Dictionary = Readability.check(panel, Vector2(size))
	eq(r.faults, [] as Array[String], "faults at %s" % size)
	var all: Array[Control] = []
	all.assign(panel.get_children())
	for name: String in buttons:
		var b := _button(page, name)
		check(b != null, "%s is there at %s" % [name, size])
		if b != null:
			all.append(b)
	_no_overlap(all, str(size))


## Floors by hand: 14 px under 600 px of height, else 2.5% of it: 800 gives 20, 1080 gives 27.
func test_a_row_too_long_for_the_smallest_text_takes_a_second_line() -> void:
	var floors: Array[int] = [14, 20, 27]
	for i in PAGE_SIZES.size():
		var size := PAGE_SIZES[i]
		var page := await _page(_file(2, [WRAPPING_ROW, "the next row"]), size)
		await _press(page, "LastResults")
		var panel := page.find_child("SpeedPanel", true, false)
		var long := panel.find_child("Row2", false, false) as Label
		eq(long.text, WRAPPING_ROW, "not cut at %s" % size)
		var px := long.get_theme_font_size("font_size")
		check(px >= floors[i], "text %d px under %d at %s" % [px, floors[i], size])
		eq(long.get_line_count(), 2, "lines at %s" % size)
		var next := panel.find_child("Row3", false, false) as Label
		eq([next.text, next.get_line_count()], ["the next row", 1], "a short row at %s" % size)
		_panel_reads(page, size, ["Back_touch", "Older"])
		unmount()


func test_the_panel_at_the_end_of_a_speed_test_reads_at_three_sizes() -> void:
	for size: Vector2i in PAGE_SIZES:
		var page := await _page(FakeResults.new(), size)
		page.open("speed")
		var scene: Speed = page.current
		scene.set_process(false)
		scene.advance(2.1)
		await settle()
		_panel_reads(page, size, ["Back_touch"])
		unmount()


## A speed run as the start page keeps it: the title, the two toggles and the nine rows of numbers, the widest "Off"
## toggles. Its text size shrinks with the row count, so the rows are measured at the size a real entry gets.
func test_a_speed_entry_with_its_toggles_clears_the_older_button_at_three_sizes() -> void:
	var nine: Array[String] = []
	nine.assign(LONG_ROWS.slice(0, 9))
	for size: Vector2i in PAGE_SIZES:
		var page := await _page(_file(2, nine), size)
		await _press(page, "LastResults")
		var all: Array[Control] = []
		var panel := page.find_child("SpeedPanel", true, false)
		if panel != null:
			all.assign(panel.get_children())
		eq(all.size(), 11, "title, toggles and 9 rows at %s" % size)
		var older := _button(page, "Older")
		check(older != null, "Older is there at %s" % size)
		if older != null:
			all.append(older)
		var back := _button(page, "Back_touch")
		check(back != null, "Back is there at %s" % size)
		if back != null:
			all.append(back)
		_no_overlap(all, str(size))
		unmount()


func test_the_longest_result_fits_and_reads_at_three_sizes() -> void:
	for size: Vector2i in PAGE_SIZES:
		var page := await _page(_file(2, LONG_ROWS), size)
		await _press(page, "LastResults")
		var r: Dictionary = Readability.check(page, Vector2(size))
		eq(r.faults, [] as Array[String], "faults at %s" % size)
		var all: Array[Control] = []
		var panel := page.find_child("SpeedPanel", true, false)
		if panel != null:
			all.assign(panel.get_children())
		eq(all.size(), 15, "2 header rows and 13 of numbers at %s" % size)
		for name: String in ["Back_touch", "Older"]:
			var b := _button(page, name)
			check(b != null and b.size.y >= 48.0, "%s at least 48 px at %s" % [name, size])
			if b != null:
				all.append(b)
		_no_overlap(all, str(size))
		unmount()
