## The title's speed trial (--scene=title): the world is built one step a picture, then 10 s of the show and 10 s of
## calm, one TITLE line each. The pictures' times are fed in, so nothing here waits or is drawn.
extends "res://tests/case.gd"

const Trial := preload("res://scripts/title_trial.gd")
const TitleWorld := preload("res://scripts/title/title_world.gd")
const Step := preload("res://scripts/town/town_step.gd")
const Flags := preload("res://scripts/flags.gd")


## A world of three steps, the second a slow one, that notes what is asked of it.
class ThreeSteps extends TitleWorld:
	var ran: Array[int] = []
	var began: Array[bool] = []

	func steps() -> Array[Step]:
		var out: Array[Step] = []
		for i in 3:
			out.append(Step.new("step%d" % i, func() -> void:
				if i == 1:
					OS.delay_msec(12)
				ran.append(i)))
		return out

	func begin(show: bool) -> void:
		began.append(show)


## A world that stands at once, for what is asked of the trial alone.
class NoSteps extends TitleWorld:
	func steps() -> Array[Step]:
		return []

	func begin(_show: bool) -> void:
		pass

	func lay_out(_area: Rect2, _name_bottom: float, _buttons_top: float) -> void:
		pass

	func _process(_delta: float) -> void:
		pass


func _trial(args: Array[String], world: TitleWorld = null) -> Trial:
	var trial := Trial.new()
	trial.flags = Flags.parse(PackedStringArray(args))
	trial.world = world if world != null else NoSteps.new()
	# The scene's own clock stands still: only the times below pass.
	trial.process_mode = Node.PROCESS_MODE_DISABLED
	await mount(trial, Vector2i(1920, 1080))
	return trial


func _feed(trial: Trial, pictures: int, ms: float) -> void:
	for i in pictures:
		trial.advance(ms)


func test_it_builds_one_step_a_picture_and_tells_the_longest() -> void:
	var world := ThreeSteps.new()
	var trial: Trial = await _trial(["--scene=title"], world)
	for i in 3:
		eq(world.ran.size(), i, "steps run before picture %d" % (i + 1))
		eq(world.began.size(), 0, "not begun while building")
		trial.advance(16.0)
	eq(world.ran, [0, 1, 2] as Array[int], "the steps, in order")
	eq(world.began.size(), 0, "not begun on the picture of the last step")
	# The picture that carries the last step's time: a long one, which no part may count.
	trial.advance(500.0)
	eq(world.began, [true] as Array[bool], "the show begins after the last step")
	eq(trial.lines.size(), 1, "lines after building")
	if trial.lines.size() == 1:
		var line := trial.lines[0]
		check(line.begins_with("TITLE steps=3 longest_ms="), line)
		var longest := line.get_slice("longest_ms=", 1).get_slice(" ", 0).to_float()
		check(longest >= 12.0 and longest < 200.0, "longest step %s" % longest)


## Show: 990 pictures of 10 ms and 2 of 50 are 10 s; of 992 sorted times the middle and the 95th of 100 are 10, two
## are over 20 ms, which is 0.2 of 100. Calm: 500 of 20 ms, none late.
func test_it_prints_one_line_for_the_show_and_one_for_the_calm_and_ends() -> void:
	var trial: Trial = await _trial(["--scene=title"])
	var ended := [0]
	trial.finished.connect(func() -> void: ended[0] += 1)
	trial.advance(500.0)
	_feed(trial, 990, 10.0)
	trial.advance(50.0)
	eq(trial.lines.size(), 1, "the show is not over after 9.95 s")
	trial.advance(50.0)
	eq(trial.lines.size(), 2, "the show is over")
	_feed(trial, 500, 20.0)
	eq(ended[0], 1, "ended once")
	_feed(trial, 5, 20.0)
	eq(ended[0], 1, "still once")
	if trial.lines.size() != 3:
		check(false, "lines: %s" % [trial.lines])
		return
	var show := "TITLE part=show p50=10.00 p95=10.00 longest=50.00 late100=0.2 draws="
	var calm := "TITLE part=calm p50=20.00 p95=20.00 longest=20.00 late100=0.0 draws="
	check(trial.lines[1].begins_with(show), trial.lines[1])
	check(trial.lines[2].begins_with(calm), trial.lines[2])
	check(trial.lines[1].contains(" triangles="), trial.lines[1])


func test_shot_saves_pictures_at_the_five_times() -> void:
	var trial: Trial = await _trial(["--scene=title", "--shot=somewhere"])
	var at: Array[String] = []
	trial.save_shot = func(path: String) -> void: at.append(path)
	trial.advance(500.0)
	_feed(trial, 200, 100.0)
	eq(at, ["somewhere/title_1.0.png", "somewhere/title_3.5.png", "somewhere/title_6.0.png",
		"somewhere/title_7.5.png", "somewhere/title_20.0.png"] as Array[String], "pictures")


func test_without_shot_no_picture_is_saved() -> void:
	var trial: Trial = await _trial(["--scene=title"])
	var at: Array[String] = []
	trial.save_shot = func(path: String) -> void: at.append(path)
	trial.advance(500.0)
	_feed(trial, 200, 100.0)
	eq(at.size(), 0, "pictures")
	eq(trial.lines.size(), 3, "the trial did run")


func test_rest_measures_the_calm_title_standing() -> void:
	var world := ThreeSteps.new()
	var trial: Trial = await _trial(["--scene=title", "--rest"], world)
	_feed(trial, 4, 16.0)
	eq(world.began, [false] as Array[bool], "no show")
	eq(world.resting, true, "resting")
	_feed(trial, 100, 100.0)
	eq(trial.lines.size(), 2, "steps and one part")
	if trial.lines.size() == 2:
		check(trial.lines[1].begins_with("TITLE part=rest p50=100.00 "), trial.lines[1])


func test_the_title_page_lies_over_the_world_with_the_name_given_to_it() -> void:
	var trial: Trial = await _trial(["--scene=title"])
	var join := trial.find_child("Host", true, false) as Button
	check(join != null and join.is_visible_in_tree(), "no button to host")
	check(trial.world.name_sign != null and trial.world.name_sign.is_inside_tree(), "no name for the world")
	var words := trial.find_child("Name", true, false) as Control
	check(words == null or not words.visible, "the page's plain name lies over the wooden one")


func test_leaving_gives_the_window_back_as_it_was() -> void:
	var window := tree.root
	var before := window.content_scale_mode
	await _trial(["--scene=title"])
	eq(window.content_scale_mode, Window.CONTENT_SCALE_MODE_VIEWPORT, "drawn at the TV's size")
	unmount()
	eq(window.content_scale_mode, before, "given back")


func test_the_flags_of_the_trial() -> void:
	eq(Flags.parse([]).rest, false, "no rest unless told")
	var told := Flags.parse(["--rest", "--shot=pictures"])
	eq([told.rest, told.shots, told.errors.size()], [true, "pictures", 0], "rest and shot")
	eq(Flags.parse(["--shot="]).errors.size(), 1, "an empty folder")


func test_the_start_page_opens_it_by_its_flag() -> void:
	var page: Node = (load("res://scenes/start.tscn") as PackedScene).instantiate()
	page.set("args", PackedStringArray())
	page.set("preloads", false)
	await mount(page, Vector2i(1280, 720))
	eq(page.call("open", "title"), true, "opened")
	var current: Node = page.get("current")
	eq(current.scene_file_path if current != null else "", "res://scenes/title_trial.tscn", "the scene")
