## The start of the app: the start page brings in only what the loading screen needs, the rest is read after the first
## picture, and then comes the title.
extends "res://tests/case.gd"

const Loading := preload("res://scripts/loading_screen.gd")
const CodeAhead := preload("res://scripts/code_ahead.gd")
const Entry := preload("res://scripts/effect_entry.gd")
const Start := preload("res://scripts/start.gd")
const SpeedResults := preload("res://scripts/speed_results.gd")
const FakeResults := preload("res://tests/fake_results_file.gd")

const SCREEN := Vector2i(956, 440)

## All that the first picture may wait for. A file added here makes the TV show nothing for longer: read it after the
## first picture instead (code_ahead.gd) unless the loading screen itself needs it.
const MAY_PRELOAD: Array[String] = [
	"res://scenes/start.tscn", "res://scripts/start.gd", "res://scripts/loading_screen.gd",
	"res://scripts/code_ahead.gd", "res://scripts/effect_entry.gd", "res://scripts/style.gd",
	"res://scripts/safe_area.gd", "res://scripts/limits.gd",
	# The names of what the title reads, and where the trial page's buttons go: a few lines each.
	"res://scripts/title/title_list.gd", "res://scripts/start_rows.gd",
	# The command line, the picture's settings and the player colors, each set before the first picture.
	"res://scripts/flags.gd", "res://scripts/graphics.gd", "res://scripts/text_file.gd",
	"res://scripts/pacer.gd", "res://scripts/gpu.gd", "res://scripts/device.gd",
	"res://scripts/party/color_help.gd", "res://scripts/party/saved_json.gd", "res://scripts/player_colors.gd",
	"res://scripts/speed_results.gd", "res://scripts/results_file.gd", "res://scripts/speed_result.gd",
	# The four faces.
	"res://scripts/party/screens/player_heads.gd", "res://scripts/player_look.gd",
	"res://scripts/car_hats_and_places.gd", "res://scripts/speed_kit.gd",
	"res://scripts/join/message.gd", "res://scripts/models.gd", "res://scripts/track.gd",
	# 20 lines: how a saved look's words are checked.
	"res://scripts/join/value_checks.gd",
	# The head's painter, what it keeps its pictures in, and the step it gives a page that builds ahead.
	"res://scripts/kept_few.gd",
	"res://scripts/toys/head_picture.gd", "res://scripts/toys/head_picture_look.gd",
	"res://scripts/toys/head_picture_shape.gd", "res://scripts/toys/head_picture_raster.gd",
	"res://scripts/toys/head_picture_pen.gd", "res://scripts/toys/head_picture_animals.gd",
	"res://scripts/toys/head_picture_faces.gd", "res://scripts/toys/head_picture_hats.gd",
	"res://scripts/toys/head_picture_job.gd", "res://scripts/town/town_step.gd",
]


## A reader that never finishes, as one does whose thread hangs.
class Stuck extends CodeAhead:
	func poll() -> bool:
		return false

	func share() -> float:
		return 0.5


func test_the_start_page_preloads_no_more_than_the_loading_screen_needs() -> void:
	var seen: Dictionary[String, bool] = {}
	_walk("res://scenes/start.tscn", seen)
	var extra: Array = seen.keys().filter(func(path: String) -> bool: return not MAY_PRELOAD.has(path))
	eq(extra.size(), 0, "more than allowed, first of them %s" % [extra.slice(0, 5)])


func test_the_first_picture_has_the_four_faces_and_no_bar() -> void:
	var page := _loading()
	var faces := page.find_children("Face*", "TextureRect", true, false)
	eq(faces.size(), 4, "faces")
	for face: Node in faces:
		check((face as TextureRect).is_visible_in_tree(), "seen: " + str(face.name))
	eq((page.find_child("Bar", true, false) as Control).visible, false, "bar")


func test_the_code_is_read_before_the_first_entry_is_made_and_the_bar_follows() -> void:
	var paths: Array[String] = ["res://scripts/results_view.gd", "res://scripts/speed_log.gd"]
	var made := [0]
	var page := _loading()
	page.reader = CodeAhead.new(paths)
	page.entries = [Entry.new("e", func() -> Node3D:
		made[0] += 1
		for path in paths:
			check(CodeAhead.held.any(func(r: Resource) -> bool: return r.resource_path == path),
				"held when the entry is made: " + path)
		return Node3D.new())] as Array[Entry]
	var finished := [false]
	page.done.connect(func() -> void: finished[0] = true)
	var frames := 0
	while not finished[0] and frames < 600:
		await tree.process_frame
		frames += 1
	eq(finished[0], true, "done")
	eq(made[0], 1, "entries made")


func test_a_path_that_is_not_there_is_passed_over() -> void:
	var reader := CodeAhead.new(["res://scripts/nothing_here.gd", "res://scripts/results_view.gd"] as Array[String])
	var frames := 0
	while not reader.poll() and frames < 600:
		await tree.process_frame
		frames += 1
	check(frames < 600, "ended")
	eq(reader.share(), 1.0, "share")
	check(CodeAhead.held.any(func(r: Resource) -> bool: return r.resource_path.ends_with("results_view.gd")),
		"the one after it is in")


# The limit is 10 s, so the reader is left at 10.1 s and the entries are drawn all the same.
func test_code_that_never_comes_is_left_after_10_s() -> void:
	var now := [0]
	var made := [0]
	var page := _loading(func() -> int: return now[0])
	page.reader = Stuck.new()
	page.entries = [Entry.new("e", func() -> Node3D:
		made[0] += 1
		return Node3D.new())] as Array[Entry]
	var finished := [false]
	page.done.connect(func() -> void: finished[0] = true)
	now[0] = 9900
	for i in 3:
		await tree.process_frame
	eq(made[0], 0, "drawn at 9.9 s")
	now[0] = 10100
	for i in 4:
		await tree.process_frame
	eq(made[0], 1, "drawn after 10 s")
	eq(finished[0], true, "done")


# As the app starts: first the loading screen alone, and the title only when that is done.
func test_the_app_shows_the_title_only_after_the_loading_screen() -> void:
	var page: Start = (load("res://scenes/start.tscn") as PackedScene).instantiate()
	page.args = PackedStringArray()
	page.results = SpeedResults.new(FakeResults.new())
	page.preloads = true
	tree.root.add_child(page)
	_mounted.append(page)
	tree.current_scene = page
	check(page.get_node_or_null("Loading") != null, "the loading screen first")
	eq(page.current, null, "no title yet")
	var frames := 0
	while page.current == null and frames < 600:
		await tree.process_frame
		frames += 1
	check(page.current != null and page.current.scene_file_path == Start.PARTY.path, "then the title")
	tree.current_scene = null


func test_every_page_the_start_page_opens_is_read_ahead() -> void:
	var wanted: Array[String] = [Start.PARTY.path, "res://scripts/results_view.gd"]
	for entry: Dictionary in Start.SCENES:
		wanted.append(entry.path)
	for path in wanted:
		check(CodeAhead.PAGES.has(path), "not read ahead: " + path)


# A preload is read with the script that names it; a script's dependencies do not list it.
func _walk(path: String, seen: Dictionary[String, bool]) -> void:
	if seen.has(path):
		return
	seen[path] = true
	for dependency in ResourceLoader.get_dependencies(path):
		_walk(dependency.get_slice("::", dependency.get_slice_count("::") - 1), seen)
	if path.get_extension() == "gd":
		var preloads := RegEx.create_from_string("(?m)^[^#\\n]*\\bpreload\\(\"(res://[^\"]+)\"\\)")
		for found: RegExMatch in preloads.search_all(FileAccess.get_file_as_string(path)):
			_walk(found.get_string(1), seen)


# The clock is set before the screen enters the tree, which reads it.
func _loading(clock := Callable()) -> Loading:
	var page := Loading.new()
	if clock.is_valid():
		page.clock = clock
	var vp := SubViewport.new()
	vp.size = SCREEN
	vp.add_child(page)
	tree.root.add_child(vp)
	_mounted.append(vp)
	return page
