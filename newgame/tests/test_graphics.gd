## graphics.gd: the one place for the graphics choices, with a fake screen rate and a fake settings file.
extends "res://tests/case.gd"

const Flags := preload("res://scripts/flags.gd")
const Graphics := preload("res://scripts/graphics.gd")
const GraphicsFile := preload("res://scripts/graphics_file.gd")
const FakeFile := preload("res://tests/fake_graphics_file.gd")
const Speed := preload("res://scripts/speed.gd")
const SAVED := '{"high_fps": true, "scale": 0.75, "msaa": 4, "shadows": false}'


## Graphics on a screen of that rate.
func _graphics(hz: float, args: Array = [], file: FakeFile = null) -> Graphics:
	var g := Graphics.new(file if file != null else FakeFile.new(), func() -> float: return hz)
	g.use_flags(Flags.parse(PackedStringArray(args)))
	return g


func _choices(g: Graphics) -> Array:
	return [g.high_fps(), g.drawing_scale(), g.msaa(), g.shadows()]


func _scene(graphics: Graphics, args: Array = []) -> Speed:
	var scene: Speed = (load("res://scenes/speed.tscn") as PackedScene).instantiate()
	scene.set("flags", Flags.parse(PackedStringArray(args)))
	scene.set("graphics", graphics)
	await mount(scene, Vector2i(1280, 800))
	scene.set_process(false)
	return scene


func test_the_default_is_60_and_the_plain_look() -> void:
	for kind: Graphics.Kind in [Graphics.Kind.COMPUTER, Graphics.Kind.MOBILE]:
		var g := Graphics.new(FakeFile.new(), func() -> float: return 120.0, kind)
		eq(_choices(g), [false, 1.0, 2, true], "choices for kind %d" % kind)
		eq(g.fps_cap(), 60, "cap")


func test_on_is_no_cap_so_vsync_paces_it_at_the_screen_rate() -> void:
	# 0 is Godot's own "no limit"; a software cap next to vsync can drop pictures.
	for hz: float in [120.0, 119.88, 144.0, 90.0]:
		var g := _graphics(hz)
		g.set_high_fps(true)
		eq(g.fps_cap(), 0, "cap on a %s screen" % hz)


func test_an_unknown_or_silly_rate_has_no_cap_with_the_choice_off() -> void:
	# -1 is what Godot says when it does not know; under 30 and over 480 no screen is sold.
	for hz: float in [-1.0, 0.0, 1.0, 29.0, 481.0, 100000.0, NAN, INF]:
		eq(_graphics(hz).screen_hz(), 60.0, "rate for %s" % hz)
		eq(_graphics(hz).fps_cap(), 0, "cap for %s with the choice off" % hz)
		eq(_graphics(hz, ["--fps=60"]).fps_cap(), 0, "cap for %s with --fps=60" % hz)
		eq(_graphics(hz, ["--fps=max"]).fps_cap(), 0, "cap for %s with --fps=max" % hz)
	eq(_graphics(30.0).fps_cap(), 0, "the lowest real rate is not offered, so no cap")
	eq(_graphics(480.0).fps_cap(), 60, "the highest real rate, choice off: 60")
	eq(_graphics(480.0, ["--fps=max"]).fps_cap(), 0, "the highest real rate, max: no cap")


func test_a_60_screen_has_no_cap_even_with_fps_60() -> void:
	eq(_graphics(60.0).fps_cap(), 0, "choice off")
	eq(_graphics(60.0, ["--fps=60"]).fps_cap(), 0, "--fps=60")
	eq(_graphics(60.0, ["--fps=max"]).fps_cap(), 0, "--fps=max")


func test_a_120_screen_with_fps_60_is_capped_at_60_and_max_is_no_cap() -> void:
	eq(_graphics(120.0, ["--fps=60"]).fps_cap(), 60, "--fps=60 on 120")
	eq(_graphics(120.0, ["--fps=max"]).fps_cap(), 0, "--fps=max on 120")


func test_the_toggle_is_offered_only_above_65() -> void:
	for pair: Array in [[-1.0, false], [60.0, false], [65.0, false], [65.5, true], [120.0, true]]:
		eq(_graphics(pair[0]).offers_high(), pair[1], "offered at %s" % pair[0])


func test_the_choice_is_saved_and_read_back() -> void:
	var file := FakeFile.new()
	_graphics(120.0, [], file).set_high_fps(true)
	eq(_graphics(120.0, [], file).high_fps(), true, "read back on")
	_graphics(120.0, [], file).set_high_fps(false)
	eq(_graphics(120.0, [], file).high_fps(), false, "read back off")
	eq(_choices(_graphics(120.0, [], FakeFile.new(SAVED))), [true, 0.75, 4, false], "all four")


func test_the_real_file_reads_what_is_there_and_nothing_when_missing() -> void:
	var saved := GraphicsFile.new("res://tests/fixtures/graphics_saved.json")
	eq(saved.read().strip_edges(), '{"high_fps": true}', "content")
	eq(GraphicsFile.new("res://tests/fixtures/no_such_file.json").read(), "", "missing")
	eq(GraphicsFile.new().path, "user://graphics.json", "the player's file")


func test_a_broken_file_means_the_defaults() -> void:
	for text: String in ["", "{not json", "[1, 2]", "7",
			'{"high_fps": "yes", "scale": 9, "msaa": 3, "shadows": 0}',
			'{"high_fps": 1, "scale": "0.7", "msaa": "4", "shadows": null}']:
		eq(_choices(_graphics(120.0, [], FakeFile.new(text))), [false, 1.0, 2, true], "file " + text)


func test_flags_win_over_the_saved_choice_and_are_not_saved() -> void:
	var file := FakeFile.new(SAVED)
	var g := _graphics(120.0, ["--fps=60", "--scale=0.5", "--msaa=0", "--shadows=1"], file)
	eq(_choices(g), [false, 0.5, 0, true], "flags")
	g.set_high_fps(true)
	eq(_choices(_graphics(120.0, [], file)), [true, 0.75, 4, false], "saved choice kept")
	eq(_graphics(120.0, ["--fps=max"]).fps_cap(), 0, "--fps=max without a saved choice")


func test_the_fps_flag_takes_60_or_max_only() -> void:
	eq(Flags.parse(PackedStringArray(["--fps=max"])).fps, "max", "max")
	eq(Flags.parse(PackedStringArray(["--fps=60"])).fps, "60", "60")
	var bad := Flags.parse(PackedStringArray(["--fps=90"]))
	eq(bad.fps, "", "90 is ignored")
	eq(bad.errors.size(), 1, "and logged")


func test_the_scene_applies_the_choices_and_puts_everything_back() -> void:
	var old_cap := Engine.max_fps
	Engine.max_fps = 144
	var scene := await _scene(_graphics(120.0, [], FakeFile.new(SAVED)))
	var viewport := scene.get_viewport()
	eq(Engine.max_fps, 0, "cap: no limit with the choice on")
	eq(viewport.msaa_3d, Viewport.MSAA_4X, "msaa")
	eq(viewport.scaling_3d_scale, 0.75, "scale")
	eq(scene.sun.shadow_enabled, false, "shadows")
	scene.get_parent().remove_child(scene)
	eq(Engine.max_fps, 144, "cap put back")
	eq(viewport.msaa_3d, Viewport.MSAA_DISABLED, "msaa put back")
	eq(viewport.scaling_3d_scale, 1.0, "scale put back")
	scene.free()
	Engine.max_fps = old_cap


## A new viewport starts with no smoothing and full size; SAVED asks for 4x and 0.75.
func test_two_applies_then_restore_give_back_the_first_state() -> void:
	var old_cap := Engine.max_fps
	Engine.max_fps = 144
	var view := SubViewport.new()
	var g := _graphics(120.0, [], FakeFile.new(SAVED))
	g.apply(view)
	g.apply(view)
	eq(view.msaa_3d, Viewport.MSAA_4X, "applied")
	g.restore()
	eq(view.msaa_3d, Viewport.MSAA_DISABLED, "msaa")
	eq(view.scaling_3d_scale, 1.0, "scale")
	eq(Engine.max_fps, 144, "cap")
	view.free()
	Engine.max_fps = old_cap


func test_an_apply_to_another_viewport_puts_the_first_one_back() -> void:
	var old_cap := Engine.max_fps
	Engine.max_fps = 144
	var first := SubViewport.new()
	var second := SubViewport.new()
	var g := _graphics(120.0, [], FakeFile.new(SAVED))
	g.apply(first)
	g.apply(second)
	eq(first.msaa_3d, Viewport.MSAA_DISABLED, "first put back")
	g.restore()
	eq(second.msaa_3d, Viewport.MSAA_DISABLED, "second put back")
	eq(Engine.max_fps, 144, "cap")
	first.free()
	second.free()
	Engine.max_fps = old_cap


func test_the_speed_line_names_the_cap_and_the_screen_rate() -> void:
	for pair: Array in [["--fps=max", " fps_cap=0 screen_hz=119.88"], ["--fps=60", " fps_cap=60 screen_hz=119.88"]]:
		var scene := await _scene(_graphics(119.88, [pair[0]]), ["--seconds=2", pair[0]])
		scene.advance(2.1)
		check(scene.final_line.contains(pair[1]), "'%s' missing: %s" % [pair[1], scene.final_line])
		unmount()


## Rally steps run while this many pictures of 1/rate s are drawn.
func _steps(scene: Speed, rate: int, pictures: int) -> int:
	var before := scene.rules.sim.tick
	for i in pictures:
		scene._process(1.0 / rate)
	return scene.rules.sim.tick - before


func test_the_rules_run_at_most_60_times_a_second() -> void:
	var scene := await _scene(_graphics(120.0, ["--fps=max"]), ["--rules=rally", "--fps=max"])
	# 240 pictures of 1/120 s are 2 s: 120 steps, give or take what mounting left over.
	var steps := _steps(scene, 120, 240)
	check(absi(steps - 120) <= 1, "%d steps in 2 s at 120" % steps)
	unmount()
	scene = await _scene(_graphics(90.0, ["--fps=max"]), ["--rules=rally", "--fps=max"])
	# 180 pictures of 1/90 s are 2 s: 120 steps.
	steps = _steps(scene, 90, 180)
	check(absi(steps - 120) <= 1, "%d steps in 2 s at 90" % steps)


func test_at_60_the_rules_run_one_step_each_picture() -> void:
	var scene := await _scene(_graphics(120.0), ["--rules=rally"])
	# A load test: a slow or fast picture still means one step.
	eq(_steps(scene, 30, 10), 10, "steps in 10 slow pictures")
	eq(_steps(scene, 500, 10), 10, "steps in 10 fast pictures")


func test_the_speed_line_says_how_many_steps_ran() -> void:
	var scene := await _scene(_graphics(120.0, ["--fps=max"]), ["--seconds=2", "--rules=rally", "--fps=max"])
	# Past the first 5 s by the log's own frame times, then 25 pictures of 1/120 s: 12 or 13 steps.
	var log: RefCounted = scene.get("_log")
	for i in 12:
		log.call("add", 500.0)
	for i in 25:
		scene._process(1.0 / 120)
	scene.advance(2.1)
	var found := RegEx.create_from_string(" rules_steps=(\\d+)").search(scene.final_line)
	var steps := int(found.get_string(1)) if found != null else -1
	check(steps >= 11 and steps <= 14, "steps %d: %s" % [steps, scene.final_line])


## A race that starts while a title left alone saves the battery sets its own rate; the end of the saving leaves it.
func test_a_rate_set_while_saving_is_not_taken_back_by_the_waking() -> void:
	var before := Engine.max_fps
	var file := FakeFile.new()
	var g := _graphics(120.0, [], file)
	Engine.max_fps = 25
	g.save_battery(true)
	eq(Engine.max_fps, 30, "saving")
	g.apply_rate()
	eq(Engine.max_fps, 60, "the rate set anew")
	g.save_battery(false)
	eq(Engine.max_fps, 60, "after waking")
	Engine.max_fps = before


## A scene that takes the screen while the title saves the battery gives back the rate from before the saving.
func test_a_scene_opened_while_saving_gives_back_the_waking_rate() -> void:
	var before := Engine.max_fps
	var g := _graphics(120.0)
	Engine.max_fps = 25
	g.save_battery(true)
	g.apply(tree.root)
	eq(Engine.max_fps, 60, "the scene's rate")
	g.restore()
	eq(Engine.max_fps, 25, "given back")
	Engine.max_fps = before
