## The kept speed results: newest first, at most 4, nothing from a broken file, and saved when a run ends, with the row,
## the toggles and the time that the end panel shows too.
extends "res://tests/case.gd"

const Graphics := preload("res://scripts/graphics.gd")
const Start := preload("res://scripts/start.gd")
const Speed := preload("res://scripts/speed.gd")
const SpeedResult := preload("res://scripts/speed_result.gd")
const SpeedResults := preload("res://scripts/speed_results.gd")
const ResultsFile := preload("res://scripts/results_file.gd")
const FakeResults := preload("res://tests/fake_results_file.gd")
const FakeFile := preload("res://tests/fake_graphics_file.gd")
const FakeGpu := preload("res://tests/fake_gpu.gd")
## A kept result as the file holds it, written out by hand.
const GOOD := {"title": "Speed test", "smoother_motion": true, "super_resolution": false, "at": "2026-12-20 09:30",
	"rows": ["slowest 20.00 ms"]}


func _result(name: String) -> SpeedResult:
	var r := SpeedResult.new()
	r.title = "Speed test"
	r.at = "2026-12-21 10:00"
	r.rows = [name]
	return r


func _names(store: SpeedResults) -> Array[String]:
	var out: Array[String] = []
	for r in store.list():
		out.append(r.rows[0])
	return out


func test_newest_is_first_and_only_4_are_kept() -> void:
	var file := FakeResults.new()
	var store := SpeedResults.new(file)
	for name: String in ["a", "b", "c", "d"]:
		store.add(_result(name))
	eq(_names(store), ["d", "c", "b", "a"] as Array[String], "4 kept")
	store.add(_result("e"))
	eq(_names(SpeedResults.new(file)), ["e", "d", "c", "b"] as Array[String], "the 5th drops the oldest, read back")


func test_every_field_comes_back_as_it_was_saved() -> void:
	var found := SpeedResults.new(FakeResults.new(JSON.stringify([GOOD]))).list()
	eq(found.size(), 1, "one")
	if found.size() != 1:
		return
	eq([found[0].title, found[0].smoother_motion, found[0].super_resolution, found[0].at],
		["Speed test", true, false, "2026-12-20 09:30"], "fields")
	eq(found[0].rows, ["slowest 20.00 ms"] as Array[String], "rows")
	# GOOD is from before searches were kept, so it has no "search" key: it is a speed test, not a search.
	eq(found[0].search, false, "an entry without search is not a search")


func test_the_shown_rows_name_the_row_the_time_and_both_toggles() -> void:
	var r := _result("numbers")
	r.title = "Speed test: race rules"
	r.smoother_motion = true
	eq(r.shown_rows(), ["Speed test: race rules, 2026-12-21 10:00", "Smoother motion: On, Super resolution: Off",
		"numbers"] as Array[String], "motion on")
	r.smoother_motion = false
	r.super_resolution = true
	eq(r.shown_rows()[1], "Smoother motion: Off, Super resolution: On", "super resolution on")


func test_a_broken_file_means_no_results() -> void:
	for text: String in ["", "not json", "{}", "7", "[1, \"a\", null]", "[{\"title\": \"Speed test\"}]"]:
		eq(SpeedResults.new(FakeResults.new(text)).list().size(), 0, "from '%s'" % text)


func test_an_entry_with_a_wrong_type_is_left_out() -> void:
	var wrong := {"title": 1, "smoother_motion": "yes", "super_resolution": 0, "at": false, "rows": "slowest"}
	for key: String in wrong:
		var bad := GOOD.duplicate()
		bad[key] = wrong[key]
		var store := SpeedResults.new(FakeResults.new(JSON.stringify([bad, GOOD])))
		eq(store.list().size(), 1, "wrong " + key)
	var mixed := GOOD.duplicate()
	mixed.rows = ["fine", 3]
	eq(SpeedResults.new(FakeResults.new(JSON.stringify([mixed]))).list().size(), 0, "a row that is not text")


func test_a_longer_file_gives_4() -> void:
	var text := JSON.stringify([GOOD, GOOD, GOOD, GOOD, GOOD])
	eq(SpeedResults.new(FakeResults.new(text)).list().size(), 4, "5 in the file")


func test_the_real_file_is_read_and_a_missing_one_is_empty() -> void:
	eq(ResultsFile.new("user://no_such_speed_results.json").read(), "", "missing")
	eq(ResultsFile.new("res://tests/fixtures/graphics_saved.json").read(),
		FileAccess.get_file_as_string("res://tests/fixtures/graphics_saved.json"), "what the file holds")


func _page(file: FakeResults) -> Start:
	var page: Start = (load("res://scenes/start.tscn") as PackedScene).instantiate()
	page.args = PackedStringArray(["--seconds=2"])
	page.graphics = Graphics.new(FakeFile.new('{"high_fps": true}'), func() -> float: return 120.0,
		Graphics.Kind.MOBILE, FakeGpu.new())
	page.results = SpeedResults.new(file)
	await mount(page, Vector2i(956, 440))
	return page


## Opens a row and holds its scene still, with a fixed time of day.
func _run(page: Start, scene_name: String) -> Speed:
	page.open(scene_name)
	var scene: Speed = page.current
	scene.set_process(false)
	scene.clock = func() -> String: return "2026-12-21 14:05"
	return scene


func _panel_texts(scene: Speed) -> Array[String]:
	var texts: Array[String] = []
	var panel := scene.find_child("SpeedPanel", true, false)
	for label: Node in panel.get_children() if panel != null else ([] as Array[Node]):
		texts.append((label as Label).text)
	return texts


func test_a_finished_run_is_saved_as_the_panel_shows_it() -> void:
	for row: Array in [["rally", "Speed test: race rules"], ["speed", "Speed test"]]:
		var file := FakeResults.new()
		var page := await _page(file)
		var scene := _run(page, row[0])
		scene.advance(2.1)
		var found := SpeedResults.new(file).list()
		eq(found.size(), 1, "saved after " + str(row[0]))
		if found.size() == 1:
			eq([found[0].title, found[0].smoother_motion, found[0].super_resolution, found[0].at],
				[row[1], true, false, "2026-12-21 14:05"], "what it was")
			eq(found[0].shown_rows(), _panel_texts(scene), "the panel's rows")
		var texts := _panel_texts(scene)
		check(texts.has("%s, 2026-12-21 14:05" % row[1]), "row and time missing in %s" % [texts])
		check(texts.has("Smoother motion: On, Super resolution: Off"), "toggles missing in %s" % [texts])
		unmount()


func test_a_run_left_before_its_end_saves_nothing() -> void:
	var file := FakeResults.new()
	var page := await _page(file)
	var scene := _run(page, "speed")
	scene.advance(1.0)
	page.go_back()
	eq(file.text, "", "nothing written")
